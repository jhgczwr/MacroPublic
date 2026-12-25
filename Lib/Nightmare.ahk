global nightmareStarted := 0
global nightmareFloor := ""

NightmareMode() => cfg.Has("mode") && cfg["mode"] = "Nightmare"
NightmareInventoryUp() => ColorShare(645, 168, 679, 192, (r, g, b) => r >= 200 && g <= 80 && b <= 80) >= 0.3
    && ColorShare(180, 208, 236, 220, (r, g, b) => b >= 200 && g >= 150 && r <= 120) >= 0.35
    && ColorShare(246, 206, 560, 222, (r, g, b) => r >= 180 && g >= 100 && b <= 90) >= 0.2

NightmareShopUp() => ColorShare(650, 140, 686, 170, (r, g, b) => r >= 180 && g <= 80 && b <= 80) >= 0.3
    && ColorShare(150, 222, 250, 236, (r, g, b) => r >= 220 && g >= 170 && b <= 90) >= 0.2
    && ColorShare(152, 290, 256, 400, (r, g, b) => r >= 180 && g <= 80 && b <= 80) >= 0.4

NightmareCloseInventory() {
    if NightmareInventoryUp() {
        AddLog("Nightmare: the Inventory is open, closing it")
        Clk(661, 178)
        Wait(600)
        return true
    }
    if NightmareShopUp() {
        AddLog("Nightmare: the Stadium Shop is open, closing it")
        Clk(668, 154)
        Wait(600)
        return true
    }
    return false
}

NightmareSurvival() => cfg.Get("nightmareKind", 0) ? true : false
NightmareKindName() => NightmareSurvival() ? "Survival Mode" : "Stadium Fight"

NightmarePickerColours() => ColorShare(291, 222, 506, 248, (r, g, b) => r >= 220 && g >= 170 && b <= 90) >= 0.15
    && RowsWith(276, 285, 284, 365, (r, g, b) => g >= 200 && r <= 110 && b <= 140) >= 0.7
    && RowsWith(405, 285, 413, 365, (r, g, b) => g >= 180 && b >= 180 && r <= 90) >= 0.7

NightmarePickerAt(&sx, &sy, &vx, &vy) {
    sx := 334, sy := 322, vx := 463, vy := 322
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            res := OCR.FromRect(ox + 150, oy + 190, 500, 220, OcrLang(), tf)
            title := 0, st := 0, sv := 0
            for ln in res.Lines {
                if !IsObject(title) && RegExMatch(ln.Text, "i)se[l1I|]ect\W*mode")
                    title := ln
                for wd in ln.Words {
                    if !IsObject(st) && RegExMatch(wd.Text, "i)^\W*stad[il1|]um\W*$")
                        st := wd
                    else if !IsObject(sv) && RegExMatch(wd.Text, "i)^\W*surv[il1|]va[l1I|]\W*$")
                        sv := wd
                }
            }
            if IsObject(title) {
                tx := Round(150 + title.x + title.w / 2), ty := Round(190 + title.y + title.h / 2)
                if tx >= 300 && tx <= 500 && ty >= 200 && ty <= 270
                    sx := tx - 64, sy := ty + 87, vx := tx + 65, vy := ty + 87
                return true
            }
            if IsObject(st) && IsObject(sv) {
                sx := Round(150 + st.x + st.w / 2), sy := Round(190 + st.y + st.h / 2)
                vx := Round(150 + sv.x + sv.w / 2), vy := Round(190 + sv.y + sv.h / 2)
                return true
            }
        }
    }
    return NightmarePickerColours()
}

NightmareStadiumUp(&cx := 0, &cy := 0, &fl := "") {
    cx := 402, cy := 391, fl := ""
    up := false
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            res := OCR.FromRect(ox + 150, oy + 170, 500, 250, OcrLang(), tf)
            for ln in res.Lines {
                mx := 150 + ln.x + ln.w / 2, my := 170 + ln.y + ln.h / 2
                if my <= 230 && RegExMatch(ln.Text, "i)heaven|stad[il1|]um")
                    up := true
                if my >= 365 && my <= 420 && mx >= 320 && mx <= 490 && RegExMatch(ln.Text, "i)c[l1I|]imb\W*f[l1I|]oor\W*(\d+)?", &m) {
                    up := true, cx := Round(mx), cy := Round(my)
                    if m[1] != ""
                        fl := m[1]
                }
            }
            if up
                break
        }
    }
    if up && cx = 402 && cy = 391
        NightmareGreenAt(330, 365, 480, 420, 20, &cx, &cy)
    return up
}

NightmareGreenAt(x1, y1, x2, y2, need, &bx, &by) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        n := 0, sx := 0, sy := 0, y := y1
        while y <= y2 {
            x := x1
            while x <= x2 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if g >= 170 && r <= 150 && b <= 120
                    n++, sx += x, sy += y
                x += 4
            }
            y += 4
        }
        if n >= need {
            bx := Round(sx / n), by := Round(sy / n)
            return true
        }
    }
    return false
}

NightmareStartUp() => ColorShare(320, 440, 475, 480, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.3
    && (PadCancelUp() || ColorShare(345, 510, 450, 540, IsReddish) >= 0.3)

NightmareSurvUp(&hx := 0, &hy := 0) {
    hx := 398, hy := 400
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            res := OCR.FromRect(ox + 170, oy + 160, 470, 280, OcrLang(), tf)
            host := 0, title := false
            for ln in res.Lines {
                if RegExMatch(ln.Text, "i)surv[il1|]va[l1I|]\W*mode|endless|open\W*lobb")
                    title := true
                if !IsObject(host) && RegExMatch(ln.Text, "i)h[o0]st\W*[l1I|][o0]bby")
                    host := ln
            }
            if IsObject(host) {
                hx := Round(170 + host.x + host.w / 2), hy := Round(160 + host.y + host.h / 2)
                return true
            }
            if title {
                if NightmareGreenAt(330, 375, 470, 425, 8, &bx, &by)
                    hx := bx, hy := by
                return true
            }
        }
    }
    return false
}

