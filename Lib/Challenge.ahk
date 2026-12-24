global challengeOn := false

ChallengeSlot(stamp := A_NowUTC) => (DateDiff(stamp, "19700101000000", "Seconds") - 120) // 1800

ChallengeLobby() {
    global challengeOn
    challengeOn := false
    return ChallengeDue()
}

ChallengeDue() {
    if challengeOn || MultiSolo() || !cfg.Has("autoChallenge") || !cfg["autoChallenge"]
        return false
    if cfg.Has("mode") && cfg["mode"] = "Fool's Hunt"
        return false
    return ChallengeSlot() != (cfg.Has("challengeSlot") ? cfg["challengeSlot"] : 0)
}

StartChallenge() {
    global challengeOn
    cfg["challengeSlot"] := ChallengeSlot()
    SaveConfig()
    Step("lobby: going to the challenge")
    AddLog("A new challenge is up, playing it once")
    Clk(400, 340), Clk(400, 390)
    CloseChat()
    if !ChallengeWalk()
        return ChallengeFail("entry", "couldn't reach the challenge's door (no Join Matchmaking)")
    PlayHere()
    loop 6 {
        Wait(500)
        if OcrFindWord(150, 420, 500, 70, "i)^already$", &ax, &ay) {
            AddLog("Challenge already cleared this half hour (no rewards), back to farming")
            Clk(401, 525)
            Wait(1000)
            return ChallengeStepOff()
        }
    }
    if !PadStart("Challenge", false)
        return ChallengeStepOff()
    challengeOn := true
    AddLog("Challenge started")
    LoadStage()
}

ChallengeWalk() {
    loop 2 {
        before := SceneSig()
        Clk(764, 475)
        Wait(700)
        Clk(302, 413)
        Step("waiting for the teleport")
        WaitAreaTeleport(before)
        FocusRoblox()
        Step("walking to the challenge")
        SendKeys("{a down}")
        sig0 := SceneSig(), nudged := false
        loop 32 {
            Wait(250)
            Stale()
            if FoolJoinUp()
                break
            if A_Index = 8 && !nudged && SigDiff(SceneSig(), sig0) < 20 {
                nudged := true
                SendKeys("{a up}")
                Clk(400, 470)
                Wait(200)
                SendKeys("{a down}")
            }
        }
        SendKeys("{a up}")
        Wait(300)
        if FoolJoinUp()
            return true
    }
    return false
}

ChallengeStepOff() {
    SendKeys("{d down}")
    Wait(1000)
    SendKeys("{d up}")
}

ChallengeFail(kind, why) {
    AddLog("Challenge: " why ". Back to farming. Send Logs\challenge_" kind "_....bmp in Discord")
    SaveDebugShot("challenge_" kind)
}

LobbyWordRe() => "i)^\W*(return|[l1i|]obb[yv])\W*$"

ChallengeEnded() {
    global challengeOn
    AddLog("Challenge " (lastResult = "win" ? "won" : lastResult = "loss" ? "lost" : "over") ", back to farming")
    Step("challenge over: back to the lobby")
    loop 150 {
        Stale()
        if Det("Lobby")
            return (challengeOn := false)
        if BackLobbyPick()
            continue
        if Det("Next")
            ClickDet("Next", 0, -40, 5000)
        else if OcrFindWord(300, 95, 200, 55, LobbyWordRe(), &lx, &ly)
            Clk(lx, ly)
        else
            ClickAway()
        Wait(600)
    }
    if BackToLobby()
        challengeOn := false
}

ChallengeLeave() {
    if OrderDue() {
        AddLog("Order list: " OrderModeName(cfg["mode"]) "'s time is up, back to the lobby")
        BackToLobby()
        return true
    }
    if !ChallengeDue()
        return false
    AddLog("A new challenge is up, back to the lobby for it")
    BackToLobby()
    return true
}
