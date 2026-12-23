global partyGen := 0, partyBusy := false, partyLastAt := 0, partyLastBeat := 0, partyState := "stopped"

class PartyRejoin extends MacroRecover {
}

PartyOn() => cfg["partyOn"] && Trim(cfg["partyName"]) != ""
PartyHost() => PartyOn() && cfg["partyRole"] = "Host"
PartyMember() => PartyOn() && cfg["partyRole"] != "Host"
PartyMe() => Trim(cfg["partyName"])
PartySafe(s) => RegExReplace(s, "[^\w\-]", "_")
PartyNorm(s) => RegExReplace(StrLower(s), "[^a-z0-9]")

PartyDir() {
    d := Trim(cfg["partyDir"])
    if d = ""
        d := "C:\Users\Public\Fatcobo Party"
    try DirCreate d
    return d
}

PartyReadKv(file) {
    m := Map()
    txt := ""
    try txt := FileRead(file, "UTF-8")
    catch
        return m
    for ln in StrSplit(txt, "`n", "`r")
        if (p := InStr(ln, "="))
            m[SubStr(ln, 1, p - 1)] := SubStr(ln, p + 1)
    return m
}

PartyWriteKv(file, m) {
    txt := ""
    for k, v in m
        txt .= k "=" StrReplace(StrReplace(String(v), "`r"), "`n", " ") "`n"
    tmp := file "." A_TickCount ".tmp"
    try {
        FileAppend txt, tmp, "UTF-8"
        FileMove tmp, file, 1
    } catch {
        try FileDelete tmp
    }
}

PartyInt(m, k) => m.Has(k) && IsNumber(m[k]) ? Integer(m[k]) : 0