NightmareHostReady(&hx, &hy) {
    t0 := A_TickCount, same := 0, px := -99, py := -99
    loop {
        Stale()
        if NightmareSurvUp(&x, &y) {
            hx := x, hy := y
            if ColorShare(x - 44, y - 9, x + 44, y + 9, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.3 {
                same := Abs(x - px) <= 4 && Abs(y - py) <= 4 ? same + 1 : 0
                px := x, py := y
                if same >= 2
                    return true
            } else
                same := 0, px := -99
        } else
            same := 0, px := -99
        if A_TickCount - t0 >= 5000
            return false
        Wait(250)
    }
}

NightmareHostLobby(hx, hy) {
    global nightmareFloor
    nightmareFloor := ""
    loop 3 {
        Step("Nightmare: Host Lobby" (A_Index > 1 ? " (again)" : ""))
        if !NightmareHostReady(&hx, &hy) {
            if NightmareStartUp()
                return NightmareGo()
            AddLog("Survival Mode: Host Lobby didn't settle within 5 s, clicking it anyway")
        }
        AddLog("Survival Mode: clicking Host Lobby at " hx "," hy)
        Clk(hx, hy)
        if WaitFor(() => (Stale(), NightmareStartUp() || FoolJoinUp() || OpenPortalRow()), 6000, 250)
            return NightmareGo()
        Stale()
        if !NightmareSurvUp()
            break
    }
    return NightmareFail("host", "'Game will begin soon...' (Start) didn't show after Host Lobby (out of Host Keys?)")
}

NightmareElevatorUp(&gx := 0, &gy := 0) {
    gx := 400, gy := 443
    if ColorShare(312, 430, 488, 454, (r, g, b) => g >= 170 && r <= 150 && b <= 120) < 0.35 || NightmarePublicUp() || NightmareStartUp()
        return false
    if ColorShare(262, 272, 540, 404, (r, g, b) => r >= 140 && g <= 90 && b <= 120) < 0.2
        && !OcrFindWord(270, 135, 260, 45, "i)^\W*[e3][l1I|][e3]vat", &tx, &ty)
        return false
    NightmareGreenAt(300, 420, 500, 466, 20, &gx, &gy)
    return true
}

NightmarePublicUp() => ColorShare(312, 430, 488, 454, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.3
    && RowsWith(276, 285, 284, 370, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.7
    && RowsWith(516, 285, 524, 370, (r, g, b) => g >= 150 && b >= 170 && r <= 110) >= 0.7

NightmareWayUp() => NightmarePublicUp() || NightmareElevatorUp()

NightmareTeleportUp() => RowsWith(188, 205, 200, 300, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.7
    && RowsWith(188, 340, 200, 436, (r, g, b) => g >= 150 && b >= 170 && r <= 110) >= 0.7
    && RowsWith(600, 340, 612, 436, (r, g, b) => g >= 150 && b >= 170 && r <= 110) >= 0.7
    || PickTeleportUp()

NightmareStadiumLobby() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        return RegExMatch(OCR.FromRect(ox + 735, oy + 472, 65, 32, OcrLang(), {scale: 3, grayscale: true}).Text, "i)[e3][l1I|][e3]v|vat[o0]r") > 0
    }
    return false
}

NightmareTravel() {
    Step("Nightmare: waiting for the Heaven's Stadium lobby")
    t0 := A_TickCount, left := false, brightAt := 0
    while A_TickCount - t0 < 120000 {
        Stale()
        light := SigLight(SceneSig())
        if light <= 45
            left := true, brightAt := 0
        else {
            if NightmareStadiumLobby() {
                Wait(2500)
                CloseChat()
                ClosePopups()
                AddLog("Nightmare: in the Heaven's Stadium lobby")
                return true
            }
            if left {
                if !brightAt
                    brightAt := A_TickCount
                else if A_TickCount - brightAt >= 10000 && Det("Lobby")
                    return true
            } else if A_TickCount - t0 > 40000 {
                AddLog("Nightmare: the game didn't teleport to the Heaven's Stadium lobby")
                return false
            }
        }
        if CheckConnection()
            return false
        Wait(500)
    }
    AddLog("Nightmare: the Heaven's Stadium lobby took over 2 minutes to load")
    SaveDebugShot("nightmare_travel")
    return false
}

NightmareToStadium() {
    AddLog("Nightmare: in the first lobby, going to the Heaven's Stadium lobby")
    loop 3 {
        Stale()
        if !NightmareWayUp() {
            if !NightmareTeleportUp() {
                Step("lobby: Play")
                Clk(85, 295)
                if !WaitFor(() => (Stale(), NightmareTeleportUp() || NightmareWayUp()), 5000, 300)
                    continue
            }
            if !NightmareWayUp() {
                Step("lobby: Heaven's Stadium")
                PickTeleportSpot("stadium", &px, &py)
                Wait(400)
                Clk(px, py)
                dark := false
                if !WaitFor(() => (Stale(), dark := SigLight(SceneSig()) <= 45, dark || NightmareWayUp()), 8000, 300) {
                    AddLog("Nightmare: no 'Stadium Elevator' window after Heaven's Stadium")
                    continue
                }
                if dark {
                    if NightmareTravel()
                        return true
                    continue
                }
            }
        }
        if !NightmarePublicUp() {
            Wait(700)
            Stale()
            if !NightmareElevatorUp(&gx, &gy)
                continue
            Step("Nightmare: Go to Floor")
            Clk(gx, gy)
            if !WaitFor(() => (Stale(), NightmarePublicUp()), 5000, 250) {
                AddLog("Nightmare: no 'Public or Private?' window after Go to Floor")
                continue
            }
        }
        Wait(500)
        Step("Nightmare: Public Lobby")
        Clk(335, 325)
        if NightmareTravel()
            return true
    }
    return false
}

NightmareToPicker(&sx, &sy, &vx, &vy) {
    tries := 0, trips := 0
    while tries < 3 {
        Stale()
        if NightmarePickerAt(&sx, &sy, &vx, &vy)
            return true
        way := NightmareWayUp() || NightmareTeleportUp()
        if !way {
            Step("lobby: Play")
            Clk(85, 295)
            t0 := A_TickCount
            while A_TickCount - t0 < 5000 {
                Stale()
                if way := NightmareWayUp() || NightmareTeleportUp()
                    break
                if NightmarePickerAt(&sx, &sy, &vx, &vy)
                    return true
                Wait(300)
            }
        }
        if way {
            if ++trips > 2 || !NightmareToStadium()
                return false
            continue
        }
        tries++
        AddLog("Nightmare: no 'Select Mode:' window after Play" (tries < 3 ? ", trying again" : ""))
        ClosePopups()
    }
    return false
}

StartNightmare() {
    global nightmareStarted, nightmareFloor
    Step("lobby: going to Nightmare (" NightmareKindName() ")")
    Stale()
    if NightmareStartUp()
        return NightmareGo()
    if NightmareSurvival() && NightmareSurvUp(&hx, &hy)
        return NightmareHostLobby(hx, hy)
    way := NightmareWayUp() || NightmareTeleportUp()
    if way || !NightmareStadiumUp(&cx, &cy, &fl) {
        AddLog("In the lobby, going to Nightmare (" NightmareKindName() ")")
        if !way && !NightmarePickerColours() {
            Clk(400, 340), Clk(400, 390)
            CloseChat()
            ClosePopups()
        }
        if !NightmareToPicker(&sx, &sy, &vx, &vy)
            return NightmareFail("entry", "couldn't open 'Select Mode:' (Play; from the first lobby: Play, Heaven's Stadium, Go to Floor, Public Lobby)")
        if NightmareSurvival() {
            Step("Nightmare: Survival Mode")
            Clk(vx, vy)
            hx := 398, hy := 400
            if !WaitFor(() => (Stale(), NightmareSurvUp(&hx, &hy)), 5000, 300)
                return NightmareFail("survival", "the Survival Mode window (Host Lobby) didn't open after Survival Mode")
            return NightmareHostLobby(hx, hy)
        }
        Step("Nightmare: Stadium Fight")
        Clk(sx, sy)
        if !WaitFor(() => (Stale(), NightmareStadiumUp(&cx, &cy, &fl)), 5000, 300)
            return NightmareFail("stadium", "the Heaven's Stadium window didn't open after Stadium Fight")
    }
    nightmareFloor := fl
    Step("Nightmare: Climb Floor" (fl != "" ? " " fl : ""))
    Clk(cx, cy)
    if !WaitFor(() => (Stale(), NightmareStartUp() || FoolJoinUp() || OpenPortalRow()), 5000, 250)
        return NightmareFail("climb", "'Game will begin soon...' (Start) didn't show after Climb Floor")
    return NightmareGo()
}

NightmareGo() {
    global nightmareStarted
    Wait(400)
    Step(NightmareSurvival() ? "starting Survival Mode" : "starting Heaven's Stadium")
    t0 := A_TickCount, goneSince := 0
    loop {
        Stale()
        if OpenPortalFriends()
            continue
        if FoolJoinUp()
            PlayHere(), goneSince := 0
        else if NightmareStartUp()
            StartClick(), goneSince := 0
        else if !goneSince
            goneSince := A_TickCount
        else if A_TickCount - goneSince >= 2000
            break
        if A_TickCount - t0 > 60000 {
            AddLog("Heaven's Stadium didn't start within a minute. Trying again")
            SaveDebugShot("nightmare_start")
            if PadCancelUp()
                Clk(401, 525)
            Wait(1500)
            return false
        }
        Wait(goneSince ? 300 : 1500)
    }
    nightmareStarted++
    AddLog("Heaven's Stadium" (nightmareFloor != "" ? " floor " nightmareFloor : "") " started (" nightmareStarted " this session)")
    LoadStage()
    return true
}

NightmareFail(kind, why) {
    AddLog("Nightmare: " why ". Send Logs\nightmare_" kind "_....bmp in Discord")
    SaveDebugShot("nightmare_" kind)
    Stale()
    if NightmarePublicUp()
        Clk(592, 204)
    else if NightmareElevatorUp()
        Clk(560, 155)
    else if NightmareTeleportUp()
        Clk(627, 147)
    else if PadCancelUp()
        Clk(401, 525)
    else if NightmareStadiumUp()
        Clk(529, 207)
    else if NightmarePickerColours()
        Clk(590, 200)
    else if NightmareSurvival() && NightmareSurvUp()
        Clk(603, 198)
    Wait(1500)
    return false
}

NIGHTMARE_CLICK_DY() => 6

NightmareHordesStep(i, st) {
    i := IsInteger(i) ? "Step " i : i
    if !NightmareMode() {
        AddLog(i ": Auto Hordes is only in Nightmare mode, skipping")
        return
    }
    name := st.count = 3 ? "Yes" : st.count = 1 ? "No" : "Ask", cx := st.count = 3 ? 616 : st.count = 1 ? 496 : 557
    isOn := () => ColorShare(cx - 20, 64, cx + 20, 80, IsReddish) >= 0.35
    if isOn() {
        AddLog(i ": Auto Hordes is already on " name)
        return
    }
    loop 3 {
        Clk(cx, 72)
        Wait(500)
        if isOn() {
            AddLog(i ": pressed " name " next to Auto Hordes")
            return
        }
    }
    AddLog(i ": pressed " name " next to Auto Hordes 3 times, didn't see it turn red (Auto Hordes row not on screen?)")
}
global nightmareAsked := false
NightmareAskStart() {
    global nightmareAsked := true
    Step("Nightmare: pressing No next to Auto Hordes")
    NightmareHordesStep("No at the start", {count: 1})
}

NIGHTMARE_CHARMS() => [[40, 523], [87, 523], [134, 523]]

global nightmareCharms := []
NightmareCharmStep(i, st) {
    global nightmareCharms
    if !NightmareMode() {
        AddLog("Step " i ": charms are only in Nightmare mode, skipping")
        return
    }
    Step("build order: clicking charm " st.slot)
    NightmareCharmClick(st.slot)
    if !(st.HasOwnProp("rep") && st.rep)
        return
    keep := []
    for c in nightmareCharms
        if c.slot != st.slot
            keep.Push(c)
    keep.Push({slot: st.slot, gap: st.count, next: A_TickCount + st.count * 1000, stage: stageStart, clicks: 1})
    nightmareCharms := keep
    NightmareTimersShow()
}

NightmareTimersShow() {
    global nightmareCharms, nightmareWalls
    list := []
    for c in nightmareCharms
        list.Push(["Charm " c.slot, c.next - A_TickCount, c.gap * 1000, c.clicks])
    global abilityReps
    for a in abilityReps
        list.Push(["Slot " a.st.slot " ability", a.next - A_TickCount, a.gap * 1000, a.rounds])
    if IsObject(nightmareWalls)
        list.Push(["Wall replace", nightmareWalls.next - A_TickCount, nightmareWalls.gap * 1000, nightmareWalls.rounds])
    UI("timers", list)
}

NightmareCharmClick(n) {
    p := NIGHTMARE_CHARMS()[ClampInt(n, 1, 3, 1)]
    Clk(p[1], p[2])
    Wait(700)
    Stale()
    if !NightmareInventoryUp()
        return false
    AddLog("Nightmare: clicking charm " n " opened the Inventory (the round is over), closing it")
    NightmareCloseInventory()
    Stale()
    NightmareCharmStop("the round is over (a charm click opened the Inventory)")
    return true
}

NightmareCharmTick() {
    global nightmareCharms
    static invAt := 0
    if NightmareMode() && A_TickCount - invAt > 2000 {
        invAt := A_TickCount
        if NightmareCloseInventory()
            Stale()
    }
    AbilityRepeatTick()
    NightmareWallsTick()
    if !nightmareCharms.Length
        return
    if !stageActive
        return
    due := false
    for c in nightmareCharms
        due := due || A_TickCount >= c.next
    if !due
        return
    if (res := NightmareVictoryDefeat()) != "" {
        NightmareCharmStop(res " showed")
        return
    }
    for c in nightmareCharms {
        if A_TickCount < c.next
            continue
        c.clicks++
        Step("charm " c.slot ": click " c.clicks " (every " c.gap " s until VICTORY / DEFEAT)")
        if NightmareCharmClick(c.slot)
            return
        c.next := A_TickCount + c.gap * 1000
    }
    NightmareTimersShow()
}

global nightmareWalls := ""
NightmareWallsStep(i, st) {
    global nightmareWalls
    if !NightmareMode() {
        AddLog("Step " i ": Walls are only in Nightmare mode, skipping")
        return
    }
    if !NmMySpots("Wall", true).Length {
        AddLog("Step " i ": no Wall spots picked (ModeConfig > Nightmare > My defense spots), skipping")
        return
    }
    rep := st.HasOwnProp("rep") && st.rep
    turn := {at: 1}
    n := NightmareWallsPlace(rep ? "every " st.count " s" : "step " i, false, turn)
    nightmareWalls := rep ? {gap: st.count, next: A_TickCount + st.count * 1000, rounds: 1, empty: n < 0, at: turn.at} : ""
    NightmareTimersShow()
}

NightmareWallsPlace(why, quiet := false, turn := "") => NightmareSpotsPlace("Wall", why, quiet, turn)
NightmareDefItem(name) {
    for d in NIGHTMARE_DEFENSES()
        if d[2] = name
            return d
    return ""
}
NightmareSpotsPlace(name, why, quiet := false, turn := "") {
    it := NightmareDefItem(name)
    spots := NmMySpots(name, true)
    lbl := name = "Wall" ? "Walls" : name
    NightmareMenuShut()
    if !NightmareDefLeft(it[4]) {
        if !quiet
            AddLog(lbl " (" why "): none left, waiting")
        return -1
    }
    baseRed := NightmareRedCount()
    ok := 0, tried := 0, list := "", from := IsObject(turn) && turn.at <= spots.Length ? turn.at : 1, stopAt := 0
    loop spots.Length {
        k := Mod(from + A_Index - 2, spots.Length) + 1, s := spots[k]
        if StageOver() || !NightmareDefMore(it[4], A_Index > 1 && NightmareFast() ? 3000 : 0) {
            stopAt := k
            break
        }
        Step(lbl " (" why "): your " name " spot " k " at " s[1] "," s[2] (s[3] ? ", turned " s[3] "x" : ""))
        res := NightmareDefDrop(it, s, baseRed)
        if res = "none" {
            stopAt := k
            break
        }
        held := res = "held"
        tried++
        if !held
            ok++, list .= (list = "" ? "" : ", ") k
        seen := false
        for q in nmDefSpots
            seen := seen || q[1] = s[1] && q[2] = s[2]
        if !seen
            nmDefSpots.Push([s[1], s[2]])
    }
    AddLog(lbl " (" why "): " ok "/" tried " went down on your " name " spots" (list != "" ? " (spot " list ")" : "")
        . (NightmareDefLeft(it[4]) ? "" : ", none left now")
        . (stopAt && IsObject(turn) ? ". Next time it goes on from spot " stopAt : ""))
    if IsObject(turn)
        turn.at := stopAt ? stopAt : 1
    return ok
}

NightmareDefMore(n, most) {
    t0 := A_TickCount
    while !NightmareDefLeft(n) {
        if A_TickCount - t0 >= most || StageOver()
            return false
        Wait(150)
        Stale()
        NightmareMenuShut()
    }
    return true
}

NightmareWallsTick() {
    global nightmareWalls
    if !IsObject(nightmareWalls) || !stageActive || A_TickCount < nightmareWalls.next
        return
    if (res := NightmareVictoryDefeat()) != "" {
        NightmareCharmStop(res " showed")
        return
    }
    w := nightmareWalls
    n := NightmareWallsPlace("every " w.gap " s", w.empty, w)
    if IsObject(nightmareWalls) {
        w.rounds += n >= 0, w.empty := n < 0
        w.next := A_TickCount + w.gap * 1000
    }
    NightmareTimersShow()
}

NightmareVictoryDefeat() {
    if Det("Victory")
        return "VICTORY"
    if Det("Defeat")
        return "DEFEAT"
    k := TitleColour()
    if NightmareExtraUp()
        return k = "loss" ? "DEFEAT" : "VICTORY"
    if k = "" || !(XpPanelUp() || EndButtonsSeen(true))
        return ""
    return k = "win" ? "VICTORY" : "DEFEAT"
}

NightmareCharmStop(why := "") {
    global nightmareCharms, nightmareWalls
    if IsObject(nightmareWalls) && why != ""
        AddLog("Walls: stopped placing, " why " (placed " nightmareWalls.rounds " time" (nightmareWalls.rounds = 1 ? "" : "s") ")")
    nightmareWalls := ""
    if why != ""
        for c in nightmareCharms
            AddLog("Charm " c.slot ": stopped clicking, " why " (clicked " c.clicks " time" (c.clicks = 1 ? "" : "s") ")")
    nightmareCharms := []
    AbilityRepeatStop(why)
    NightmareTimersShow()
}

NightmareFtOff(&dx, &dy) {
    dx := 0, dy := 0
    try {
        WinGetPos &wx, &wy, , , RBX
        WinGetClientPos &cx, &cy, , , RBX
        dx := wx - CAP_X - cx, dy := wy - CAP_Y - cy
    }
}

NightmareNextPic(&x := 0, &y := 0) {
    static pat := "|<Next Floor>*200$112.X6ACA0SDz07XkkkEsTyA0lss3szw0SD7X7VXzss303kTXzkzswSAT6DzXkA0S0yDz7zXlslsMzyDUkzk1szwTy733V3Xzsy3U723UzlzsC0S0CDzXwD0QQD1z7zkw3w1szzDtz3vxyDyTzXwzwTbzs"
    NightmareFtOff(&dx, &dy)
    if !FT(&x, &y, 300 - dx, 80 - dy, 640 - dx, 180 - dy, 0.15, 0.15, pat)
        return false
    x += dx - 3, y += dy + NIGHTMARE_CLICK_DY()
    return true
}
NightmareReplayPic(&x := 0, &y := 0) {
    static pat := "|<Replay>*200$70.k0MMsEss8QQT033XXVXXlklw0A0CD6CD7W7ksk1ssMswS0z7VXzVXXVVw3wT60C0C307sTlwQ0s1sC0TVzbvwDWTtwNyDzzzzyDzzzzszzzzzszzzzz7zzzzzXzzzzwTzzzzyDzzzzVzzzzztzzzzzjy"
    NightmareFtOff(&dx, &dy)
    if !FT(&x, &y, 300 - dx, 80 - dy, 640 - dx, 180 - dy, 0.15, 0.15, pat)
        return false
    x += dx, y += dy + NIGHTMARE_CLICK_DY()
    return true
}
NightmareReplayKeysPic(&x := 0, &y := 0) {
    static pat := "|<Replay Keys>*200$50.UA16Nnb9s3DlaQtkSQlwNX4SDba30QM7XtvkkTz9tzzzwzzzyTzzzDzzzDzzzvzzzvy"
    NightmareFtOff(&dx, &dy)
    if !FT(&x, &y, 300 - dx, 80 - dy, 640 - dx, 180 - dy, 0.15, 0.15, pat)
        return false
    x += dx + 40, y += dy + NIGHTMARE_CLICK_DY()
    return true
}
NightmareRetryPic(&x := 0, &y := 0) {
    static pat := "|<Retry>*200$55.k0MMwT7sQM0MQSDXy4A0A0D7lzWC760DXszk77VXzlwTw7Xsk1sCDy3lwQ0w77zXwzTVzXbzlzzzzzzzzkzzzzzzzzszzzzzzzzsTzzzzzzzwTzzzzzzzzDk"
    NightmareFtOff(&dx, &dy)
    if !FT(&x, &y, 300 - dx, 80 - dy, 640 - dx, 180 - dy, 0.15, 0.15, pat)
        return false
    x += dx, y += dy + NIGHTMARE_CLICK_DY()
    return true
}
NightmareLobbyPic(&x := 0, &y := 0) {
    static pat := "|<Return to lobby>*200$146.lsk30Msk60Ds3U7wS0Q0M0lsw0AQQyCATXXzbllz733766CAT0667DXX7swztwSDllsllXnl7k1U3nsslyDDyT7XwQSAQMww3wSAzwyCATXnzbllz733766DUz7X0D3U37swzsS0Tls1k1U3sTlss3kQ0lyDDy3UDw70w0s1z7wzTVzDnCTbnztyDzVwzAyNznzzzzzzzzzzzzzzzzzzzzzzzszzzzzzzzzzzzzzzzzzzzzzzyDzzzzzzzzzzzzzzzzzzzzzzz7zzzzzzzzzzzzzzzzzzzzzzzvzU"
    NightmareFtOff(&dx, &dy)
    if !FT(&x, &y, 120 - dx, 80 - dy, 480 - dx, 180 - dy, 0.15, 0.15, pat)
        return false
    x += dx, y += dy + NIGHTMARE_CLICK_DY()
    return true
}
NightmareEndPic() => NightmareNextPic() || NightmareReplayPic() || NightmareReplayKeysPic() || NightmareRetryPic() || NightmareLobbyPic()

global nightmareBtn := "Next Floor"

NightmareNextAt(&bx, &by, &how := "") {
    global nightmareBtn
    Stale()
    how := "picture", nightmareBtn := "Next Floor"
    if NightmareSurvival() && NightmareReplayKeysPic(&bx, &by) {
        nightmareBtn := "Replay"
        return true
    }
    if NightmareNextPic(&bx, &by)
        return true
    if NightmareReplayPic(&bx, &by) {
        nightmareBtn := "Replay"
        return true
    }
    if NightmareReplayKeysPic(&bx, &by) {
        nightmareBtn := "Replay"
        return true
    }
    if NightmareRetryPic(&bx, &by) {
        nightmareBtn := "Retry"
        return true
    }
    how := "its word"
    if OcrFindWord(380, 85, 220, 75, "i)^\W*(next|f[l1I|]oor)\W*$", &bx, &by) {
        by := Max(by, 129)
        return true
    }
    if OcrFindWord(380, 85, 220, 75, "i)^\W*r[e3]p[l1I|]ay\W*$", &bx, &by) {
        by := Max(by, 129), nightmareBtn := "Replay"
        return true
    }
    if OcrFindWord(380, 85, 220, 75, "i)^\W*r[e3]tr[yv]\W*$", &bx, &by) {
        by := Max(by, 129), nightmareBtn := "Retry"
        return true
    }
    nightmareBtn := "Next Floor / Replay / Retry"
    how := "the button colours"
    if FindOpenDungeon(&bx, &by) {
        by := Max(by, 129)
        return true
    }
    how := "its usual spot"
    if ColorShare(430, 112, 540, 136, IsYellowish) >= 0.2 && ColorShare(300, 112, 390, 136, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.2 {
        bx := 486, by := 130
        return true
    }
    how := ""
    return false
}

NightmareEndUp() => (Stale(), NightmareEndPic() || NightmareWaitingUp() || Det("EndScreen") || FindOpenDungeon(&bx, &by))
NightmareWaitingUp() => OcrFindWord(240, 145, 330, 40, "i)^\W*(wa[il1|]t[il1|]ng|p[l1I|]ayers\W*)", &wx, &wy)

NightmareWaitNext(ms) {
    t0 := A_TickCount, since := 0
    while A_TickCount - t0 < ms {
        Stale()
        if Det("Lobby")
            return "lobby"
        if NightmareEndUp()
            since := 0
        else if !since
            since := A_TickCount
        else if A_TickCount - since >= 3000
            return "gone"
        Wait(500)
    }
    return ""
}

NightmareEnd() {
    global nightmareFloor
    what := lastResult = "win" ? "won" : lastResult = "loss" ? "lost" : "round over"
    if ChallengeLeave()
        return
    surv := NightmareSurvival()
    AddLog((surv ? "Survival Mode: " what ", closing the popups, then Replay"
        : "Heaven's Stadium" (nightmareFloor != "" ? " floor " nightmareFloor : "") ": " what ", closing the popups, then Next Floor"))
    how := "", toldLook := false
    Step("Nightmare: closing popups")
    loop 3 {
        ClickAway()
        Wait(600)
    }
    t0 := A_TickCount, seen := false, lastGone := 0, toldMin := 0
    loop {
        if seen := NightmareNextAt(&bx, &by, &how)
            break
        Stale()
        if Det("Lobby")
            return
        if CheckConnection()
            return
        if A_TickCount - t0 >= 3000 && !toldLook {
            toldLook := true
            AddLog("Nightmare: " (surv ? "Replay" : "Next Floor") " not found yet (picture, word, colours), still clicking popups away")
            SaveDebugShot("nightmare_nonext")
        }
        if (mins := (A_TickCount - t0) // 60000) > toldMin {
            toldMin := mins
            AddLog("Nightmare: still looking for " (surv ? "Replay" : "Next Floor / Replay / Retry") " (" mins " min), not going to the lobby")
        }
        if A_TickCount - t0 >= 15000 && A_TickCount - lastGone >= 30000 {
            lastGone := A_TickCount
            if (w := NightmareWaitNext(3500)) = "gone" {
                AddLog(surv ? "Survival Mode: the results went by themselves, playing again" : "Heaven's Stadium: the results went by themselves, playing the next floor")
                LoadStage()
                return
            }
            if w = "lobby"
                return
            continue
        }
        ClickAway()
        Wait(700)
    }
    PartyEndGate(nightmareBtn)
    CountNmLoot(true)
    wt := NightmareWaitingText(), party := RegExMatch(wt, "(\d+)\s*/\s*(\d+)", &wm) && Integer(wm[2]) > 1
    what := "", clicks := 0, t1 := A_TickCount, toldMin := 0
    loop {
        clicks++
        Step("Nightmare: " nightmareBtn (clicks > 1 ? " (try " clicks ")" : ""))
        if clicks <= 3 || !Mod(clicks, 10)
            AddLog("Nightmare: clicking " nightmareBtn " at " bx "," by " (found by " how ")" (clicks > 1 ? ", try " clicks : ""))
        SaveDebugShot("nightmare_nextclick")
        Clk(bx, by)
        RbxMove(637, 528)
        Step("Nightmare: waiting for the next " (surv ? "round" : "floor") (party ? " (the party's votes)" : ""))
        if (what := NightmareWaitNext(party ? 60000 : 8000)) != ""
            break
        if CheckConnection()
            return
        if (mins := (A_TickCount - t1) // 60000) > toldMin {
            toldMin := mins
            AddLog("Nightmare: still on the results " mins " min after " nightmareBtn ", pressing it again (not going to the lobby)")
        }
        while !NightmareNextAt(&bx, &by, &how) {
            if (what := NightmareWaitNext(3500)) != ""
                break 2
            if CheckConnection()
                return
            ClickAway()
            Wait(700)
        }
    }
    if what = "lobby"
        return
    if lastResult = "win" && IsInteger(nightmareFloor) && nightmareBtn = "Next Floor"
        nightmareFloor := nightmareFloor + 1
    AddLog(surv ? "Survival Mode: replaying" : "Heaven's Stadium" (nightmareFloor != "" ? " floor " nightmareFloor : "") ": the next floor started")
    LoadStage()
}

NightmareToLobby() {
    Step("Nightmare: Return to lobby")
    if NightmareLobbyPic(&bx, &by) || OcrFindWord(200, 85, 220, 75, LobbyWordRe(), &bx, &by) {
        Clk(bx, by)
        Wait(800)
    }
    BackToLobby()
}

STADIUM_MAP() => "Heaven's Stadium"

NightmareWaitingText() {
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            t := Trim(RegExReplace(OCR.FromRect(ox + 240, oy + 145, 330, 40, OcrLang(), tf).Text, "\s+", " "))
            if RegExMatch(t, "i)wa[il1|]t|p[l1I|]ayers")
                return SubStr(t, 1, 40)
        }
    }
    return ""
}

NIGHTMARE_DEFENSES() => [["nmWall", "Wall", "7", 1], ["nmSniper", "Sniper Tower", "", 6], ["nmDecoy", "Decoy", "8", 2],
    ["nmMine", "Landmine", "9", 3], ["nmCannon", "Cannon", "0", 4], ["nmGummy", "Gummy", "-", 5]]

NightmareFast() => MultiFarming()

NightmareInHand(baseRed) => NightmareRedCount() >= baseRed + 5

NightmareRedCount() {
    if !NightmareFast()
        return NightmareRedZones().Count
    hits := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        y := oy + 65
        while y < oy + 510 {
            x := ox + 35
            while x < ox + 770 {
                c := scr.GetColor(x, y, 0)
                hits += (c >> 16 & 0xFF) >= 180 && (c >> 8 & 0xFF) <= 30 && (c & 0xFF) <= 30
                x += 10
            }
            y += 10
        }
    }
    return hits
}

