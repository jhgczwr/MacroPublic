global mtStarted := 0

MistyTowerMode() => cfg.Has("mode") && cfg["mode"] = "Misty Tower"
MistyTowerLobby() => cfg.Get("mtLobby", 0) ? true : false
MistyTowerNoStraight() => MistyTowerMode()
MistyTowerWalkMs() => ClampInt(cfg.Get("mtWalkMs", 2500), 500, 10000, 2500)

PickTeleportUp() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + 200, oy + 130, 400, 70, OcrLang(), {scale: 2, grayscale: true}).Text
        return RegExMatch(t, "i)p[il1|]ck\W*te[l1I|]e?port") > 0
    }
    return false
}

PickTeleportSpot(where, &x, &y) {
    x := where = "summer" || where = "regular" ? 512 : 287
    y := where = "misty" || where = "regular" ? 390 : 252
}

MistyTowerTalkUp(&bx, &by) {
    bx := 0, by := 0
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            res := OCR.FromRect(ox + 200, oy + 440, 400, 60, OcrLang(), tf)
            for ln in res.Lines
                if RegExMatch(ln.Text, "i)v[il1|]ew\W*event|event\W*tower") {
                    bx := Round(200 + ln.x + ln.w / 2), by := Round(440 + ln.y + ln.h / 2)
                    return true
                }
            if RegExMatch(res.Text, "i)how\W*does|[l1I|]eave")
                return true
        }
    }
    return false
}

MistyTowerPanelUp() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + 225, oy + 100, 350, 150, OcrLang(), {scale: 2, grayscale: true}).Text
        return RegExMatch(t, "i)m[il1|]sty\W*tower") > 0
    }
    return false
}

MistyTowerWalk(ms) {
    FocusRoblox()
    try {
        SendKeys("{w down}")
        Wait(ms)
        SendKeys("{w up}")
    } finally
        ReleaseKeys()
    Wait(400)
}

MistyTowerTalk() {
    loop 3 {
        Stale()
        if MistyTowerPanelUp()
            return true
        FocusRoblox()
        SendKeys("{e down}")
        Wait(80)
        SendKeys("{e up}")
        t0 := A_TickCount, up := false
        while A_TickCount - t0 < 4000 {
            Wait(300)
            if MistyTowerPanelUp()
                return true
            if up := MistyTowerTalkUp(&bx, &by)
                break
        }
        if !up {
            AddLog("Misty Tower: Flutter didn't answer E" (A_Index < 3 ? ", walking a bit closer" : ""))
            MistyTowerWalk(500)
            continue
        }
        Wait(1500)
        MistyTowerTalkUp(&bx, &by)
        Step("Misty Tower: View Event Tower")
        Clk(bx ? bx : 288, by ? by : 480)
        if WaitFor(() => (Stale(), MistyTowerPanelUp()), 4000, 300)
            return true
    }
    return MistyTowerPanelUp()
}

MistyTowerToPanel() {
    loop 3 {
        Stale()
        if MistyTowerPanelUp()
            return true
        Step("lobby: Play")
        Clk(85, 295)
        PickTeleportSpot("misty", &mx, &my)
        if !WaitFor(PickTeleportUp, 5000, 300) {
            if !MistyPickerAt(&mx, &my) {
                AddLog("Misty Tower: no 'Pick Teleport' window after Play" (A_Index < 3 ? ", trying again" : ""))
                ClosePopups()
                continue
            }
        }
        before := SceneSig()
        Step("lobby: Misty Village")
        Clk(mx, my)
        Step("lobby: waiting for the teleport to Misty Village")
        WaitAreaTeleport(before, true)
        Step("walking to the Event Tower")
        MistyTowerWalk(MistyTowerWalkMs())
        Step("Misty Tower: talking to Flutter (E)")
        if MistyTowerTalk()
            return true
        AddLog("Misty Tower: the Misty Tower window didn't open" (A_Index < 3 ? ", trying again" : ""))
        ClosePopups()
        if A_Index < 3
            BackToLobby()
    }
    return MistyTowerPanelUp()
}

StartMistyTower() {
    global mtStarted
    Step("lobby: going to Misty Tower")
    AddLog("In the lobby, going to Misty Tower")
    Clk(400, 340), Clk(400, 390)
    CloseChat()
    ClosePopups()
    if !MistyTowerToPanel()
        return MistyTowerFail("entry", "couldn't open the Misty Tower window (Play, Misty Village, W, E on Flutter, View Event Tower)")
    Wait(500)
    if !MistyTowerPadStart()
        return false
    mtStarted++
    AddLog("Misty Tower started (" mtStarted " this session)")
    LoadStage(MISTY_MAP())
    return true
}

