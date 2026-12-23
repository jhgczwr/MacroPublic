global infWave := 0, infWaveAt := 0, infHits := 0, infLow := 0, infBest := 0, infRuns := 0
global infBusy := false, infVotes := 0, infVoteAt := 0

InfMode() => cfg.Has("mode") && cfg["mode"] = "Infinite"
INF_MAP() => cfg.Has("infMap") && IndexOf(INF_MAPS(), cfg["infMap"]) ? cfg["infMap"] : "Planet Greenie"
InfStopWave() => ClampInt(cfg.Get("infStopWave", 0), 0, 999, 0)
InfRound() => InfMode() && !challengeOn

InfSessionReset() {
    global infBest := 0, infRuns := 0
    InfRoundReset()
}

InfRoundReset() {
    global infWave := 0, infWaveAt := A_TickCount, infHits := 0, infLow := 0, infVotes := 0, infVoteAt := 0
}

StartInfinite() {
    world := INF_MAP(), stop := InfStopWave()
    Step("lobby: going to Infinite")
    AddLog("In the lobby, going to " world " Infinite" (stop ? " (Vote to Lose at wave " stop ")" : ""))
    Clk(400, 340), Clk(400, 390)
    CloseChat()
    if !PadWalk() {
        AddLog("Couldn't reach a Story pad. Send Logs\infinite_entry_....bmp in Discord so it can be fixed")
        SaveDebugShot("infinite_entry")
        Wait(3000)
        return
    }
    ClosePopups()
    if !PadList(false, &read)
        return InfFail("list", "couldn't switch the list to the Main Stages (read: " SubStr(read, 1, 120) ")")
    found := WorldFind(world, INF_MAPS(), &sx, &sy)
    if !found {
        AddLog("Infinite: " world " not seen in the list yet (read: " SubStr(worldLastRead, 1, 120) "), looking again")
        Wait(5000)
        found := WorldFind(world, INF_MAPS(), &sx, &sy)
    }
    if !found
        return InfFail("world", "couldn't find " world " in the world list (read: " SubStr(worldLastRead, 1, 120) ")")
    Clk(sx, sy + 8)
    Wait(1000)
    Stale()
    if !InfPick(&read)
        return InfFail("stage", "couldn't pick Infinite on " world ", is it unlocked? (read: " SubStr(read, 1, 120) ")")
    if !PadStart("Infinite")
        return
    AddLog(world " Infinite started")
    LoadStage(world)
}

InfPick(&read := "") {
    loop 3 {
        ScrollAt(289, 290, -5)
        Clk(289, 244)
        Wait(600)
        Stale()
        read := InfTitle()
        if RegExMatch(read, "i)[il1|]nf[il1|]n|\bmode\b")
            return true
    }
    return !RegExMatch(read, "i)\bact\b")
}

InfTitle() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        return Trim(RegExReplace(OCR.FromRect(ox + 350, oy + 215, 230, 40, OcrLang(), {scale: 2, grayscale: true}).Text, "\s+", " "))
    }
    return ""
}

InfFail(kind, why) {
    AddLog("Infinite: " why ". Send Logs\infinite_" kind "_....bmp in Discord")
    SaveDebugShot("infinite_" kind)
    Clk(401, 525)
    Wait(1500)
}

InfWaveOf(text) {
    if !RegExMatch(text, "i)w[a@]ve\W*([\dOQIl|]{1,4})(?![A-Za-z\d])", &m)
        return -1
    n := RegExReplace(RegExReplace(m[1], "i)[OQ]", "0"), "i)[Il|]", "1")
    return Integer(n)
}

InfReadWave() {
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            n := InfWaveOf(OCR.FromRect(ox + 120, oy + 50, 180, 32, OcrLang(), tf).Text)
            if n >= 0
                return n
        }
    }
    return -1
}