NightmareWaitHand(baseRed, want, most) {
    t0 := A_TickCount
    loop {
        if NightmareInHand(baseRed) = want
            return true
        if A_TickCount - t0 >= most
            return false
        Wait(30)
    }
}

NightmareDefDrop(it, s, baseRed) {
    if !NightmareFast() {
        NightmareDefPick(it, s[3])
        Wait(250)
        Clk(s[1], s[2])
        Wait(350)
        held := NightmareInHand(baseRed)
        Keys("q")
        Wait(250)
        Stale()
        NightmareMenuShut()
        return held ? "held" : "down"
    }
    if !NightmareDefPick(it, s[3], baseRed) && !NightmareDefLeft(it[4])
        return "none"
    Wait(100)
    Clk(s[1], s[2])
    held := !NightmareWaitHand(baseRed, false, 400)
    if held {
        Wait(150)
        if NightmareMenuShut()
            return "held"
        Clk(s[1], s[2])
        held := !NightmareWaitHand(baseRed, false, 400)
        if NightmareMenuShut(held ? 0 : 300)
            return "down"
    }
    if held
        Keys("q")
    Wait(120)
    Stale()
    NightmareMenuShut()
    return held ? "held" : "down"
}

NightmareMenuShut(most := 0) {
    t0 := A_TickCount
    while !NightmareMenuUp() {
        if A_TickCount - t0 >= most
            return false
        Wait(40)
    }
    loop 3 {
        CloseMenuClick()
        t0 := A_TickCount
        while A_TickCount - t0 < 600 {
            Wait(60)
            if !NightmareMenuUp()
                return true
        }
    }
    AddLog("Nightmare: a menu is open and doesn't close")
    return true
}