PartyBeat(state := "") {
    global partyState, partyLastBeat
    if !PartyOn()
        return
    if state != ""
        partyState := state
    m := Map("name", PartyMe(), "role", PartyHost() ? "Host" : "Member", "state", partyState, "gen", partyGen,
        "running", running ? 1 : 0, "at", UnixMs(), "ver", APP_VER)
    if PartyHost()
        m["link"] := Trim(cfg["psLink"]), m["mode"] := cfg["mode"]
    PartyWriteKv(PartyDir() "\" PartySafe(PartyMe()) ".txt", m)
    partyLastBeat := A_TickCount
}

PartyPeers(all := false) {
    out := []
    me := PartySafe(PartyMe()), now := UnixMs()
    try loop files PartyDir() "\*.txt" {
        if RegExReplace(A_LoopFileName, "i)\.txt$") = me
            continue
        m := PartyReadKv(A_LoopFileFullPath)
        if !m.Has("name")
            continue
        if !all && (now - PartyInt(m, "at") > 120000 || PartyInt(m, "running") != 1)
            continue
        out.Push(m)
    }
    return out
}

PartyHostInfo() {
    for p in PartyPeers()
        if p.Get("role", "") = "Host"
            return p
    return 0
}

PartyMembers() {
    out := []
    for p in PartyPeers()
        if p.Get("role", "") != "Host"
            out.Push(p)
    return out
}

PartyLink() {
    if PartyMember() && IsObject(h := PartyHostInfo()) && Trim(h.Get("link", "")) != ""
        return Trim(h["link"])
    return Trim(cfg["psLink"])
}

PartyReadGen(&who := "", &why := "") {
    m := PartyReadKv(PartyDir() "\rejoin.sig")
    who := m.Get("who", "another window"), why := m.Get("why", "disconnected")
    return PartyInt(m, "gen")
}

PartyBroadcast(why) {
    global partyGen
    partyGen := Max(PartyReadGen(), partyGen) + 1
    PartyWriteKv(PartyDir() "\rejoin.sig", Map("gen", partyGen, "who", PartyMe(), "why", why, "at", UnixMs()))
    AddLog("Party: told the other windows to rejoin (" why ")")
}

PartyStart() {
    global partyGen, partyBusy
    partyBusy := false
    if !PartyOn() {
        if cfg["partyOn"]
            AddLog("Party sync is on but this window's Roblox name is empty (Settings > Party). Running on its own")
        return
    }
    partyGen := PartyReadGen()
    PartyBeat("ready")
    if PartyHost()
        AddLog("Party: this window is the Host (" PartyMe() ")" (Trim(cfg["psLink"]) = "" ? ". Set your private server link: the members join it" : ""))
    else {
        h := PartyHostInfo()
        AddLog("Party: this window is a Member (" PartyMe() ")" (IsObject(h) ? ", Host is " h["name"] : ". No Host running yet"))
    }
}

PartyStop() {
    if PartyOn()
        PartyBeat("stopped")
}

PartyCheck() {
    global partyLastAt, partyGen
    if !running || manualRun || !PartyOn() || A_TickCount - partyLastAt < 1500
        return
    partyLastAt := A_TickCount
    if stageActive && partyState = "atEnd"
        PartyBeat("playing")
    else if A_TickCount - partyLastBeat > 10000
        PartyBeat()
    if partyBusy
        return
    g := PartyReadGen(&who, &why)
    if g > partyGen {
        partyGen := g
        throw PartyRejoin("Party: " who " " why ". Everyone rejoins the private server")
    }
}

PartyDisconnected(closed) {
    if partyBusy || !running || !PartyOn()
        return
    why := closed ? "had Roblox close" : "disconnected"
    PartyBroadcast(why)
    throw PartyRejoin("Party: this window " why ". Everyone rejoins the private server")
}

PartyRegroup(why) {
    global partyBusy, partyGen, wdBusy, wdRoundAt, stageActive
    partyBusy := true, wdBusy := true
    try {
        loop 5 {
            AddLog(why)
            try SendWebhook("Party rejoin", why, 0xF59E0B)
            stageActive := false
            PartyBeat("rejoining")
            if PartyMember() && !IsObject(PartyHostInfo())
                AddLog("Party: no Host is running right now. Rejoining anyway and waiting for an invite")
            RejoinToLobby()
            wdBusy := true
            PartyBeat("lobby")
            ok := PartyHost() ? PartyHostGather() : PartyMemberJoin()
            g := PartyReadGen(&who, &w2)
            if g > partyGen {
                partyGen := g
                why := "Party: " who " " w2 " while regrouping. Rejoining again"
                continue
            }
            PartyBeat(ok ? "ready" : "lobby")
            AddLog(ok ? "Party: everyone is back together" : "Party: carrying on without the full party")
            return
        }
        AddLog("Party: regrouped 5 times in a row, carrying on as is")
    } finally {
        partyBusy := false, wdBusy := false
        wdRoundAt := WdNow()
    }
}

PartyHostGather() {
    Step("party: waiting for the members to reach the lobby")
    t0 := A_TickCount, mem := []
    while A_TickCount - t0 < 240000 {
        mem := PartyMembers(), waiting := 0
        for p in mem
            if PartyInt(p, "gen") < partyGen || !IndexOf(["lobby", "inParty", "ready"], p.Get("state", ""))
                waiting++
        if mem.Length && !waiting
            break
        if !mem.Length && A_TickCount - t0 > 30000 {
            AddLog("Party: no Member window is running, nobody to invite")
            return true
        }
        Wait(2000)
    }
    if !mem.Length
        return true
    all := true
    for p in mem {
        name := p["name"], joined := false
        loop 3 {
            if PartyPeerState(name) = "inParty" {
                joined := true
                break
            }
            Step("party: inviting " name (A_Index > 1 ? " (again)" : ""))
            if !PartyInvite(name) {
                Wait(3000)
                continue
            }
            if WaitFor(() => PartyPeerState(name) = "inParty", 45000, 1000) {
                joined := true
                break
            }
            AddLog("Party: " name " didn't accept within 45 s")
        }
        AddLog(joined ? "Party: " name " joined" : "Party: couldn't get " name " into the party")
        all := all && joined
    }
    PartyClosePanel()
    return all
}

PartyPeerState(name) {
    for p in PartyMembers()
        if p["name"] = name && PartyInt(p, "gen") >= partyGen
            return p.Get("state", "")
    return ""
}

PartyOcr(x, y, w, h) {
    out := []
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            out.Push(OCR.FromRect(ox + x, oy + y, w, h, OcrLang(), tf))
        }
    }
    return out
}