InfWaveSeen(n, now) {
    global infWave, infWaveAt, infHits, infLow
    if n < 0
        return false
    if n > infWave + 3 + (now - infWaveAt) // 2000 {
        infHits := 0
        return false
    }
    if n < infWave {
        infHits := 0, infLow++
        if infLow < 3
            return false
    }
    changed := n != infWave
    infLow := 0
    if changed
        infWave := n, infWaveAt := now
    infHits := InfStopWave() && n >= InfStopWave() ? infHits + 1 : 0
    return changed
}

InfVoteDue(now) => InfStopWave() && infHits >= 2 && infVotes < 5 && (!infVoteAt || now - infVoteAt >= 30000)

InfTick() {
    global infBusy, infVotes, infVoteAt
    static last := 0
    if infBusy || !InfRound() || !stageActive || camBusy || camFineBusy || settingsBusy || A_TickCount - last < 3000
        return
    last := A_TickCount
    infBusy := true
    try {
        if InfWaveSeen(InfReadWave(), A_TickCount)
            UpdateMapLabel()
        if InfVoteDue(A_TickCount) && !InfOver() {
            infVotes++, infVoteAt := A_TickCount
            AddLog("Infinite: wave " infWave " reached, Vote to Lose")
            if InfVoteLose()
                WaitFor(InfOver, 20000, 500)
            else {
                AddLog("Infinite: the Vote to Lose didn't go through" (infVotes < 5 ? ", trying again in 30 s" : ". Playing on until the round is lost"))
                SaveDebugShot("infinite_vote")
            }
            infVoteAt := A_TickCount
        }
    } finally infBusy := false
}

InfOver() {
    Stale()
    return Det("Xp") || Det("EndScreen") || Det("Next") || EndButtonsSeen(true) || EndByColour()
}

InfVoteLose() {
    global settingsBusy
    Step("Infinite: Vote to Lose")
    voted := false
    settingsBusy := true
    try {
        Stale()
        if NewMenu() {
            Clk(277, 226)
            Wait(300)
        }
        Clk(26, 570)
        Wait(600)
        if InfLoseRow(&ry) {
            loop 3 {
                Clk(520, ry + 6)
                if WaitFor(InfPopupUp, 2500, 200) {
                    Clk(322, 343)
                    if voted := WaitFor(() => !InfPopupUp(), 2500, 200)
                        break
                }
            }
        }
        if !InfOver()
            CloseSettings()
    } finally settingsBusy := false
    return voted
}

InfLoseRow(&y) {
    if InfLoseAt(&y)
        return true
    ScrollAt(400, 215, -30)
    Wait(500)
    loop 25 {
        if InfLoseAt(&y)
            return true
        ScrollAt(400, 215, 1)
        Wait(350)
    }
    return false
}

InfLoseAt(&y) {
    static re := "i)^\W*[l1I|][o0]se\W*$"
    if !OcrFindWord(225, 180, 250, 225, re, &x, &y)
        return false
    Wait(300)
    return OcrFindWord(225, 180, 250, 225, re, &x, &y)
}

InfPopupUp() {
    Stale()
    return ColorShare(265, 330, 375, 354, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.4
        && ColorShare(425, 330, 535, 354, (r, g, b) => r >= 150 && g <= 70 && b <= 70) >= 0.3
}

InfLabel() => (infWave ? "Wave <em>" infWave "</em>" : "Infinite") (Max(infBest, infWave) ? " · best " Max(infBest, infWave) : "")

InfRecord() {
    global infRuns, infBest
    infRuns++
    infBest := Max(infBest, infWave)
    UpdateMapLabel()
}

InfReplay() {
    AddLog("Infinite: round " infRuns " over" (infWave ? " at wave " infWave " (best " infBest ")" : "") ", replaying")
    if ChallengeLeave()
        return
    Step("replaying Infinite")
    PartyEndGate("Replay")
    ClickOpenDungeon()
    Wait(800)
    if WaitFor(() => (Stale(), !Det("EndScreen")), 10000, 250)
        LoadStage(INF_MAP())
}