NightmareMenuUp() => (Stale(), NewMenu())

NightmareDefPick(it, turn := 0, baseRed := -1) {
    NightmareMenuShut()
    if it[3] != ""
        Keys(it[3])
    else {
        NightmareDefCard(it[4], &x, &y)
        Clk(x + 19, y + 19)
    }
    seen := true
    if NightmareFast() && baseRed >= 0
        Wait(80), seen := NightmareWaitHand(baseRed, true, 1000)
    else
        Wait(1000)
    NightmareTurnTo(it[2], turn)
    return seen
}

global nmTurn := 0, nmTurnWin := 0
NightmareTurnTo(name, want) {
    global nmTurn, nmTurnWin
    if !IndexOf(NM_TURN_ITEMS(), name)
        return 0
    n := NM_SPOT_TURNS()
    try win := WinExist(RBX)
    catch
        win := 0
    static turns := Map()
    if win != nmTurnWin
        turns[nmTurnWin] := nmTurn, nmTurn := turns.Get(win, 0), nmTurnWin := win
    have := nmTurn
    press := Mod(Mod(want, n) - have + n, n)
    loop press {
        Keys("r")
        nmTurn := Mod(have + A_Index, n)
        Wait(NightmareFast() ? 500 : 1000)
    }
    if press
        AddLog("Nightmare: " name " turned " press "x (the defenses' turn was " have ", now " Mod(want, n) ")")
    return press
}