MistyTowerPadStart() {
    Step("Misty Tower: Start")
    Clk(400, 438)
    Wait(1000)
    t0 := A_TickCount, clearSince := 0
    while A_TickCount - t0 < 60000 {
        Stale()
        if SigLight(SceneSig()) <= 25
            return true
        if OpenPortalFriends() {
            Step("Misty Tower: Open (Friends Only)")
            clearSince := 0
            continue
        }
        if FoolJoinUp() {
            Step("Misty Tower: Play Here")
            PlayHere()
            Wait(1200)
            clearSince := 0
            continue
        }
        if MistyTowerPanelUp() {
            Clk(400, 438)
            Wait(1500)
            clearSince := 0
            continue
        }
        if PadCancelUp() {
            Step("Misty Tower: Start (Game will begin soon)")
            StartClick()
            Wait(2000)
            clearSince := 0
            continue
        }
        if !clearSince
            clearSince := A_TickCount
        else if A_TickCount - clearSince >= 3000
            return true
        Wait(300)
    }
    return MistyTowerFail("start", "the floor didn't start within a minute (Start, Open (Friends Only), Start)")
}

MistyTowerFail(kind, why) {
    AddLog("Misty Tower: " why ". Send Logs\mtower_" kind "_....bmp in Discord")
    SaveDebugShot("mtower_" kind)
    Stale()
    if PadCancelUp()
        Clk(401, 525)
    ClosePopups()
    Wait(1500)
    return false
}

MistyTowerEnd() {
    what := lastResult = "win" ? "won" : lastResult = "loss" ? "lost" : "round over"
    if ChallengeLeave()
        return
    if MistyTowerLobby() {
        AddLog("Misty Tower: " what ", back to the lobby to start again")
        MistyToLobby()
        return
    }
    btn := lastResult = "loss" ? "Retry" : "Next Floor"
    Step("Misty Tower: " btn)
    PartyEndGate(btn)
    gone := false
    loop 3 {
        Stale()
        if MistyEndWord("i)^\W*(next|retry|rep[l1I|]ay)\W*$", &bx, &by) || FindOpenDungeon(&bx, &by)
            Clk(bx, by)
        else if A_Index = 1
            ClickOpenDungeon()
        if gone := WaitFor(() => !MistyEndUp(), 12000, 400)
            break
    }
    if !gone {
        AddLog("Misty Tower: " btn " didn't take, back to the lobby to start again")
        BackToLobby()
        return
    }
    AddLog("Misty Tower: " what ", pressed " btn)
    MistyTowerNextLoad()
}

MistyTowerNextLoad() {
    Step("Misty Tower: waiting for the next floor")
    t0 := A_TickCount
    while A_TickCount - t0 < 10000 {
        Stale()
        if !FoolGear() || Det("Lobby")
            break
        Wait(250)
    }
    Stale()
    if Det("Lobby")
        return
    LoadStage(MISTY_MAP())
}

MISTY_MAP() => "Misty Village"

MistyPickerAt(&x, &y) {
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            res := OCR.FromRect(ox + 100, oy + 90, 600, 420, OcrLang(), tf)
            title := 0
            for ln in res.Lines {
                if RegExMatch(ln.Text, "i)v[il1|]{2}age\W*stag")
                    continue
                if !IsObject(title) && RegExMatch(ln.Text, "i)want\s*to\s*p[l1I|]ay|where\s*do\s*you|p[il1|]ck\W*te[l1I|]e?port")
                    title := ln
                for wd in ln.Words
                    if RegExMatch(wd.Text, "i)^\W*m[il1|]sty\W*$") {
                        x := Round(100 + wd.x + wd.w / 2), y := Round(90 + wd.y + wd.h / 2)
                        return true
                    }
            }
            if IsObject(title) && RegExMatch(title.Text, "i)p[il1|]ck\W*te[l1I|]e?port") {
                PickTeleportSpot("misty", &x, &y)
                return true
            }
            if IsObject(title) {
                x := Round(100 + title.x + title.w / 2), y := Round(90 + title.y + title.h / 2) + 88
                return true
            }
        }
    }
    return false
}

MistyEndWord(re, &bx, &by) => OcrFindWord(120, 30, 560, 170, re, &bx, &by) || OcrFindWord(0, 300, 800, 300, re, &bx, &by)

MistyEndUp() {
    Stale()
    return Det("EndScreen") || FindOpenDungeon(&bx, &by)
}

MistyToLobby() {
    Step("Misty Tower: Return to lobby")
    if MistyEndWord(LobbyWordRe(), &bx, &by) {
        Clk(bx, by)
        Wait(800)
    }
    BackToLobby()
}