PartyFindWord(re, x, y, w, h, &cx := 0, &cy := 0, &all := "") {
    all := ""
    for res in PartyOcr(x, y, w, h) {
        all .= res.Text " "
        for ln in res.Lines
            for wd in ln.Words
                if RegExMatch(wd.Text, re) {
                    cx := Round(x + wd.x + wd.w / 2), cy := Round(y + wd.y + wd.h / 2)
                    return true
                }
    }
    return false
}

PartyNameMatch(t, want) {
    t := PartyNorm(t)
    if t = "" || StrLen(want) < 3
        return false
    if InStr(t, want) || InStr(want, t) && StrLen(t) >= 5
        return true
    n := Min(StrLen(want), 7)
    return InStr(t, SubStr(want, 1, n)) || InStr(t, SubStr(want, -n))
}

PartyPix(x, y) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        return FindText().GetColor(ox + x, oy + y, 0) & 0xFFFFFF
    }
    return 0
}

PartyPlusAt(&px, &py) {
    sx := 0, sy := 0, n := 0
    y := 90
    while y <= 240 {
        x := 660
        while x <= 798 {
            c := PartyPix(x, y), r := c >> 16 & 0xFF, g := c >> 8 & 0xFF, b := c & 0xFF
            if g >= 220 && r <= 190 && b <= 80
                sx += x, sy += y, n++
            x += 3
        }
        y += 3
    }
    if n < 15
        return false
    px := sx // n, py := sy // n
    return true
}

PartyPanelUp() {
    for res in PartyOcr(140, 150, 540, 100)
        if RegExMatch(res.Text, "i)party\W*(inv[il1|]te|members)")
            return true
    return false
}

PartyOpenPanel() {
    if PartyPanelUp()
        return true
    loop 3 {
        Stale()
        if !PartyPlusAt(&px, &py) {
            px := 756, py := 160
            if A_Index = 1
                AddLog("Party: didn't see the green + next to the party box, clicking where it usually is")
        }
        Clk(px, py)
        if WaitFor(() => (Stale(), PartyPanelUp()), 3000, 300)
            return true
    }
    return false
}

PartyClosePanel() {
    loop 3 {
        Stale()
        if !PartyPanelUp()
            return
        Clk(660, 191)
        Wait(500)
    }
}

PartyInvite(name) {
    ClosePlayerMenu()
    if !PartyOpenPanel() {
        AddLog("Party: the Party Invite window didn't open")
        SaveDebugShot("party_no_panel")
        return false
    }
    want := PartyNorm(name)
    loop 2 {
        Stale()
        for res in PartyOcr(180, 240, 330, 215)
            for ln in res.Lines
                if PartyNameMatch(ln.Text, want) {
                    ry := Round(240 + ln.y + ln.h / 2)
                    AddLog("Party: inviting " name)
                    Clk(570, ry)
                    Wait(800)
                    PartyClosePanel()
                    return true
                }
        Wait(1000)
    }
    AddLog("Party: " name " isn't in the Party Invite list (not in this server yet, or the name is typed differently)")
    SaveDebugShot("party_no_name")
    PartyClosePanel()
    return false
}

PartyAcceptInvite() {
    Stale()
    if !PartyFindWord("i)^acc[e3]pt", 0, 40, 800, 560, &ax, &ay, &txt)
        return false
    if !RegExMatch(txt, "i)party|inv[il1|]te")
        return false
    AddLog("Party: accepting the Host's invite")
    Clk(ax, ay)
    Wait(1000)
    return true
}