NightmareDefCard(n, &x, &y) {
    x := [21, 68, 115][Mod(n - 1, 3) + 1], y := 323 + 48 * ((n - 1) // 3)
}
NightmareDefOrange(n) {
    NightmareDefCard(n, &x, &y)
    hits := 0, total := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        py := y + 22
        while py <= y + 37 {
            px := x + 12
            while px <= x + 37 {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                hits += r > 200 && g > 110 && b < 90, total++
                px += 2
            }
            py += 2
        }
    }
    return total ? hits / total : 0
}
NightmareDefLeft(n) => NightmareDefOrange(n) >= 0.06

NightmareDefenses(only := "", mark := 0) {
    items := []
    for it in NIGHTMARE_DEFENSES()
        if only != "" ? it[2] = only : cfg.Get(it[1], 0)
            items.Push(it)
    if !items.Length
        return [false, "No defense items switched on (ModeConfig > Nightmare > Defense)"]
    own := Map(), allOwn := true
    for it in items {
        ms := NmMySpots(it[2])
        if ms.Length
            own[it[2]] := ms
        else
            allOwn := false
    }
    Step("Nightmare: finding the enemy path for the defenses")
    skipPath := allOwn && NightmareFast()
    spots := skipPath ? [] : NightmarePathSpots(40)
    red := Map()
    if skipPath
        Step("Nightmare: every defense goes on your picked spots")
    else if !spots.Length && allOwn
        AddLog("Nightmare: no pink path seen, every defense uses your picked spots")
    else if !spots.Length && own.Count && only = "" {
        keep := []
        for it in items
            if own.Has(it[2])
                keep.Push(it)
        items := keep
        AddLog("Nightmare: no pink path seen, only the defenses with picked spots go down")
        SaveDebugShot("nightmare_path")
    }
    else if !spots.Length && only = "Wall"
        AddLog("Nightmare: no pink path seen, the Walls use only the white lines")
    else if !spots.Length {
        AddLog("Nightmare: no enemy path seen on screen, the defenses aren't placed this round. Send Logs\nightmare_path_....bmp in Discord")
        SaveDebugShot("nightmare_path")
        return [false, "No enemy path seen on screen (pink stripes)"]
    }
    Stale()
    done := "", used := Map(), skipped := 0, out := 0, decoys := [], pool := "", mines := []
    allRandom := cfg.Get("nmDecoyAllRandom", 0)
    placed := [], refilled := 0, missed := 0
    tried := [], pathReads := 1
    baseRed := NightmareRedCount()
    wallSpots := [], wallTried := [], wallLog := "", wallHeld := false, wallReads := 0
    for it in items
        if it[2] = "Wall" && !own.Has("Wall") && NightmareDefLeft(it[4]) {
            wallSpots := NightmareWallScan(&wallDots), wallHeld := true, wallReads := 1
            list := ""
            for i, p in wallSpots
                list .= (i > 1 ? ", " : "") i " " p[1] "," p[2]
            AddLog("Nightmare: " wallSpots.Length " Wall spots on the white lines (Wall in hand, nearest the core first): " (list = "" ? "none" : list))
            if mark
                NightmareMarkSpots(wallDots, wallSpots, mark)
            break
        }
    for it in items {
        if !NightmareDefLeft(it[4]) {
            done .= (done = "" ? "" : ", ") it[2] " none left"
            continue
        }
        if own.Has(it[2]) {
            put := 0, ok := 0
            for s in own[it[2]] {
                if !NightmareDefLeft(it[4])
                    break
                Step("Nightmare: " it[2] " (" (it[3] = "" ? "card " it[4] : it[3]) ") on your spot " A_Index " at " s[1] "," s[2])
                res := NightmareDefDrop(it, s, baseRed)
                if res = "none"
                    break
                held := res = "held"
                if held
                    missed++
                else
                    placed.Push([s[1], s[2]]), ok++
                AddLog("Nightmare: " it[2] " on your spot " A_Index " (" s[1] "," s[2] (s[3] ? ", turned " s[3] "x" : "") "): " (held ? "stayed in hand" : "went down"))
                tried.Push([s[1], s[2]]), nmDefSpots.Push([s[1], s[2]])
                if !nightmareAsked && !manualRun && cfg.Get("nmAskStart", 0) && !Det("VoteStart") {
                    AddLog("Nightmare: the start vote is gone with defenses still to place, pressing No first")
                    NightmareAskStart()
                }
                put++
            }
            done .= (done = "" ? "" : ", ") it[2] " " ok "/" put " on your spots" (NightmareDefLeft(it[4]) ? " (still some left)" : ", none left")
            continue
        }
        put := 0, tries := 0
        while tries < 15 {
            tries++
            if it[2] = "Decoy" {
                NightmareDefPick(it)
                Wait(400)
                Stale()
                red := NightmareRedTiles()
            }
            s := 0, sk := 0, best := -1
            if it[2] = "Decoy" && allRandom {
                if !IsObject(pool) {
                    pool := NightmareDecoyPool()
                    AddLog("Nightmare: Random Decoys, picking from " pool.Length " points on the path")
                }
                free := []
                for p in pool
                    if !NightmareInRed(red, p[1], p[2]) && !NightmareNearAny(decoys, p, 35) && !NightmareNearUsed(used, spots, p, 35)
                        free.Push(p)
                if free.Length
                    s := free[Random(1, free.Length)], sk := "r" s[1] "," s[2]
            }
            if it[2] = "Decoy" && !decoys.Length && !IsObject(s) && cfg.Get("nmDecoyRandom", 0) {
                free := []
                for k, p in spots
                    if !used.Has(k) && !NightmareInRed(red, p[1], p[2])
                        free.Push(k)
                if free.Length
                    sk := free[Random(1, free.Length)], s := spots[sk]
            }
            if it[2] = "Landmine" && (m := NightmareMineSpot(mines, tried))
                s := m, sk := "m" m[1] "," m[2]
            if it[2] = "Wall" {
                if !wallHeld && wallReads {
                    NightmareDefPick(it)
                    Wait(400)
                    wallSpots := NightmareWhiteLineSpots(40), wallHeld := true, wallReads++
                }
                for k, p in wallSpots
                    if !NightmareNearAny(placed, p, 35) && !NightmareNearAny(wallTried, p, 20) {
                        s := p, sk := "w" k
                        break
                    }
            }
            for k, p in (IsObject(s) ? [] : spots) {
                if used.Has(k)
                    continue
                if allRandom && NightmareNearAny(decoys, p, 35)
                    continue
                if it[2] = "Decoy" && NightmareInRed(red, p[1], p[2]) {
                    skipped++
                    continue
                }
                if it[2] != "Decoy" || !decoys.Length {
                    s := p, sk := k
                    break
                }
                d := 999999
                for q in decoys
                    d := Min(d, (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2)
                if d > best
                    best := d, s := p, sk := k
            }
            if IsObject(s) {
                used[sk] := 1
                if it[2] = "Decoy"
                    decoys.Push(s)
                if it[2] = "Landmine"
                    mines.Push(s)
            }
            if !IsObject(s) && !refilled && !(it[2] = "Decoy" && allRandom) {
                refilled := 1, added := 0
                for p in NightmarePathSpots(80, 20) {
                    if NightmareNearAny(placed, p, 20)
                        continue
                    dup := false
                    for k, q in spots
                        if !used.Has(k) && (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2 < 400 {
                            dup := true
                            break
                        }
                    if !dup
                        spots.Push([p[1], p[2]]), added++
                }
                AddLog("Nightmare: path spots ran out at the " it[2] ", " added " more found 20 px apart")
                if added {
                    if it[2] = "Decoy"
                        Keys("q"), Wait(200)
                    tries--
                    continue
                }
            }
            if !IsObject(s) {
                AddLog("Nightmare: no more path spots for the " it[2] (it[2] = "Decoy" ? " (off the red tiles)" : ""))
                if it[2] = "Decoy" || (it[2] = "Wall" && wallHeld)
                    Keys("q"), wallHeld := false
                out := 1
                break
            }
            Step("Nightmare: " it[2] " (" (it[3] = "" ? "card " it[4] : it[3]) ") " (SubStr(sk, 1, 1) = "w" ? "on a white line" : "on the path") " at " s[1] "," s[2] "  (try " tries ")")
            if it[2] = "Wall" && wallHeld
                wallHeld := false
            else if it[2] != "Decoy" {
                NightmareDefPick(it, 0, baseRed)
                Wait(NightmareFast() ? 100 : 250)
            }
            Clk(s[1], s[2])
            if NightmareFast()
                held := !NightmareWaitHand(baseRed, false, 500)
            else
                Wait(350), held := NightmareInHand(baseRed)
            if held
                missed++
            else
                placed.Push([s[1], s[2]])
            if it[2] = "Wall" {
                AddLog("Nightmare: Wall " put + 1 " at " s[1] "," s[2] (SubStr(sk, 1, 1) = "w" ? " (white line, " wallSpots.Length " spots on read " wallReads ")" : " (path)") ": " (held ? "stayed in hand" : "went down"))
                wallLog .= (wallLog = "" ? "" : ", ") (SubStr(sk, 1, 1) = "w" ? "line " : "path ") s[1] "," s[2] (held ? " x" : " ok")
                wallTried.Push([s[1], s[2]])
            }
            Keys("q")
            Wait(250)
            Stale()
            NightmareMenuShut()
            tried.Push([s[1], s[2]]), nmDefSpots.Push([s[1], s[2]])
            if !nightmareAsked && !manualRun && cfg.Get("nmAskStart", 0) && !Det("VoteStart") {
                AddLog("Nightmare: the start vote is gone with defenses still to place, pressing No first")
                NightmareAskStart()
            }
            fresh := refilled ? NightmarePathSpots(80, 20) : NightmarePathSpots(40)
            if fresh.Length {
                spots := fresh, used := Map(), pool := "", pathReads++
                for k, p in spots
                    if NightmareNearAny(tried, p, 20)
                        used[k] := 1
            }
            put++
            if !NightmareDefLeft(it[4])
                break
        }
        left := NightmareDefLeft(it[4])
        done .= (done = "" ? "" : ", ") it[2] " " put " tr" (put = 1 ? "y" : "ies") (left ? " (still some left)" : ", none left")
        if out
            break
    }
    AddLog("Nightmare: defenses on the enemy path before the start: " done
        . (missed ? " (" missed " click" (missed = 1 ? "" : "s") " where it stayed in hand)" : "")
        . (red.Count ? " (" red.Count " red tiles seen" (skipped ? ", the Decoy skipped " skipped " spots on them" : "") ")" : ""))
    return [true, done " (" spots.Length " path spots, path read " pathReads " time" (pathReads = 1 ? "" : "s") (wallLog != "" ? ", lines read " wallReads " time" (wallReads = 1 ? "" : "s") "; Walls: " wallLog : "") ")"]
}

NightmareMineSpot(mines, blocked) {
    dots := NightmarePathDots()
    if dots.Length < 20 && nightmarePathMem.Length
        dots := nightmarePathMem
    r := 90
    while r <= 330 {
        best := "", bestCos := 2, bestOff := 99
        for p in dots {
            dx := p[1] - 400, dy := p[2] - 290, d := Sqrt(dx ** 2 + dy ** 2)
            off := Abs(d - r)
            if off > 15 || NightmareNearAny(blocked, p, 35)
                continue
            worst := -1
            for q in mines {
                qx := q[1] - 400, qy := q[2] - 290, qd := Sqrt(qx ** 2 + qy ** 2)
                if qd > 0
                    worst := Max(worst, (dx * qx + dy * qy) / (d * qd))
            }
            if worst < bestCos - 0.001 || (Abs(worst - bestCos) <= 0.001 && off < bestOff)
                best := [p[1], p[2]], bestCos := worst, bestOff := off
        }
        if IsObject(best)
            return best
        r += 40
    }
    return ""
}

NightmareDecoyPool() {
    out := []
    dots := NightmarePathDots()
    if dots.Length < 20 && nightmarePathMem.Length
        dots := nightmarePathMem
    for p in dots
        if (p[1] - 400) ** 2 + (p[2] - 290) ** 2 >= 3600
            out.Push([p[1], p[2]])
    return out
}
NightmareNearAny(list, p, r) {
    for q in list
        if (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2 < r ** 2
            return true
    return false
}
NightmareNearUsed(used, spots, p, r) {
    for k in used
        if IsInteger(k) && (p[1] - spots[k][1]) ** 2 + (p[2] - spots[k][2]) ** 2 < r ** 2
            return true
    return false
}

global nightmarePathMem := []

NightmareRememberPath() {
    global nightmarePathMem
    hits := NightmarePathDots()
    nightmarePathMem := hits.Length >= 20 ? hits : []
    AddLog("Nightmare: " (nightmarePathMem.Length ? "the enemy path remembered for this round (" hits.Length " dots)" : "no enemy path seen before the start, nothing remembered"))
    NightmareRememberNoUnit()
}

global nightmareNoUnitCells := Map()

NightmareRememberNoUnit() {
    global nightmareNoUnitCells
    zones := NightmareRedZones()
    held := ""
    if zones.Count < 5 {
        for i, sl in cfg["slots"]
            if sl.on && sl.count >= 1 && i <= 6 {
                held := i
                break
            }
        if held != "" {
            Keys(String(held))
            Wait(450)
            Stale()
            zones := NightmareRedZones()
            Keys("q")
            Wait(200)
        }
    }
    nightmareNoUnitCells := zones
    AddLog("Nightmare: " (zones.Count ? zones.Count " red no-units cells remembered" (held != "" ? " (with unit " held " in hand)" : "") : "no red no-units areas seen"))
}

NightmareRedZones() {
    cells := Map()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        cy := 60
        while cy < 510 {
            cx := 30
            while cx < 770 {
                n := 0, h := 0, y := cy
                while y < cy + 10 {
                    x := cx
                    while x < cx + 10 {
                        c := scr.GetColor(ox + x, oy + y, 0)
                        n++, h += (((c >> 16) & 0xFF) >= 180 && ((c >> 8) & 0xFF) <= 30 && (c & 0xFF) <= 30)
                        x += 3
                    }
                    y += 3
                }
                if h * 2 >= n
                    cells[cx "," cy] := 1
                cx += 10
            }
            cy += 10
        }
    }
    return cells
}

NightmareNoUnit(x, y) {
    if !nightmareNoUnitCells.Count
        return false
    cx := 30 + (x - 30) // 10 * 10, cy := 60 + (y - 60) // 10 * 10
    loop 3 {
        ddy := (A_Index - 2) * 10
        loop 3
            if nightmareNoUnitCells.Has((cx + (A_Index - 2) * 10) "," (cy + ddy))
                return true
    }
    return false
}

NmPathPoly() => [[175, 70], [630, 70], [630, 470], [175, 470]]
NmPathBoxText(v) {
    v := Trim(String(v))
    pts := []
    if !InStr(v, "|") {
        f := StrSplit(v, ",", " ")
        if f.Length != 4
            return ""
        for x in f
            if !IsNumber(x)
                return ""
        a := Number(f[1]), b := Number(f[2]), c := Number(f[3]), d := Number(f[4])
        x1 := Min(a, c), x2 := Max(a, c), y1 := Min(b, d), y2 := Max(b, d)
        pts := [[x1, y1], [x2, y1], [x2, y2], [x1, y2]]
    } else
        for e in StrSplit(v, "|") {
            f := StrSplit(e, ",", " ")
            if f.Length != 2 || !IsNumber(f[1]) || !IsNumber(f[2])
                return ""
            pts.Push([f[1], f[2]])
        }
    if pts.Length < 3 || pts.Length > 24
        return ""
    out := "", minX := 800, maxX := 0, minY := 600, maxY := 0
    for p in pts {
        x := Max(0, Min(800, Round(Number(p[1])))), y := Max(0, Min(600, Round(Number(p[2]))))
        minX := Min(minX, x), maxX := Max(maxX, x), minY := Min(minY, y), maxY := Max(maxY, y)
        out .= (out = "" ? "" : "|") x "," y
    }
    if maxX - minX < 20 || maxY - minY < 20
        return ""
    return out = "175,70|630,70|630,470|175,470" ? "" : out
}
NmPathCuts() => []
NmPathCutText(v) {
    out := "", n := 0
    for e in StrSplit(Trim(String(v)), ";") {
        f := StrSplit(e, ",", " ")
        if f.Length != 4 || n >= 8
            continue
        ok := true
        for x in f
            if !IsNumber(x)
                ok := false
        if !ok
            continue
        a := Number(f[1]), b := Number(f[2]), c := Number(f[3]), d := Number(f[4])
        x1 := Max(0, Min(790, Round(Min(a, c)))), y1 := Max(0, Min(590, Round(Min(b, d))))
        x2 := Min(800, Max(x1 + 10, Round(Max(a, c)))), y2 := Min(600, Max(y1 + 10, Round(Max(b, d))))
        out .= (out = "" ? "" : ";") x1 "," y1 "," x2 "," y2, n++
    }
    return out
}

NM_SPOT_ITEMS() => ["Wall", "Decoy", "Landmine", "Cannon", "Gummy", "Sniper Tower"]
NmMySpots(name, any := false) {
    out := []
    if !any && !cfg.Get("nmMySpots", 0) && MultiPicked("nmSpots") = ""
        return out
    for e in StrSplit(NmSpotsText(MultiVal("nmSpots")), "|") {
        i := InStr(e, "=")
        if !i || SubStr(e, 1, i - 1) != name
            continue
        for p in StrSplit(SubStr(e, i + 1), ";") {
            f := StrSplit(p, ",")
            out.Push([Integer(f[1]), Integer(f[2]), f.Length >= 3 ? Integer(f[3]) : 0])
        }
    }
    return out
}
NM_SPOT_TURNS() => 4
NM_TURN_ITEMS() => ["Cannon", "Gummy"]
NmSpotsText(v) {
    out := ""
    for e in StrSplit(Trim(String(v)), "|") {
        i := InStr(e, "=")
        if !i || !IndexOf(NM_SPOT_ITEMS(), name := SubStr(e, 1, i - 1))
            continue
        list := "", n := 0
        for p in StrSplit(SubStr(e, i + 1), ";") {
            f := StrSplit(p, ",", " ")
            if f.Length < 2 || f.Length > 3 || !IsNumber(f[1]) || !IsNumber(f[2]) || n >= 20
                continue
            r := IndexOf(NM_TURN_ITEMS(), name) && f.Length = 3 && IsNumber(f[3]) ? Mod(Mod(Round(Number(f[3])), NM_SPOT_TURNS()) + NM_SPOT_TURNS(), NM_SPOT_TURNS()) : 0
            list .= (list = "" ? "" : ";") Max(0, Min(800, Round(Number(f[1])))) "," Max(0, Min(600, Round(Number(f[2])))) (r ? "," r : ""), n++
        }
        if list != ""
            out .= (out = "" ? "" : "|") name "=" list
    }
    return out
}
NmSpotSaves(v) {
    out := "", n := 0
    for e in StrSplit(String(v), "~") {
        if !(p := InStr(e, ":")) || n >= 20
            continue
        name := SubStr(Trim(RegExReplace(SubStr(e, 1, p - 1), "[~:|=,;]", " ")), 1, 24)
        spots := NmSpotsText(SubStr(e, p + 1))
        if name = "" || spots = ""
            continue
        out .= (n++ ? "~" : "") name ":" spots
    }
    return out
}

NmPathRow(pts, y) {
    xs := []
    loop pts.Length {
        p := pts[A_Index], q := pts[Mod(A_Index, pts.Length) + 1]
        if (p[2] > y) != (q[2] > y) {
            xc := p[1] + (y - p[2]) * (q[1] - p[1]) / (q[2] - p[2])
            i := xs.Length + 1
            while i > 1 && xs[i - 1] > xc
                i--
            xs.InsertAt(i, xc)
        }
    }
    spans := []
    i := 1
    while i < xs.Length
        spans.Push([xs[i], xs[i + 1]]), i += 2
    return spans
}

NightmarePathDots() {
    dots := []
    pts := NmPathPoly(), cuts := NmPathCuts()
    minX := 800, maxX := 0, minY := 600, maxY := 0
    for p in pts
        minX := Min(minX, p[1]), maxX := Max(maxX, p[1]), minY := Min(minY, p[2]), maxY := Max(maxY, p[2])
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        y := minY
        while y <= maxY {
            spans := NmPathRow(pts, y + 0.5)
            x := minX
            while x <= maxX {
                inside := false
                for sp in spans
                    if x >= sp[1] && x <= sp[2] {
                        inside := true
                        break
                    }
                if inside
                    for ct in cuts
                        if x >= ct[1] && x <= ct[3] && y >= ct[2] && y <= ct[4] {
                            inside := false
                            break
                        }
                if inside {
                    c := scr.GetColor(ox + x, oy + y, 0)
                    r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
                    if r >= 210 && g >= 90 && g <= 175 && b >= 100 && b <= 190 && r - b >= 50
                        dots.Push([x, y])
                }
                x += 3
            }
            y += 3
        }
    }
    return dots
}

NightmareWhiteLineDots() {
    dots := [], hit := Map()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        y := 70
        while y <= 470 {
            x := 175
            while x <= 630 {
                c := scr.GetColor(ox + x, oy + y, 0)
                r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
                if b >= 140 && g >= 105 && r >= 95 && b - r >= 20 && b - g >= 15 && b - r <= 85 && Abs(r - g) <= 35 {
                    L := (r + g + b) / 3
                    if (L - NightmareLum(scr, ox + x - 5, oy + y) >= 18 && L - NightmareLum(scr, ox + x + 5, oy + y) >= 18)
                    || (L - NightmareLum(scr, ox + x, oy + y - 5) >= 18 && L - NightmareLum(scr, ox + x, oy + y + 5) >= 18) {
                        dark := false
                        for d in [[-3, -3], [0, -3], [3, -3], [-3, 0], [3, 0], [-3, 3], [0, 3], [3, 3]]
                            if NightmareLum(scr, ox + x + d[1], oy + y + d[2]) < 35 {
                                dark := true
                                break
                            }
                        if !dark
                            hit[x "," y] := 1
                    }
                }
                x += 3
            }
            y += 3
        }
    }
    for k in hit {
        xy := StrSplit(k, ","), x := Integer(xy[1]), y := Integer(xy[2]), n := 0
        for d in [[0, 3], [0, -3], [0, 6], [0, -6], [3, 0], [-3, 0], [6, 0], [-6, 0], [3, 3], [-3, -3], [3, -3], [-3, 3]]
            if hit.Has((x + d[1]) "," (y + d[2]))
                n++
        if n >= 2
            dots.Push([x, y])
    }
    return dots
}
NightmareWallScan(&dots := "") {
    NightmareDefPick(NIGHTMARE_DEFENSES()[1])
    Wait(400)
    Stale()
    dots := NightmareWhiteLineDots()
    return NightmareWhiteLineSpots(40, , , dots)
}
NightmareLum(scr, x, y) {
    c := scr.GetColor(x, y, 0)
    return (((c >> 16) & 0xFF) + ((c >> 8) & 0xFF) + (c & 0xFF)) / 3
}
NightmareWhiteLineSpots(need, gap := 35, minD := 60, dots := "") {
    s := ""
    if !IsObject(dots)
        dots := NightmareWhiteLineDots()
    for i, p in dots {
        d := Sqrt((p[1] - 400) ** 2 + (p[2] - 290) ** 2)
        if d >= minD
            s .= Format("{:06d}", Round(d * 10)) "|" i "`n"
    }
    spots := []
    if s = ""
        return spots
    for ln in StrSplit(Sort(RTrim(s, "`n")), "`n") {
        p := dots[Integer(StrSplit(ln, "|")[2])]
        if !NightmareNearAny(spots, p, gap)
            spots.Push([p[1], p[2]])
        if spots.Length >= need
            break
    }
    return spots
}

NightmareMarkSpots(dots, spots, ms) {
    WinGetClientPos &ox, &oy, &cw, &ch, RBX
    g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
    g.BackColor := "010101", g.MarginX := 0, g.MarginY := 0
    for p in dots
        g.Add("Text", "x" (p[1] - 1) " y" (p[2] - 1) " w3 h3 Background33FF33")
    g.SetFont("s8 bold", "Segoe UI")
    for i, p in spots
        g.Add("Text", "x" (p[1] - 9) " y" (p[2] - 7) " w18 h14 Center 0x200 BackgroundFFE000 c000000", i)
    g.Show("x" ox " y" oy " w" cw " h" ch " NoActivate")
    WinSetTransColor("010101", g)
    try Wait(ms)
    finally g.Destroy()
}

NightmarePathSpots(need, gap := 35, minD := 60) {
    hits := []
    dots := NightmarePathDots()
    if dots.Length < 20 && nightmarePathMem.Length
        dots := nightmarePathMem
    for p in dots {
        d := Sqrt((p[1] - 400) ** 2 + (p[2] - 290) ** 2)
        if d >= minD
            hits.Push([p[1], p[2], d])
    }
    if hits.Length < 20
        return []
    s := ""
    for i, h in hits
        s .= Format("{:06d}", Round(h[3] * 10)) "|" i "`n"
    s := Sort(RTrim(s, "`n"))
    spots := []
    for ln in StrSplit(s, "`n") {
        h := hits[Integer(StrSplit(ln, "|")[2])]
        ok := true
        for p in spots
            if (h[1] - p[1]) ** 2 + (h[2] - p[2]) ** 2 < gap ** 2 {
                ok := false
                break
            }
        if ok
            spots.Push([h[1], h[2]])
        if spots.Length >= need
            break
    }
    return spots
}