PartyMemberJoin() {
    Step("party: waiting for the Host's invite")
    t0 := A_TickCount
    while A_TickCount - t0 < 300000 {
        if PartyAcceptInvite() {
            PartyBeat("inParty")
            return true
        }
        Wait(1000)
    }
    AddLog("Party: no invite came in 5 minutes")
    return false
}

PartyMemberLobby() {
    Step("party: in the lobby, waiting for the Host to start")
    if PartyAcceptInvite()
        PartyBeat("inParty")
    Wait(1500)
}

PartyEndGate(btn) {
    if !running || !PartyOn()
        return
    if PartyMember() {
        PartyBeat("atEnd")
        return
    }
    if !PartyMembers().Length
        return
    Step("party: waiting for the members to close their popups before " btn)
    t0 := A_TickCount, told := false, waiting := []
    while A_TickCount - t0 < 120000 {
        waiting := []
        for p in PartyMembers()
            if p.Get("state", "") != "atEnd"
                waiting.Push(p["name"])
        if !waiting.Length {
            AddLog("Party: every member closed its popups, pressing " btn)
            return
        }
        if !told && A_TickCount - t0 > 10000
            told := true, AddLog("Party: waiting for " StrJoin(waiting, ", ") " to close the popups before " btn)
        Wait(1000)
    }
    AddLog("Party: " StrJoin(waiting, ", ") " still not ready after 2 min, pressing " btn " anyway")
}

PartyEndPopup() => Det("Xp") || ChestUp() || NightmareMode() && NightmareExtraUp()

PartyEndShown() => Det("EndScreen") || EndButtonsSeen() || FindOpenDungeon(&bx, &by)
    || NightmareMode() && (NightmareEndPic() || NightmareWaitingUp())

PartyMemberEnd() {
    what := lastResult = "win" ? "won" : lastResult = "loss" ? "lost" : "round over"
    AddLog("Party: " what ", closing the popups, then waiting for the Host to start the next map")
    Step("party: closing popups")
    loop 3 {
        ClickAway()
        Wait(600)
    }
    loop 8 {
        Stale()
        if !PartyEndPopup()
            break
        ClickAway()
        Wait(600)
    }
    PartyBeat("atEnd")
    Step("party: popups closed, waiting for the next map to load")
    t0 := A_TickCount, sawEnd := false, goneAt := 0
    while A_TickCount - t0 < 300000 {
        Stale()
        if Det("Lobby") {
            AddLog("Party: back in the lobby")
            return
        }
        if CheckConnection()
            return
        if LoadingScreenUp() || Det("VoteStart") {
            AddLog("Party: the next map is loading")
            return LoadStage()
        }
        if PartyEndPopup() {
            ClickAway()
            goneAt := 0
        } else if PartyEndShown()
            sawEnd := true, goneAt := 0
        else if sawEnd {
            if !goneAt
                goneAt := A_TickCount
            else if A_TickCount - goneAt >= 3000 {
                AddLog("Party: the results went away, the next map is loading")
                return LoadStage()
            }
        }
        Wait(500)
    }
    AddLog("Party: the Host didn't start the next map within 5 min")
}

PartyCheckWindows() {
    if Trim(cfg["partyName"]) = ""
        return Notify("Type this window's Roblox name first", "bad")
    PartyBeat()
    seen := []
    for p in PartyPeers(true) {
        age := (UnixMs() - PartyInt(p, "at")) // 1000
        seen.Push(p["name"] " (" p.Get("role", "?") ", " (PartyInt(p, "running") && age < 120 ? p.Get("state", "") : "not running") ")")
    }
    Notify(seen.Length ? "Other windows: " StrJoin(seen, ", ") : "No other window found in " PartyDir(), seen.Length ? "good" : "bad")
}

StrJoin(arr, sep) {
    s := ""
    for v in arr
        s .= (A_Index > 1 ? sep : "") v
    return s
}