NightmareRedTiles() {
    cells := Map()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        cy := 70
        while cy < 470 {
            cx := 175
            while cx < 630 {
                n := 0, h := 0, y := cy
                while y < cy + 10 {
                    x := cx
                    while x < cx + 10 {
                        c := scr.GetColor(ox + x, oy + y, 0)
                        r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
                        n++, h += (r >= 125 && r <= 205 && g >= 50 && g <= 120 && b >= 70 && b <= 125 && r - b >= 35 && r - g >= 55)
                        x += 2
                    }
                    y += 2
                }
                if h * 2 >= n
                    cells[cx "," cy] := 1
                cx += 10
            }
            cy += 10
        }
    }
    return cells
}

NightmareInRed(cells, x, y) {
    if !cells.Count
        return false
    cx := 175 + (x - 175) // 10 * 10, cy := 70 + (y - 70) // 10 * 10
    loop 3 {
        ddy := (A_Index - 2) * 10
        loop 3
            if cells.Has((cx + (A_Index - 2) * 10) "," (cy + ddy))
                return true
    }
    sides := 0
    for d in [[-10, 0], [10, 0], [0, -10], [0, 10]] {
        loop 16 {
            if cells.Has((cx + d[1] * A_Index) "," (cy + d[2] * A_Index)) {
                sides++
                break
            }
        }
    }
    return sides = 4
}

NightmareUnitPathPoints() {
    out := []
    path := NightmarePathSpots(30, 30, 50)
    if !path.Length {
        AddLog("Nightmare: no enemy path seen for the units, placing with your spots / pattern")
        return out
    }
    for p in path
        for d in [[-22, 0], [22, 0], [0, -22], [0, 22], [0, 0]] {
            x := p[1] + d[1], y := p[2] + d[2]
            if x < 40 || x > 760 || y < 90 || y > 500 || NoPlace(x, y)
                continue
            near := false
            for q in out
                if (q.x - x) ** 2 + (q.y - y) ** 2 < 18 ** 2 {
                    near := true
                    break
                }
            if !near
                out.Push({x: x, y: y})
        }
    AddLog("Nightmare: units placed near the enemy path first (" out.Length " spots along " path.Length " path points)")
    return out
}

NightmareExtraUp() => ColorShare(585, 216, 705, 229, (r, g, b) => r > 220 && g > 170 && b < 90) >= 0.2
    && ColorShare(545, 366, 625, 380, (r, g, b) => g > 170 && r < 150 && b < 120) >= 0.1
    && ColorShare(665, 366, 745, 380, (r, g, b) => r > 150 && g < 90 && b < 90) >= 0.1

global nightmareExtraAt := -99999
NightmareExtraPanel() => NightmareExtraUp() || A_TickCount - nightmareExtraAt < 30000

NightmareExtra() {
    global nightmareExtraAt
    nightmareExtraAt := A_TickCount
    use := cfg.Get("nmExtra", 0)
    AddLog("Nightmare: Extra Rewards, " (use ? "Use Boosts" : "Don't Use") " (ModeConfig > Nightmare > ExtraRewards)")
    Step("Nightmare: Extra Rewards: " (use ? "Use Boosts" : "Don't Use"))
    loop 3 {
        Clk(use ? 585 : 703, 373)
        Wait(700)
        Stale()
        if !NightmareExtraUp()
            return true
    }
    AddLog("Nightmare: the Extra Rewards window didn't close")
    SaveDebugShot("nightmare_extra")
    return false
}
