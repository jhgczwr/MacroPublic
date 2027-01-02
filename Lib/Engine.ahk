#Requires AutoHotkey v2.0

global RBX := "ahk_exe RobloxPlayerBeta.exe"
global AA_PLACE_ID := 8304191830
global CAP_X := -5, CAP_Y := 1, STRIP := 0
global WIN_W := 816, WIN_H := 638
global SNAP_AGE := 90
global EnterNew := "|<>*109$59.00000000000000000000Dzk03s0000E0U04E0000Xz008U00017zznlrzDz2840o0c2F24Tcxz7nrXw81lsyD7X3sFzWF4G06A0Xz4W8YTwE17y94F8zsU204G8WM2F07zzblwTwy07zA61UTkk4"
global YenHud := "|<>*84$8.zzzzaQD3kwDbzs"

global running := false
global paused := false
global manualRun := false
global cancelManual := false
global pauseTotal := 0
global pausedAt := 0
global stageActive := false
global stageStart := 0
global walkedHere := false
global MOVE_FLAG := A_ScriptDir "\Settings\click_to_move_on"
global bossDone := false
global chestsDone := false
global curMap := "Unknown"
global mapHow := ""
global dungeonTotal := 20
global curDepth := ""
global prevDepth := ""
global icFloor := 0
global icFloors := 0
global lastMapRaw := ""
global lastCurseRaw := ""
global placedUnits := []
global menuTimes := []
global placeUnsure := Map()
global unseenFound := []
global allPlaced := false
global lastResult := ""
global defeatStreak := 0
global idleSince := 0
global snapTick := 0
global closeStreak := 0
global slotStops := Map()
global slotPrice := Map()
global slotCap := Map()
global goodSpots := Map()
CapKey(n) => n "|" curMap (ElemTeamsOn() ? "|" cfg["team"] : "") NdCapTag()
global slotOne := Map()
global autoOpenSeen := false
global autoOpenOff := false
global clickOpened := 0
global slotFull := Map()
global mapFull := 0

SlotRoom(n, need) {
    if slotCap.Has(CapKey(n))
        need := Min(need, slotCap[CapKey(n)] - CountPlaced(n))
    if slotFull.Get(n, -1) = stageStart
        need := 0
    if mapFull && A_TickCount - mapFull < 60000
        need := 0
    return Max(0, need)
}
global postStage := 0
global foolReplayAt := 0
global lastGain := 0
global stat := {runs: 0, wins: 0, losses: 0, rooms: 0, chests: 0, dungeons: 0, startTick: 0, streak: 0,
    pearls: 0, pearlRounds: 0, pearlMissed: 0, lastPearls: -1,
    candy: 0, tickets: 0, lastCandy: -1, lastTickets: -1, nmRounds: 0, nmMissed: 0}

class MacroStop extends Error {
}
class MacroRecover extends MacroStop {
}

DetDefs() {
    static d := 0
    if IsObject(d)
        return d
    d := Map()
    DetAdd(d, "Lobby", "Lobby", 740, 508, 796, 536, 0, AreaText21, AreaText)
    DetAdd(d, "EnterDungeon", "Enter dungeon (lobby)", 310, 395, 495, 440, 0.2, EnterDungeon)
    DetAdd(d, "RoomBorder", "Room picker", 200, 340, 600, 437, 0.2, DungeonRoomBorder)
    DetAdd(d, "Enter", "Room Enter button", 120, 425, 680, 500, 0.2, Enter, EnterNew)
    DetAdd(d, "FinalRoom", "Final room label", 434, 215, 479, 230, 0, FinalRoom)
    DetAdd(d, "Shop", "Shop", 140, 200, 375, 250, 0.15, Shop)
    DetAdd(d, "Shrine", "Shrine", 140, 200, 375, 250, 0.15, Shrine)
    DetAdd(d, "ShrineAccept", "Shrine accept", 334, 395, 672, 483, 0, ShrineAccept)
    DetAdd(d, "ShrineDeny", "Shrine deny", 334, 395, 672, 483, 0, DenyShrine)
    DetAdd(d, "Chest", "Chest room", 140, 200, 604, 261, 0.15, ChestRoom, ChestRoomLuck)
    DetAdd(d, "DungeonContinue", "Dungeon continue", 380, 385, 615, 490, 0.15, DungeonContinue)
    DetAdd(d, "FinishText", "Finish dungeon text", 174, 102, 631, 545, 0, FinishDungeonText)
    DetAdd(d, "FinishButton", "Finish button", 174, 102, 631, 545, 0, DungeonFinish)
    DetAdd(d, "FinishDungeon", "Dungeon cleared popup", 240, 180, 565, 480, 0.1, FinishDungeon)
    DetAdd(d, "DungeonDeath", "Out of lives", 370, 225, 545, 300, 0.1, DungeonDeath)
    DetAdd(d, "DeathContinue", "Out of lives: continue", 308, 391, 494, 437, 0, DungeonDeathContinue)
    DetAdd(d, "RedX", "Red X close", 588, 107, 780, 249, 0, DungeonRedX)
    DetAdd(d, "VoteStart", "Vote start", 301, 64, 503, 154, 0.15, VoteStart, VoteStartLaptop)
    DetAdd(d, "Yen", "Yen counter", 340, 537, 468, 557, 0, YenHud)
    DetAdd(d, "Units", "Units button", 0, 280, 832, 377, 0.15, Units)
    DetAdd(d, "Spawn", "Teleport to Spawn (settings)", 215, 160, 596, 480, 0.2, Spawn)
    DetAdd(d, "Max", "Max upgrade (button)", 225, 388, 278, 412, 0, MaxText)
    DetAdd(d, "MaxNew", "Max upgrade (title)", 255, 234, 299, 250, 0, MaxTextNew)
    DetAdd(d, "AutoOff", "Ability auto: off", 342, 253, 401, 281, 0, AutoOff)
    DetAdd(d, "Chat", "Chat window open", 123, 50, 156, 79, 0, OpenChat)
    DetAdd(d, "UnitExit", "Unit info close", 300, 190, 360, 250, 0, UnitExit)
    DetAdd(d, "Next", "Next button", 260, 400, 390, 450, 0, NextText)
    DetAdd(d, "Xp", "XP / rewards", 575, 145, 641, 210, 0, XpText)
    DetAdd(d, "Victory", "Victory", 150, 176, 492, 279, 0, VictoryText, VictoryText2, VictoryTextApril)
    DetAdd(d, "Defeat", "Defeat", 150, 176, 492, 279, 0, DefeatText, DefeatText2)
    DetAdd(d, "EndScreen", "Results buttons", 80, 85, 739, 224, 0, LobbyText, LobbyText2)
    DetAdd(d, "Elyssia", "Elyssia summon", 14, 226, 150, 282, 0, ElyssiaSummons)
    return d
}

DetAdd(d, name, label, x1, y1, x2, y2, err, pats*) {
    joined := ""
    for p in pats
        joined .= p
    d[name] := {label: label, area: [x1, y1, x2, y2], baseArea: [x1, y1, x2, y2], err: err,
        std: joined, pats: joined, custom: "", box: ""}
}

DetOrder() => ["Lobby", "EnterDungeon", "RoomBorder", "Enter", "FinalRoom", "Shop", "Shrine", "ShrineAccept",
    "ShrineDeny", "Chest", "DungeonContinue", "FinishDungeon", "DungeonDeath", "DeathContinue", "RedX",
    "VoteStart", "Yen", "Units", "Spawn", "Max", "MaxNew", "AutoOff", "Chat", "UnitExit", "Next", "Xp", "Victory",
    "Defeat", "EndScreen", "FinishText", "Elyssia"]

SetDetCustom(name, text, box := "") {
    d := DetDefs()
    if !d.Has(name)
        return
    o := d[name]
    o.custom := text, o.box := box
    o.pats := o.std text
    o.area := o.baseArea.Clone()
    if IsObject(box) && box.Length = 4 {
        o.area[1] := Min(o.area[1], box[1] - 20), o.area[2] := Min(o.area[2], box[2] - 20)
        o.area[3] := Max(o.area[3], box[3] + 20), o.area[4] := Max(o.area[4], box[4] + 20)
    }
}

ClearDetCustom(name) {
    d := DetDefs()
    if !d.Has(name)
        return
    o := d[name]
    o.custom := "", o.box := "", o.pats := o.std, o.area := o.baseArea.Clone()
}

Det(name, &x := "", &y := "") {
    o := DetDefs()[name]
    a := o.area
    if !FT(&x, &y, a[1], a[2], a[3], a[4], o.err, o.err, o.pats)
        return name = "Lobby" && LobbyByText(&x, &y) || name = "Shop" && ShopByText()
    if !OnAd(x, y, &b)
        return true
    for r in [[a[1], a[2], a[3], Min(a[4], b[2] - 1)], [a[1], a[2], Min(a[3], b[1] - 1), a[4]]]
        if r[3] > r[1] + 4 && r[4] > r[2] + 4 && FT(&x, &y, r[1], r[2], r[3], r[4], o.err, o.err, o.pats) && !OnAd(x, y)
            return true
    return false
}

LobbyByText(&x := "", &y := "") {
    static last := -9999, hit := false, told := false, win := ""
    if win = RBX && A_TickCount - last < 2500 {
        if hit
            x := 767, y := 522
        return hit
    }
    last := A_TickCount, hit := false, win := RBX
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 735, oy + 472, 65, 32, OcrLang(), {scale: 3, grayscale: true}).Text
        hit := RegExMatch(txt, "i)\bar[e3c]?a?[s5]\b|[e3]l[e3]v|vat[o0]r") > 0
    }
    if hit {
        x := 767, y := 522
        if !told {
            told := true
            AddLog("Found the lobby by its text (the Areas / Elevator button's label)")
            SaveDebugShot("lobby")
        }
    }
    return hit
}

AdBox() {
    static pts := 0, last := -9999, box := 0
    if A_TickCount - last < 400
        return box
    last := A_TickCount, box := 0
    if !IsObject(pts) {
        pts := []
        for e in StrSplit("1,0,F8E100|70,0,E0CB02|3,1,FFE300|54,1,FFE300|103,1,FFE300|1,2,FFE000|41,2,FFE000|72,2,E0C502|128,2,FFE000|35,3,E0C202|64,3,FFDD00|127,3,FFDD00|17,4,EFCB01|43,4,FFD900|65,4,FFD900|89,4,CDAF03|127,4,FFD900|10,5,FFD600|28,5,FFD600|45,5,FFD600|64,5,FED500|81,5,FFD600|111,5,D8B602|130,5,FFD600|14,6,FFD300|28,6,FFD300|45,6,FFD300|65,6,FFD300|81,6,FCD100|110,6,FFD300|129,6,FFD300|11,7,F3C501|31,7,FFCF00|62,7,FFCF00|86,7,FFCF00|122,7,FFCF00|13,8,F5C301|41,8,FFCB00|70,8,FFCB00|89,8,E5B602|127,8,FFCB00|14,9,FFC800|42,9,FFC800|71,9,FFC800|99,9,FFC800|127,9,FFC800|16,10,F3BB01|43,10,FFC400|82,10,F4BB01|114,10,FFC400|2,11,FFC000|18,11,FFC000|43,11,FFC000|75,11,FBBD00|88,11,EEB301|108,11,FFC000|128,11,FFC000|6,12,FFBD00|31,12,FFBD00|67,12,FBBA00|85,12,FFBD00|107,12,FFBD00|130,12,FFBD00|25,13,F6B300|117,13,F7B400|2,-4,0E0E0E|11,-4,0E0E0E|20,-4,0E0E0E|29,-4,0E0E0E|38,-4,0E0E0E|47,-4,0E0E0E|56,-4,0E0E0E|65,-4,0E0E0E|74,-4,0E0E0E|83,-4,0E0E0E|92,-4,0E0E0E|101,-4,0E0E0E|110,-4,0E0E0E|119,-4,0E0E0E|128,-4,0E0E0E|2,-3,0E0E0E|11,-3,0E0E0E|20,-3,0E0E0E|29,-3,0E0E0E|38,-3,0E0E0E|47,-3,0E0E0E|56,-3,0E0E0E|65,-3,0E0E0E|74,-3,0E0E0E|83,-3,0E0E0E|92,-3,0E0E0E|101,-3,0E0E0E|110,-3,0E0E0E|119,-3,0E0E0E|128,-3,0E0E0E", "|") {
            f := StrSplit(e, ","), rgb := Integer("0x" f[3])
            pts.Push([Integer(f[1]), Integer(f[2]), (rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF])
        }
    }
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        loop 25 {
            ay := 209 + A_Index
            loop 25 {
                ax := 599 + A_Index, quick := true
                for k in [1, 17, 33, 49] {
                    p := pts[k], col := scr.GetColor(ox + ax + p[1], oy + ay + p[2], 0)
                    if Abs(((col >> 16) & 0xFF) - p[3]) > 25 || Abs(((col >> 8) & 0xFF) - p[4]) > 25 || Abs((col & 0xFF) - p[5]) > 25 {
                        quick := false
                        break
                    }
                }
                if quick && IconScore(scr, ox + ax, oy + ay, pts, 0.8) >= 0.8 {
                    box := [ax - 22 + 3 - 4, ay - 20 + 33 - 4, ax + 164 + 3 + 4, ay + 108 + 33 + 4]
                    return box
                }
            }
        }
    }
    return box
}

OnAd(x, y, &b := 0) {
    if !IsNumber(x) || !IsNumber(y) || x < 580 || y < 220 || y > 380
        return false
    b := AdBox()
    return IsObject(b) && x >= b[1] && x <= b[3] && y >= b[2] && y <= b[4]
}


DetectAll() {
    t0 := A_TickCount
    Snap()
    hits := Map()
    for name in DetOrder()
        hits[name] := Det(name)
    return {hits: hits, ms: A_TickCount - t0}
}

EngineRun() {
    global running, idleSince, slotStops, slotCap, slotOne, slotFull, autoOpenSeen, autoOpenOff, clickOpened, icFloors, icFloor
    errors := 0
    idleSince := 0
    global wdRoundAt := 0, wdFires := 0, wdBusy := false, wdInStage := false
    global goodSpots := Map(), teamLoaded := 0
    slotStops := Map(), slotCap := Map(), slotOne := Map(), slotFull := Map(), autoOpenSeen := false, autoOpenOff := false, clickOpened := 0
    icFloors := 0, icFloor := 0
    InfSessionReset()
    NightmareCharmStop()
    try {
        if cfg["mode"] = "Dungeon" && EnsureRoblox()
            StartPlayerMenuCheck()
    } catch MacroStop {
        ReleaseKeys()
        return
    } catch as err {
        AddLog("Start: the player menu check had a hiccup: " err.Message)
    }
    loop {
        try {
            Chk()
            PictureCheck()
            MultiSolo() ? MultiSoloTick() : Tick()
            errors := 0
        } catch PartyRejoin as err {
            ReleaseKeys()
            if !running
                return
            try PartyRegroup(err.Message)
            catch MacroStop {
                ReleaseKeys()
                return
            } catch as e {
                ReleaseKeys()
                AddLog("Hiccup: " e.Message " (line " e.Line ")")
            }
        } catch MacroRecover as err {
            ReleaseKeys()
            if !running
                return
            try WatchdogRecover(err.Message)
            catch MacroStop {
                ReleaseKeys()
                return
            } catch as e {
                ReleaseKeys()
                AddLog("Hiccup: " e.Message " (line " e.Line ")")
            }
        } catch MacroStop {
            ReleaseKeys()
            return
        } catch as err {
            ReleaseKeys()
            if !running
                return
            errors++
            AddLog("Hiccup: " err.Message " (line " err.Line ")")
            if errors >= 15 {
                AddLog("Too many errors in a row, stopping")
                SendWebhook("Macro stopped", "Too many errors in a row. Last one: " err.Message, 0xDC2626)
                return
            }
            try Wait(2000)
            catch
                return
        }
    }
}

Tick() {
    global idleSince
    if !EnsureRoblox() {
        CheckConnection()
        return
    }
    if CheckConnection()
        return
    MultiLeechTick()
    Snap()
    if NewDungeonsMode() {
        NdTick()
        return
    }
    static cardAt := 0
    if PlayerCardUp() || A_TickCount - cardAt > 1500 && (cardAt := A_TickCount) && PlayerCardFind(&cx, &cy) {
        ClosePlayerCard()
        return
    }
    if ClosePlayerMenu() {
        idleSince := 0
        return
    }
    if NightmareMode() && NightmareCloseInventory() {
        idleSince := 0
        return
    }

    if LeavePopupUp() && HandleDungeonPopups() {
        idleSince := 0
        return
    }
    if ChestUp() {
        idleSince := 0
        HandleChests()
        return
    }
    if PortalTick()
        return
    if NightmareMode() && NightmareExtraUp() {
        idleSince := 0
        ReadResult()
        NightmareExtra()
        return
    }
    if stageActive
        NightmareCharmTick()
    if Det("EndScreen") || NightmareMode() && NightmareEndPic() {
        idleSince := 0
        HandleEnd()
        return
    }
    if EndButtonsSeen(true) {
        EndByColourLog()
        idleSince := 0
        if NextByColour(&nx, &ny) {
            ReadResult()
            FinishStage()
            Step("results: pressing Next")
            Clk(nx, ny)
            Wait(600)
        } else
            HandleEnd()
        return
    }
    if Det("Next") {
        idleSince := 0
        ReadResult()
        FinishStage()
        Step("results: pressing Next")
        ClickDet("Next", 0, -40, 8000)
        Wait(400)
        return
    }
    if challengeOn && postStage && !stageActive {
        idleSince := 0
        ChallengeEnded()
        return
    }
    if Det("Xp") {
        idleSince := 0
        ReadResult()
        CloseMenuClick(), ClickAway()
        Wait(400)
        return
    }
    if NewMenu() {
        Clk(277, 226)
        Wait(300)
        return
    }
    if Det("UnitExit", &fx, &fy) {
        Clk(fx - 4, fy - 35)
        Wait(300)
        return
    }
    if HandleDungeonPopups() {
        idleSince := 0
        return
    }
    if Det("Shop") {
        idleSince := 0
        HandleShop()
        return
    }
    if Det("Shrine") || ShrineButtons() {
        idleSince := 0
        HandleShrine()
        return
    }
    if ChestUp() {
        idleSince := 0
        HandleChests()
        return
    }
    rooms := ScanRooms()
    if rooms.Length {
        idleSince := 0
        if TextScreen() = "Shrine" {
            HandleShrine()
            return
        }
        ChooseRoom(rooms)
        return
    }
    if Det("Enter") {
        idleSince := 0
        EnterRoom()
        return
    }
    if NightmareMode() && NightmareWayUp() {
        idleSince := 0
        StartNightmare()
        return
    }
    if (Det("EnterDungeon") || EnterDungeonByColour(&bx, &by)) && InStageWorld() {
        idleSince := 0
        Clk(666, 145)
        Wait(800)
        BackToLobby()
        return
    }
    if Det("EnterDungeon") {
        idleSince := 0
        Step("opening the dungeon")
        Clk(395, 380)
        WaitFor(() => ScanRooms().Length || SpecialScreen(), 3000)
        return
    }
    if EnterDungeonByColour(&bx, &by) {
        idleSince := 0
        Step("opening the dungeon")
        Clk(bx, by)
        WaitFor(() => ScanRooms().Length || SpecialScreen(), 3000)
        return
    }
    if (ICMode() || LegendMode() || InfMode() || RaidMode() || PortalMode() || MistyTowerMode() || NightmareMode()) && OpenPortalRow() {
        idleSince := 0
        OpenPortalFriends()
        return
    }
    if NightmareMode() && NightmarePickerColours() {
        idleSince := 0
        StartNightmare()
        return
    }
    if (ICMode() || LegendMode() || InfMode() || RaidMode() || PortalMode() || MistyTowerMode() || NightmareMode()) && FoolJoinUp() {
        idleSince := 0
        PlayHere()
        Wait(800)
        return
    }
    if Det("Lobby") {
        idleSince := 0
        if PartyMember() {
            PartyMemberLobby()
            return
        }
        OrderNext()
        if ChallengeLobby()
            StartChallenge()
        else if ICMode()
            StartInfinityCastle()
        else if LegendMode()
            StartLegend()
        else if InfMode()
            StartInfinite()
        else if RaidMode()
            StartRaid()
        else if FoolMode()
            StartSummerHunt()
        else if PortalMode()
            StartPortal()
        else if MistyTowerMode()
            StartMistyTower()
        else if NightmareMode()
            StartNightmare()
        else
            OpenDungeonFromLobby()
        return
    }
    if IsLoaded() {
        if OldRoundScreen() {
            IdleTick()
            return
        }
        idleSince := 0
        PlayStage()
        return
    }
    IdleTick()
}

ICMode() => cfg.Has("mode") && cfg["mode"] = "Infinity Castle"

StartInfinityCastle() {
    Step("lobby: going to Infinity Castle")
    AddLog("In the lobby, going to Infinity Castle (" (cfg["icHard"] ? "Hard" : "Normal") ")")
    Clk(400, 340), Clk(400, 390)
    CloseChat()
    loop 3 {
        if ICWindowUp(&fx, &fy)
            break
        before := SceneSig()
        Clk(765, 475)
        Wait(300)
        Clk(370, 330)
        Step("lobby: waiting for the teleport to Infinity Castle")
        WaitAreaTeleport(before)
        FocusRoblox()
        SendKeys("{w down}")
        Wait(500)
        SendKeys("{w up}")
        Wait(500)
        SendKeys("{a down}")
        Wait(4000)
        SendKeys("{a up}")
        Wait(500)
        Stale()
    }
    if !ICWindowUp(&fx, &fy) {
        AddLog("Couldn't reach the Infinity Castle entrance. Send Logs\inf_castle_....bmp in Discord so it can be fixed")
        SaveDebugShot("inf_castle")
        Wait(3000)
        return
    }
    Clk(cfg["icHard"] ? 485 : 418, 375)
    Wait(400)
    Stale()
    t0 := A_TickCount
    while A_TickCount - t0 < 8000 {
        if OpenPortalFriends()
            continue
        if FoolJoinUp() {
            PlayHere()
            Wait(800)
            Stale()
            continue
        }
        if !ICWindowUp(&fx, &fy)
            break
        StartClick(fx - 10, fy - 120)
        Wait(800)
        Stale()
    }
    AddLog("Infinity Castle started")
    Step("waiting for Infinity Castle to load")
    t0 := A_TickCount
    while A_TickCount - t0 < 30000 {
        Stale()
        if !Det("Lobby")
            break
        Wait(500)
    }
    if !Det("Lobby")
        LoadStage()
}

ServerChoice() {
    static told := false
    try {
        WinGetClientPos &ox, &oy, , , RBX
        res := OCR.FromRect(ox + 80, oy + 100, 640, 420, OcrLang(), {scale: 2, grayscale: true})
        pub := 0, priv := 0
        for wd in res.Words {
            if !pub && RegExMatch(wd.Text, "i)^pub[l1I]ic")
                pub := wd
            else if !priv && RegExMatch(wd.Text, "i)^pr[il1]vate")
                priv := wd
        }
        if !pub || !priv
            return false
        w := PartyLink() != "" ? priv : pub
        Clk(Round(80 + w.x + w.w / 2), Round(100 + w.y + w.h / 2))
        if !told
            told := true, AddLog("The game asked public or private server: picked " (w = priv ? "Private (your private server link is set)" : "Public"))
        Wait(1500)
        return true
    }
    return false
}

IdleTick() {
    global idleSince
    static lastNudge := 0, lastPoke := 0, hinted := false
    if !idleSince
        idleSince := A_TickCount, lastNudge := A_TickCount, hinted := false
    secs := (A_TickCount - idleSince) // 1000
    if postStage && A_TickCount - postStage < 90000 {
        Step("closing reward popups")
        if A_TickCount - lastPoke > 700 {
            lastPoke := A_TickCount
            ClickAway()
        }
        Wait(150)
        return
    }
    Step("looking for something to do  (" secs "s)")
    static toldIdle := 0
    if secs >= 20 && toldIdle != idleSince {
        toldIdle := idleSince
        areas := "", bright := -1
        try {
            WinGetClientPos &ox, &oy, &cw, &ch, RBX
            areas := Trim(RegExReplace(OCR.FromRect(ox + 735, oy + 472, 65, 32, OcrLang(), {scale: 3, grayscale: true}).Text, "\s+", " "))
            bright := Round(ColorShare(0, 0, 800, 600, (r, g, b) => r + g + b > 90) * 100)
            AddLog("Looking for something to do for 20 s: the screen isn't recognised (Roblox " cw "x" ch
                . ", " bright "% not dark, bottom right reads '" SubStr(areas, 1, 30) "'). Send Logs\idle_....bmp in Discord")
        }
        SaveDebugShot("idle")
    }
    static lastServer := 0
    if secs >= 3 && A_TickCount - lastServer > 5000 {
        lastServer := A_TickCount
        if ServerChoice()
            return
    }
    if stageActive && A_TickCount - lastPoke > 3000 {
        lastPoke := A_TickCount
        ClickAway()
        if secs >= 10 && !hinted {
            hinted := true
            AddLog("Stuck after a stage? Turn on Debug recording (Settings), press F4 when it's stuck and send Logs\debug_....zip in Discord")
        }
    }
    if A_TickCount - lastNudge > 30000 {
        lastNudge := A_TickCount
        Clk(400, 340), Clk(400, 390)
        CloseChat()
    }
    Wait(250)
}

OpenDungeonFromLobby() {
    global bossDone := false, chestsDone := false
    Step("lobby: opening dungeons")
    AddLog("In the lobby, opening dungeons")
    Clk(400, 340), Clk(400, 390)
    CloseChat()
    Clk(34, 401)
    WaitFor(() => Det("DungeonDeath") || Det("EnterDungeon") || ScanRooms().Length, 3000)
    if Det("DungeonDeath")
        ClickDet("DeathContinue", 0, -30)
    if WaitDet("EnterDungeon", 1500) {
        Clk(395, 380)
        WaitFor(() => ScanRooms().Length || SpecialScreen(), 3000)
    } else if EnterDungeonByColour(&bx, &by) {
        Clk(bx, by)
        WaitFor(() => ScanRooms().Length || SpecialScreen(), 3000)
    }
}

InStageWorld() {
    n := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        py := 58
        while py <= 78 {
            px := 170
            while px <= 640 {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if g > 190 && r < 90 && b < 90
                    n++
                px += 4
            }
            py += 2
        }
    }
    return n >= 60
}

BackToLobby() {
    static told := false
    Step("back to the lobby for the next dungeon")
    loop 3 {
        Stale()
        if Det("Lobby")
            return true
        if !BackLobbyPick() {
            if Det("EndScreen")
                ClickDet("EndScreen", 0, -35)
            else if FindOpenDungeon(&bx, &by)
                Clk(bx - 210, by)
            else
                break
        }
        if WaitFor(() => (Stale(), BackLobbyPick(), Det("Lobby")), 15000, 500)
            return true
    }
    Stale()
    if Det("Lobby")
        return true
    if !told {
        told := true
        AddLog("Couldn't get back to the lobby after the dungeon. Send Logs\to_lobby_....bmp in Discord so it can be fixed")
        SaveDebugShot("to_lobby")
    }
    return false
}

BackLobbyUp() => ColorShare(282, 268, 390, 378, (r, g, b) => g >= 200 && r <= 140 && b <= 120) >= 0.12
    && ColorShare(411, 268, 520, 378, (r, g, b) => b >= 200 && r <= 150) >= 0.06

BackLobbyPick() {
    static told := false
    if !BackLobbyUp() || SelectModeUp()
        return false
    if !told {
        told := true
        AddLog("Back to Lobby?: picked your private server (not the public one)")
    }
    Clk(465, 323)
    Wait(800)
    return true
}

EnterDungeonByColour(&bx, &by) {
    static told := false
    if Det("Shop")
        return false
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        purple := 0, py := 110
        while py <= 210 {
            px := 60
            while px <= 420 {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if r > 140 && g < 110 && b > 140 && b > g + 60
                    purple++
                px += 3
            }
            py += 3
        }
        if purple < 60
            return false
        xs := [], ys := [], py := 355
        while py <= 430 {
            from := 0, last := -99, bestW := 0, bestX := 0
            px := 240
            while px <= 572 {
                isG := false
                if px <= 570 {
                    col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    isG := g > 170 && r < 150 && b < 120
                }
                if isG {
                    if px - last > 14
                        from := px
                    last := px
                } else if last > 0 && px - last > 14 && from {
                    if last - from > bestW
                        bestW := last - from, bestX := (from + last) // 2
                    from := 0
                }
                px += 2
            }
            if bestW >= 140 && bestW <= 290
                xs.Push(bestX), ys.Push(py)
            py += 3
        }
        if xs.Length < 3
            return false
        bx := MiddleOf(xs), by := MiddleOf(ys)
        if bx < 330 || bx > 480
            return false
        if !told
            told := true, AddLog("Enter Dungeon found by its colours (its picture didn't match)")
        return true
    }
    return false
}

RoomAreas() {
    static areas := [
        {x1: 200, y1: 340, x2: 222, y2: 437, sx1: 204, sy1: 343, sx2: 290, sy2: 435, cx: 250, cy: 360},
        {x1: 507, y1: 340, x2: 530, y2: 437, sx1: 514, sy1: 343, sx2: 600, sy2: 435, cx: 555, cy: 360},
        {x1: 352, y1: 343, x2: 379, y2: 437, sx1: 358, sy1: 343, sx2: 447, sy2: 435, cx: 400, cy: 360},
        {x1: 275, y1: 340, x2: 300, y2: 437, sx1: 280, sy1: 343, sx2: 370, sy2: 435, cx: 322, cy: 360},
        {x1: 430, y1: 340, x2: 450, y2: 437, sx1: 438, sy1: 343, sx2: 525, sy2: 435, cx: 477, cy: 360}
    ]
    return areas
}

ScanRooms() {
    found := []
    border := DetDefs()["RoomBorder"].pats
    for i, ar in RoomAreas() {
        kind := ""
        if Seen(ar.x1, ar.y1, ar.x2, ar.y2, border, 0.2)
            kind := "Available"
        else if Seen(ar.x1, ar.y1, ar.x2, ar.y2, DungeonRoomBorderDark, 0.1)
            kind := "Unavailable"
        else if Seen(ar.x1, ar.y1, ar.x2, ar.y2, DungeonRoomBorderCursed, 0.1)
            kind := "Cursed"
        else if Seen(ar.x1, ar.y1, ar.x2, ar.y2, DungeonRoomBorderChestOpen, 0.1)
            kind := "Opening"
        else if Seen(ar.x1, ar.y1, ar.x2, ar.y2, DungeonRoomBorderBoss, 0.1)
            kind := "Boss"
        if (kind = "Available" || kind = "Boss") && ColorShare(ar.cx - 35, 328, ar.cx + 35, 393, IsCurseRoom) >= 0.4
            kind := "Cursed"
        if kind != ""
            found.Push({i: i, kind: kind, a: ar})
    }
    return found
}

CloseUnitPanel() {
    loop 3 {
        Stale()
        nm := NewMenu()
        if !nm && (!Det("UnitExit", &fx, &fy) || !(MaxShown() || ReadLevel() >= 0 || MenuButtons()))
            return
        if A_Index = 1
            AddLog("A unit's menu is open over the room picker, closing it")
        if nm
            Clk(277, 226)
        else
            Clk(fx - 4, fy - 35)
        Wait(400)
    }
}

ChooseRoom(rooms) {
    global roomBoosts := []
    Step("choosing a room")
    CloseUnitPanel()
    if WaitFor(() => SpecialScreen(), 1200)
        return
    ClosePickerCard()
    Stale()
    again := ScanRooms()
    if !again.Length {
        AddLog("The room picker was only there for a moment, not picking")
        return
    }
    for nr in again
        for r in rooms
            if r.i = nr.i && nr.kind = "Cursed" && r.kind = "Available" {
                r.kind := "Cursed"
                AddLog("Room " r.i ": shows as cursed now the room picker has settled")
            }
    RoomPickShot()
    unsafe := Map(), curseOf := Map()
    for pick in RoomOrder(rooms)
        if TryRoom(pick.r, pick.prio, unsafe, curseOf, pick.next)
            return
    best := 0, bestBad := 99
    for r in rooms {
        if r.kind = "Unavailable"
            continue
        bad := 0
        if r.kind = "Cursed" {
            if !curseOf.Has(r.i) && r.HasOwnProp("curseIcon") && r.curseIcon != ""
                curseOf[r.i] := r.curseIcon
            if !curseOf.Has(r.i) {
                Clk(r.a.cx, r.a.cy)
                Wait(400)
                curseOf[r.i] := DetectCurse()
                Clk(r.a.cx, r.a.cy)
                Wait(500)
            }
            bad := CurseBadness(curseOf[r.i])
        }
        if bad < bestBad
            best := r, bestBad := bad
    }
    if best {
        c := curseOf.Has(best.i) ? curseOf[best.i] : ""
        global lastRoomI := best.i
        AddLog("No preferred room left, taking the least bad one" (c != "" ? " (curse of " c ")" : ""))
        OpenRoom(best)
        if ElemTeamsOn()
            ReadRoomBoosts()
        EnterRoom()
        return
    }
    AddLog("No rooms to pick from, trying the middle one")
    Clk(400, 355)
    Wait(400)
    EnterRoom()
}

OpenRoom(r) {
    Clk(r.a.cx, r.a.cy)
    Wait(400)
    if WaitDet("Enter", 1500)
        return true
    ClosePickerCard()
    AddLog("Room " r.i ": its panel didn't open, clicking it again")
    Clk(r.a.cx, r.a.cy)
    Wait(400)
    return WaitDet("Enter", 1500)
}

TryRoom(r, prio, unsafe, curseOf, nextKind := "") {
    global bossDone
    static shots := 0
    iconCurse := r.HasOwnProp("curseIcon") && r.curseIcon != "" ? r.curseIcon : r.kind != "Boss" ? CurseIcon(r) : ""
    if iconCurse != "" && r.kind != "Cursed" {
        r.kind := "Cursed"
        AddLog("Room " r.i ": its box shows the curse of " iconCurse " (the border didn't)")
    }
    OpenRoom(r)
    if ElemTeamsOn()
        ReadRoomBoosts()
    if shots < 8 {
        shots++
        Wait(300)
        SaveDebugShot("room_panel_" shots)
    }
    curseName := ""
    if r.kind != "Cursed" && cfg["skipWorst"] > 0 && r.kind != "Boss" && iconCurse = "" {
        Wait(200)
        if (c := CurseFromText()) != "" {
            r.kind := "Cursed"
            AddLog("Room " r.i ": the panel shows a curse (" c ") its border didn't")
        } else {
            static told := false
            if !told {
                told := true
                AddLog("Room panel checked for a curse, none found (read: " SubStr(lastCurseRaw, 1, 80) ")")
            }
        }
    }
    if r.kind = "Cursed" {
        curseName := iconCurse != "" ? iconCurse : DetectCurse()
        curseOf[r.i] := curseName
        if (curseName != "" && AvoidCurse(curseName)) || (curseName = "" && cfg["skipWorst"] > 0) {
            AddLog("Skipping " RoomLabel(prio) " room (" (curseName != "" ? "curse of " curseName : "a curse it couldn't read: " SubStr(lastCurseRaw, 1, 70)) ")")
            unsafe[r.i] := true
            Clk(r.a.cx, r.a.cy)
            Wait(600)
            return false
        }
    }
    if prio = "Boss"
        bossDone := true
    global lastRoomI := r.i
    AddLog("Going for " RoomLabel(prio) (nextKind != "" ? ", then " RoomLabel(nextKind) : "") (curseName != "" ? "  (curse of " curseName ")" : ""))
    EnterRoom()
    return true
}

RoomPattern(name) {
    static m := 0
    if !IsObject(m)
        m := Map("Chest", Chest, "Hoard", Hoard, "Shop", DungeonShop, "Shrine", ShrineRoom . ShrineLabel(), "Boss", BossRoom2)
    return m.Has(name) ? m[name] : ""
}

RoomLabel(name) => name = "" ? "a plain room" : StrReplace(name, "_", " ")

RoomOrder(rooms) {
    expMode := LookAheadExpOn()
    route := cfg["route"]
    if expMode {
        route := route.Clone()
        for k in ExpKinds()
            if !IndexOf(route, k)
                route.Push(k)
    }
    n := route.Length
    picks := []
    RoomCoinsOk(&shopOk, &hoardOk)
    for r in rooms {
        if r.kind = "Unavailable"
            continue
        own := "", rank := 0, rare := RareChestAt(r), has := [], all := []
        chests := ChestLabels(r), kinds := RoomChests(rare, chests)
        for i, prio in route {
            if prio = "None"
                continue
            if prio = "Rare_Chest" || prio = "Chest"
                hit := IndexOf(kinds, prio)
            else
                hit := Seen(r.a.sx1, r.a.sy1, r.a.sx2, r.a.sy2, RoomPattern(prio), 0.2)
            if hit {
                all.Push(prio)
                if expMode && !IndexOf(ExpKinds(), prio)
                    continue
                has.Push(prio)
                if own = ""
                    own := prio, rank := expMode ? IndexOf(ExpKinds(), prio) : i
            }
        }
        if expMode && own = "" && r.kind = "Boss"
            own := "Boss"
        picks.Push({r: r, prio: own, has: has, all: all, rank: rank ? rank : 99, score: 0, next: "", cursed: r.kind = "Cursed", chests: chests})
    }
    for pk in picks
        for thing in pk.has
            pk.score += ThingValue(thing, shopOk, hoardOk)
    others := 0
    for pk in picks
        others += !(lostRooms.Has(pk.r.i) && lostRooms[pk.r.i] >= 2)
    if others
        for pk in picks
            if lostRooms.Has(pk.r.i) && lostRooms[pk.r.i] >= 2 {
                pk.score -= 100
                AddLog("Room " pk.r.i " beat you " lostRooms[pk.r.i] " times here, trying another room")
            }
    for pk in picks {
        pk.curse := "", pk.bad := 0
        if pk.r.kind = "Boss"
            continue
        curseSeen := false, tries := 0
        c := ReadRoomCurse(pk.r, &curseSeen, &tries)
        pk.r.curseIcon := c
        if c = "" && !pk.cursed && !curseSeen
            continue
        if !pk.cursed
            AddLog("Room " pk.r.i ": cursed (" (c != "" ? "curse of " c : "its CURSE label or purple inside, which curse isn't known yet")
                . "), the first look at the rooms missed it")
        else if c != "" && tries > 1
            AddLog("Room " pk.r.i ": curse of " c " read on try " tries)
        pk.cursed := true, pk.curse := c, pk.bad := CurseBadness(c), pk.r.kind := "Cursed"
        CursedRare(pk)
        if c != "" && AvoidCurse(c)
            pk.score := -99, pk.skip := true
    }
    if LookAheadOn()
        LookAhead(picks, rooms, shopOk, hoardOk)
    if expMode {
        found := false
        for pk in picks
            found := found || (pk.score > 0 && !pk.HasOwnProp("skip"))
        if !found && picks.Length {
            AddLog("Experimental look-ahead: no " ExpKindsLabel() " seen, taking the room that leads to the most rooms")
            for pk in picks
                if !pk.HasOwnProp("skip")
                    pk.score += 1 + RoomAhead(pk), pk.tie := RoomWorth(pk, shopOk, hoardOk)
        }
    }
    sum := ""
    for pk in picks {
        what := !pk.cursed ? "" : pk.HasOwnProp("curse") && pk.curse != "" ? "Curse of " pk.curse : "Curse (which one isn't known yet)"
        shown := pk.has
        if expMode {
            shown := pk.all.Clone()
            for t in pk.has
                if !IndexOf(shown, t)
                    shown.Push(t)
        }
        for t in shown
            what .= (what = "" ? "" : "+") RoomLabel(t)
        sum .= (sum = "" ? "" : "  |  ") "[" (what = "" ? "nothing on your list" : what) "]" (pk.next != "" ? " then [" pk.next "]" : "")
            . (expMode && pk.HasOwnProp("ahead") ? " (leads to " pk.ahead " room" (pk.ahead = 1 ? "" : "s") (pk.HasOwnProp("tie") ? ", worth " pk.tie : "") ")" : "")
            . " = " (pk.HasOwnProp("skip") ? "skipped, you avoid " pk.curse : pk.score)
    }
    if sum != ""
        AddLog("Rooms: " sum)
    order := []
    for pk in picks
        if pk.score > 0 {
            j := order.Length + 1
            while j > 1 && RoomBefore(pk, order[j - 1])
                j--
            order.InsertAt(j, pk)
        }
    return order
}

LookAheadOn() => cfg.Has("lookAhead") && cfg["lookAhead"]

LookAheadExpOn() => LookAheadOn() && cfg.Has("lookAheadExp") && cfg["lookAheadExp"]

EXP_ROOMS() => ["Rare_Chest", "Chest", "Shrine", "Hoard", "Shop", "Boss"]

IgnoreList(v) {
    out := ""
    for k in StrSplit(String(v), ",", " `t")
        if IndexOf(EXP_ROOMS(), k) && !InStr("," out ",", "," k ",")
            out .= (out = "" ? "" : ",") k
    return out
}

ExpIgnored(kind) => InStr("," (cfg.Has("lookAheadIgnore") ? cfg["lookAheadIgnore"] : "Hoard,Shop,Boss") ",", "," kind ",")

ExpKinds() {
    out := []
    for k in cfg["route"]
        if IndexOf(EXP_ROOMS(), k) && !ExpIgnored(k) && !IndexOf(out, k)
            out.Push(k)
    for k in EXP_ROOMS()
        if !ExpIgnored(k) && !IndexOf(out, k)
            out.Push(k)
    return out
}

ExpKindsLabel() {
    list := ExpKinds(), s := ""
    if !list.Length
        return "room it goes for (every room is ignored)"
    for i, k in list
        s .= (i = 1 ? "" : i = list.Length ? " or " : ", ") StrLower(RoomLabel(k))
    return s
}

RoomAhead(p) => p.HasOwnProp("ahead") ? p.ahead : 0

RoomWorth(p, shopOk := true, hoardOk := true) {
    v := 0
    for t in p.all
        v += BaseValue(t, shopOk, hoardOk)
    return v + (p.HasOwnProp("nextWorth") ? Max(p.nextWorth, 0) : 0)
}

LookAhead(picks, rooms, shopOk := true, hoardOk := true) {
    boxes := NextBoxes()
    if !boxes.Length
        return
    for bx in boxes {
        bx.room := 0, near := 91
        for r in rooms
            if Abs(r.a.cx - bx.cx) < near
                near := Abs(r.a.cx - bx.cx), bx.room := r.i
        bx.value := NextValue(bx, false, shopOk, hoardOk), bx.worth := NextValue(bx, true, shopOk, hoardOk)
    }
    for pk in picks {
        best := 0, label := "", spare := 0, ahead := 0, worth := 0, labelWorth := 0
        for bx in boxes {
            if bx.room != pk.r.i
                continue
            spare += bx.value > 0
            ahead += !(bx.bg = "purple" && cfg["skipWorst"] > 0)
            worth := Max(worth, bx.worth)
            if label = "" || bx.value > best || (bx.value = best && bx.worth > labelWorth)
                best := bx.value, label := NextLabel(bx), labelWorth := bx.worth
        }
        pk.next := label, pk.spare := spare, pk.ahead := ahead, pk.nextWorth := worth
        if !pk.HasOwnProp("skip")
            pk.score += Max(best, 0)
    }
}

NextValue(bx, base := false, shopOk := true, hoardOk := true) {
    if bx.bg = "red"
        return base ? BaseValue("Boss") : ThingValue("Boss")
    if bx.bg = "purple" && cfg["skipWorst"] > 0
        return 0
    v := 0
    for t in bx.has
        v += base ? BaseValue(t, shopOk, hoardOk) : ThingValue(t, shopOk, hoardOk)
    return v
}

NextLabel(bx) {
    if bx.bg = "red"
        return "Boss"
    s := bx.bg = "purple" ? "Curse" : ""
    for t in bx.has
        s .= (s = "" ? "" : "+") RoomLabel(t)
    return s = "" ? "nothing" : s
}

NextBoxes() {
    out := []
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        for y in [258, 265, 241, 250] {
            edges := [], x := 150
            while x < 660 {
                if NbDark(scr, ox + x, oy + y) && NbDark(scr, ox + x + 3, oy + y) && NbSum(scr, ox + x + 1, oy + y) > 60 && NbSum(scr, ox + x + 2, oy + y) > 60
                    edges.Push(x)
                x++
            }
            i := 1
            while i < edges.Length {
                gap := edges[i + 1] - edges[i]
                if gap >= 38 && gap <= 44 {
                    a := edges[i], dup := false
                    for bx in out
                        if Abs(bx.a - a) <= 4
                            dup := true
                    if !dup
                        out.Push({a: a, b: edges[i + 1] + 3, cx: (a + edges[i + 1] + 3) // 2})
                    i += 2
                } else
                    i++
            }
        }
        for bx in out
            bx.bg := NextBoxColour(scr, ox, oy, bx.a), bx.has := NextBoxItems(scr, ox, oy, bx)
    }
    return out
}
NbSum(scr, x, y) {
    c := scr.GetColor(x, y, 0) & 0xFFFFFF
    return ((c >> 16) & 0xFF) + ((c >> 8) & 0xFF) + (c & 0xFF)
}
NbDark(scr, x, y) => NbSum(scr, x, y) <= 6

NextBoxColour(scr, ox, oy, a) {
    c := scr.GetColor(ox + a + 1, oy + 258, 0) & 0xFFFFFF
    r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
    if b > 130 && r < 120 && g > 90
        return "normal"
    if b > 120 && g < 40
        return "purple"
    if g > 100 && r < 60
        return "green"
    if r > 90 && g < 40 && b < 40
        return "red"
    return "normal"
}

NextBoxItems(scr, ox, oy, bx) {
    static near := [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
    x0 := bx.a + 9, x1 := bx.b - 9, y0 := 243, y1 := 274
    w := x1 - x0 + 1, h := y1 - y0 + 1
    cnt := Map(), most := 0, fill := 0, y := 244
    while y <= 271 {
        x := x0
        while x <= x1 {
            c := scr.GetColor(ox + x, oy + y, 0) & 0xFFFFFF
            n := cnt.Has(c) ? cnt[c] + 1 : 1
            cnt[c] := n
            if n > most
                most := n, fill := c
            x++
        }
        y++
    }
    fr := (fill >> 16) & 0xFF, fg := (fill >> 8) & 0xFF, fb := fill & 0xFF
    px := [], on := [], seen := []
    loop h {
        yy := A_Index - 1
        loop w {
            c := scr.GetColor(ox + x0 + A_Index - 1, oy + y0 + yy, 0) & 0xFFFFFF
            px.Push(c), seen.Push(0)
            on.Push(Abs(((c >> 16) & 0xFF) - fr) + Abs(((c >> 8) & 0xFF) - fg) + Abs((c & 0xFF) - fb) > 45)
        }
    }
    found := []
    loop w * h {
        k0 := A_Index
        if !on[k0] || seen[k0]
            continue
        seen[k0] := 1, stack := [k0]
        f := {n: 0, Y: 0, Rd: 0, G: 0, W: 0, P: 0, Br: 0, GB: 0, Dk: 0, Gy: 0, xa: 999, xb: -1, ya: 999, yb: -1}
        while stack.Length {
            k := stack.Pop()
            yy := (k - 1) // w, xx := Mod(k - 1, w)
            NextIconCount(f, px[k], xx, yy)
            for d in near {
                nx := xx + d[1], ny := yy + d[2]
                if nx < 0 || ny < 0 || nx >= w || ny >= h
                    continue
                nk := ny * w + nx + 1
                if on[nk] && !seen[nk]
                    seen[nk] := 1, stack.Push(nk)
            }
        }
        if f.n < 6
            continue
        for t in NextIconKinds(f, bx.bg)
            if !IndexOf(found, t)
                found.Push(t)
    }
    has := []
    for t in found
        if t != "Curse" && t != "Open"
            has.Push(t)
    return has
}

NextIconCount(f, c, xx, yy) {
    r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
    f.n++
    f.Y += r > 180 && g > 130 && b < 100
    f.Rd += r > 140 && g < 70 && b < 70
    f.G += g > 120 && r < 100 && b < 90
    f.W += r > 190 && g > 190 && b > 190
    f.P += b > 110 && r > 60 && g < 100 && b > g + 40
    f.Br += r > 70 && r < 170 && g > 25 && g < 100 && b < 90 && r > g + 25 && r > b + 30
    f.GB += b > 130 && g > 110 && r > 80 && b > r + 10
    f.Dk += r + g + b < 75
    f.Gy += Max(r, g, b) - Min(r, g, b) <= 14 && r + g + b < 200
    f.xa := Min(f.xa, xx), f.xb := Max(f.xb, xx), f.ya := Min(f.ya, yy), f.yb := Max(f.yb, yy)
}

NextIconKinds(f, bg) {
    out := [], w := f.xb - f.xa + 1, h := f.yb - f.ya + 1
    if w <= 2 || h <= 2
        return out
    if f.W >= 5
        out.Push("Boss")
    if f.G >= 6
        out.Push("Open")
    if f.Rd >= 6 && f.Br >= 15
        out.Push("Rare_Chest")
    if f.Y >= 12 && f.Rd < 4 || f.Y >= 3 && f.n <= 50 && h >= 12 && f.Rd < 4 && !f.P && !f.GB && !f.G && !f.W
        out.Push("Hoard")
    if (f.GB >= 4 || f.GB >= 2 && f.Br >= 16 && f.Rd < 4 && f.Dk < 5) && f.Br >= 12 && f.G < 6 && f.P < 10
        out.Push("Chest")
    if f.P >= 5 && f.Br <= 5 && f.G < 6 && f.Y < 4 && (f.Dk >= 5 || h <= 5) && !(bg = "purple" && f.Dk < 10)
        out.Push("Shrine")
    else if f.Dk >= 5 && f.Gy * 10 >= f.n * 3 && f.Y < 4 && f.Rd < 4 && f.G < 6 && f.W < 5 && f.P < 5 && f.Br <= 2 && f.GB < 4
        out.Push("Shrine")
    else if bg = "green" && f.Gy >= 13 && f.Gy * 10 >= f.n * 7 && f.n <= 40 && w <= 9 && h >= 5 && !f.Y && !f.Rd && !f.G && !f.W && !f.P && !f.Br && !f.GB
        out.Push("Shrine")
    if bg = "purple" && (f.P >= 15 || f.P >= 12 && f.n >= 90) && f.Y < 4 && f.Dk < 10
        out.Push("Curse")
    if !out.Length && f.Br >= 5 && f.G < 6 && f.GB < 4 && f.Y < 4 && f.Rd < 6 && f.P < 15 && f.W < 5
        out.Push("Shop")
    return out
}

RoomBefore(x, y) => x.score != y.score ? x.score > y.score : RoomTie(x) != RoomTie(y) ? RoomTie(x) > RoomTie(y) : RoomAhead(x) != RoomAhead(y) ? RoomAhead(x) > RoomAhead(y) : x.rank != y.rank ? x.rank < y.rank : RoomSpare(x) != RoomSpare(y) ? RoomSpare(x) > RoomSpare(y) : x.cursed != y.cursed ? !x.cursed : RoomBad(x) < RoomBad(y)
RoomBad(p) => p.HasOwnProp("bad") ? p.bad : 0
RoomTie(p) => p.HasOwnProp("tie") ? p.tie : 0
RoomSpare(p) => p.HasOwnProp("spare") ? p.spare : 0

CursedRare(pk) {
    if IndexOf(pk.has, "Rare_Chest")
        return
    if !IndexOf(pk.has, "Chest") && !(pk.HasOwnProp("chests") && pk.chests)
        return
    if (pk.HasOwnProp("chests") ? pk.chests : 1) < 2 && (i := IndexOf(pk.has, "Chest")) {
        pk.has.RemoveAt(i), pk.score -= ThingValue("Chest")
        if pk.HasOwnProp("all") && (j := IndexOf(pk.all, "Chest"))
            pk.all.RemoveAt(j)
    }
    pk.has.Push("Rare_Chest"), pk.score += ThingValue("Rare_Chest")
}

ThingValue(kind, shopOk := true, hoardOk := true) {
    if LookAheadExpOn() {
        if kind = "Shop" && !shopOk || kind = "Hoard" && !hoardOk
            return 0
        list := ExpKinds(), i := IndexOf(list, kind)
        v := i ? list.Length + 1 - i : 0
        return kind = "Rare_Chest" ? v * 2 : v
    }
    return BaseValue(kind, shopOk, hoardOk)
}

RoomCoinsOk(&shopOk, &hoardOk) {
    shopOk := true, hoardOk := true
    need := cfg.Has("shopMinCoins") ? cfg["shopMinCoins"] : 0
    most := cfg.Has("hoardMaxCoins") ? cfg["hoardMaxCoins"] : 0
    if need <= 0 && most <= 0
        return
    have := ReadDungeonCoins(&how)
    if have < 0 {
        AddLog("Coins: couldn't read them, " (need <= 0 ? "a hoard counts" : most <= 0 ? "a shop counts" : "shops and hoards count") " as usual")
        SaveDebugShot("coins_unread")
        return
    }
    said := ""
    if need > 0 {
        shopOk := have >= need
        said := shopOk ? "a shop counts, you need " need : "a shop waits until you have " need
    }
    if most > 0 {
        hoardOk := have < most
        said .= (said = "" ? "" : "; ") (hoardOk ? "a hoard counts, you have less than " most : "a hoard is ignored, you don't have less than " most)
    }
    AddLog("Coins: " have " (" how ", " said ")")
}

ReadDungeonCoins(&how := "") {
    how := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        c1 := 0, c2 := 0, gap := 0, x := 174
        while x <= 300 {
            hit := false, y := 416
            while y <= 432 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if r >= 135 && g >= 75 && b <= 110 && r - b >= 75 {
                    hit := true
                    break
                }
                y++
            }
            if hit {
                if !c1
                    c1 := x
                c2 := x, gap := 0
            } else if c1 && ++gap >= 5
                break
            x++
        }
        if !c1 || c2 - c1 < 3 || c2 - c1 > 60
            return -1
        digs := ""
        v := CoinDigitsRead(scr, ox, oy, c1, c2, &digs, &unknown)
        if v >= 0 {
            how := "digits"
            return v
        }
        votes := Map(), first := -1, got := -1
        for tf in [{scale: 4, grayscale: true}, {scale: 4, grayscale: true, invertcolors: true}, {scale: 3, grayscale: true}] {
            v := -1
            try v := CoinNumber(OCR.FromRect(ox + c1 - 3, oy + 413, c2 - c1 + 7, 20, OcrLang(), tf).Text)
            if v < 0
                continue
            votes[v] := (votes.Has(v) ? votes[v] : 0) + 1
            if votes[v] >= 2 {
                got := v
                break
            }
            if first < 0
                first := v
        }
        if got < 0
            got := first
        if got >= 0
            how := "screen reader"
        if digs != "" && got >= 0 && !CoinLearn(digs, unknown, got)
            return -1
        return got
    }
    return -1
}

CoinDigitsRead(scr, ox, oy, c1, c2, &digs, &unknown) {
    digs := "", unknown := []
    y0 := 0
    loop 11 {
        y := 415 + A_Index, x := c1
        while x <= c2 && !y0 {
            col := scr.GetColor(ox + x, oy + y, 0)
            if ((col >> 16) & 0xFF) >= 200 && ((col >> 16) & 0xFF) - (col & 0xFF) >= 75
                y0 := y
            x++
        }
        if y0
            break
    }
    if !y0
        return -1
    xa := c1 - 2, wid := c2 - c1 + 12, px := []
    loop 8 {
        y := y0 + A_Index - 1
        loop wid {
            r := (scr.GetColor(ox + xa + A_Index - 1, oy + y, 0) >> 16) & 0xFF
            px.Push(Max(0, Min(15, Round((r - 30) * 15 / 215))))
        }
    }
    at(x, j) => (x < xa || x >= xa + wid) ? 0 : px[j * wid + x - xa + 1]
    colOn(x) {
        loop 8
            if at(x, A_Index - 1) >= 8
                return true
        return false
    }
    tpls := COIN_DIGITS(), pos := c1, n := 0
    while pos <= c2 && n < 6 && !(n > 0 && c2 - pos < 4) {
        n++
        best := Map()
        for t in tpls {
            for s in [pos - 1, pos, pos + 1] {
                d := 0
                loop 8 {
                    j := A_Index - 1
                    loop t.w
                        d += Abs(at(s + A_Index - 1, j) - t.v[j * t.w + A_Index])
                }
                d /= t.w * 8
                if !best.Has(t.d) || d < best[t.d][1]
                    best[t.d] := [d, s, t.w]
            }
        }
        win := "", second := 99
        for dg, b in best
            if win = "" || b[1] < best[win][1]
                win := dg
        for dg, b in best
            if dg != win && b[1] < second
                second := b[1]
        if win != "" && best[win][1] <= 2.5 && second - best[win][1] >= 1 {
            digs .= win
            pos := best[win][2] + best[win][3]
        } else {
            w := 0
            while w < 8 && (w < 6 || colOn(pos + w))
                w++
            v := []
            loop 8 {
                j := A_Index - 1
                loop w
                    v.Push(at(pos + A_Index - 1, j))
            }
            unknown.Push({w: w, v: v})
            digs .= "?"
            pos += w
        }
        while pos <= c2 && !colOn(pos)
            pos++
    }
    return InStr(digs, "?") || digs = "" ? -1 : Integer(digs)
}

CoinLearn(digs, unknown, ocr) {
    txt := String(ocr)
    if StrLen(txt) != StrLen(digs)
        return false
    loop parse digs
        if A_LoopField != "?" && A_LoopField != SubStr(txt, A_Index, 1)
            return false
    k := 0, tpls := COIN_DIGITS()
    loop parse digs {
        if A_LoopField != "?"
            continue
        k++, u := unknown[k], dg := SubStr(txt, A_Index, 1), hex := ""
        for v in u.v
            hex .= Format("{:x}", v)
        line := dg "|" u.w "|" hex
        try {
            DirCreate A_ScriptDir "\Settings"
            FileAppend line "`n", A_ScriptDir "\Settings\coin_digits.txt"
        }
        tpls.Push(CoinTpl(line))
        AddLog("Coins: learned how a " dg " looks (the screen reader agreed on the other digits)")
    }
    return true
}

COIN_DIGITS() {
    static t := 0
    if IsObject(t)
        return t
    t := []
    for s in [
        "0|8|06fffa307f60ffc4ff500efbff500efbff600efb0ff60e900dfb8d7000fff500",
        "1|7|04cfe000cffe0000bfe0000afe0000afe0000afe0078dff88effffff",
        "1|7|06ff9000fff90001ff90000ff90000ff90000ff90088ffd88fffffff",
        "2|8|6efffff6ffa05cff00009fff008adff30cffff70affc4400fffd8888ffffffff",
        "2|8|7fffffd5ff607dfd0000dffd00aaefc20efffd50bffa5200fffc8887fffffffd",
        "2|8|afffffb3ff218ff90000fff902abff914efffb30cff75100fffa8884fffffff9",
        "3|8|0dffffff0005cff0004cffa000cffff0000008fd552007ffdfd88cfd0dfffff0",
        "4|8|004dfff006dffff00ffaaff08fa09ff0ffc5bff6ffffffff1111aff100009ff0",
        "5|8|efeedea0ddc88960cedddec011101cec00000bfb55200becaeb98ed82dedeca0",
        "6|8|04dfff606ffa0000ffc55510ffffff60ffa113c9ff9001ffffd889ff0fffff60",
        "6|8|07ffff70aff40000ff755520ffffff90ff311ff9ff100ff9af988fb45fffff70",
        "6|8|04dffff06efb0000ffc66660fffffff2ffa119ffff9007ff7ed88cf70efffff0",
        "7|8|fffffffdff607dfd2203efc2000efa0000dfa10000ff800000ff800000ff8000",
        "7|8|fffffff9ff218ff92205ff91002ff60002df700003ff400003ff400003ff4000",
        "8|8|6efffe60ffc608f0fffb07f03efeac30b93cffbbf80affffdc888cfd0efffff0",
        "9|8|4cfffff8bfd004ffbfe558ff09ffffff001116ff00004ff80588bfd209ffff10",
        "9|8|6efffff6ffa008ffffc66bff0effffff001119ff00009ff50788dfd00efffe00",
        "9|8|6fffffc6ffa003ffffc557ff0fffffff01112fff0000ffb50888fe800ffff600",
        "9|8|6efffff6ffa008ffffc55bff0dffffff001119ff00009ff50788dfd00efffe00"
    ]
        t.Push(CoinTpl(s))
    try loop read A_ScriptDir "\Settings\coin_digits.txt"
        if RegExMatch(A_LoopReadLine, "^\d\|[678]\|[0-9a-f]+$")
            t.Push(CoinTpl(A_LoopReadLine))
    return t
}

CoinTpl(s) {
    p := StrSplit(s, "|"), v := []
    loop parse p[3]
        v.Push(Integer("0x" A_LoopField))
    return {d: p[1], w: Integer(p[2]), v: v}
}

CoinNumber(txt) {
    for pair in [["O", "0"], ["D", "0"], ["Q", "0"], ["l", "1"], ["I", "1"], ["|", "1"], ["S", "5"], ["B", "8"], ["Z", "2"]]
        txt := StrReplace(txt, pair[1], pair[2])
    txt := RegExReplace(txt, "[\s,.]+")
    return RegExMatch(txt, "\d+", &m) && StrLen(m[0]) <= 5 ? Integer(m[0]) : -1
}

BaseValue(kind, shopOk := true, hoardOk := true) {
    if kind = "Curse"
        return -8
    if kind = "Shop" && !shopOk || kind = "Hoard" && !hoardOk
        return 0
    i := IndexOf(cfg["route"], kind)
    v := i ? cfg["route"].Length + 1 - i : 0
    return kind = "Rare_Chest" ? v * 2 : v
}

RareChestAt(r) => ImgFind(RareChestImage, r.a.cx - 48, 315, r.a.cx + 48, 462, &ix, &iy, 15, 0.2)

ChestLabels(r) {
    if !(ok := FT(&fx, &fy, r.a.sx1, r.a.sy1, r.a.sx2, r.a.sy2, 0.2, 0.2, Chest, , 1))
        return 0
    if sh := FT(&sx, &sy, r.a.sx1, r.a.sy1, r.a.sx2, r.a.sy2, 0.15, 0.15, ShrineLabel(), , 1) {
        keep := []
        for f in ok {
            fake := false
            for s in sh
                if Abs(s.x - f.x) <= 12 && Abs(s.y - f.y) <= 4
                    fake := true
            if !fake
                keep.Push(f)
        }
        ok := keep
    }
    return LabelCount(ok)
}

ShrineLabel() => "|<>*61$32.zzzzzzzzzzzBUMY3hMaM7wE3aUS5WEc3zzzzzzzzzzy" . "|<>*61$32.zzzzzzzzzzy/111zemO3zs0CcDy3921zzzzzzzzzzzy"
LabelCount(found) {
    seen := []
    for f in found {
        new := true
        for p in seen
            if Abs(p[1] - f.x) <= 15 && Abs(p[2] - f.y) <= 15
                new := false
        if new
            seen.Push([f.x, f.y])
    }
    return seen.Length
}

RoomChests(rare, labels) => rare ? (labels >= 2 ? ["Rare_Chest", "Chest"] : ["Rare_Chest"]) : labels ? ["Chest"] : []

FindRareChestX() {
    return ImgFind(RareChestImage, 247, 325, 561, 457, &ix, &iy) ? ix : -1
}

CurseIcon(r, &labelSeen := false) {
    static tpl := 0, lab := 0
    labelSeen := false
    if !IsObject(tpl) {
        tpl := Map()
        lab := IconPoints("003D2861105F3E972051357F305B3C90508859D7808859D7A08859D7B04E337CC0593A8CD06F49AFF04F347DG04E337CH05F3E97K08859D7L04E337CM04D3279N04D3279018947D9518947D9818947D9A18947D9C1472570D18947D9F18746D6H13F2164K18947D9027740C4528849E0828849E0A28849E0B2532D89C26A39AEF23B2062G2381E5CH241236BI2472676K28849E0L24A287AM2492777033C2A6B135D41A6234E378C33593E9F536245B1634C368973563D9A83543B97A3845DEDC36F4EC7D36245B0F35B40A4G34B3587H3563D9AI37351CEK3845DEDL34C3689M34B3586N34B3586", 0, 0)
        tpl["Money"] := IconPoints("A6460A5CC615089EE61709A1G61709A1I6500E6797420959B74E1292D76028B9F76028B9H7541EBDJ7490F8B88460A5EA8190AA3C87A1CE1E8A947CFG8A947CFI81C0BA5K81709A17946095D994913C2B99232D8D9A14AF0F9A14AF0H99A3EE4J97620DAL94C11AA6A4108588A4913C2AA590EDBCAA947CFEAC877FFGAC877FFIA7A1CE1KA3800D5MA1709A25B440A5B7B190AA39B7124D2BBC877FFDBB95FE7FBA947CFHBC16BF3JBC16BF3LB6519D7NB470F8A6C4C12918C7124D2ACC877FFCCC877FFECA947CFGCC877FFICC877FFKCC877FFMC3800D5OC4D0C655D15089E7D7A1CE19DC877FFBDC877FFDDC877FFFDC877FFHDC877FFJDC877FFLDB95FE7ND4712C0PD4009576E2906BB8EC877FFAEC877FFCEA947CFEE7A1CE1GE7A1CE1IEC877FFKEC877FFMEC877FFOE1609A05F1709A07F7A1CE19FC877FFBFC877FFDF3800D5FF3800D5HF590EDBJFC877FFLFB95FE7NF4913C2PF4B0C636G4913C28GC16BF3AGB95FE7CG7A1CE1EG3800D5GG3800D5IGC877FFKGA947CFMGC877FFOG1609A05H1609A07H3800D59HC877FFBHC877FFDH3800D5FH3800D5HH590EDBJHC877FFLHB95FE7NH2906BBPH490B606I2805BB8IC16BF3AIC16BF3CI7A1CE1EI3800D5GI3800D5IIC877FFKIC877FFMIB95FE7OI16089F5J4C0C647J1C0BA59JC877FFBJC877FFDJ7A1CE1FJ7A1CE1HJ9232D8JJC877FFLJA14AF0NJ4B11906K460F898K7D2CE6AKC877FFCKB95FE7EKA14AF0GKA14AF0IKC877FFKKC877FFMK590EDBOK43095B7L1609A19L7A1CE1BLC877FFDLC877FFFLB95FE7HLC877FFJLC877FFLL590EDBNL410C828M3E0CA7AM7D2CE6CMB95FE7EMA947CFGMC877FFIMA14AF0KM590EDBMM460E8A9N1809A2BN7A1CE1DNC877FFFNB95FE7HNB95FE7JN590EDBLN470E8BAO3B0BA3CO2805BBEO4A13C3GO4913C2IO2705BAKO440C87BP14089DDP1709A1FP1709A1HP1609A0JP400B82", 4, 28)
        tpl["Shopping"] := IconPoints("J73A0D57I8E50A65K83F0E5EF9390B56H956177BL9390A56GA511475IA75076DBB3C0B5CDB430C68FB581582JB550573LB53137AAC450E67EC571284IC570261MC470E6B9D49106DFD741DACHD75076DJD75076DND3E0B606E390A558E511474CE40059FME621792OE450F66QE390B567F551678BF5708C1HF2D027BJF1C037CLF7D22B6NF661995PF521576AG40059FKG2D027B5H4D136D7HA806FB9H3404C7BH3404C7DH1902B4FH3B03B7HH2D027BJHAA0AB6LH2D027BNH570261PH2D027BRH59187E4I430F626IA806FB8IA806FBAI6A04EDCI1902B4EI1902B4GI3B03B7IIE03B61KI440492MI570261OI870051QICC0568SI4A116D3J3E0D5C7J1902B49J1902B4BJ6A04EDDJ6A04EDFJ3B03B7JJAA0AB6TJ3A0A59AK6A04EDCK3B03B7EK6A04EDIK000BAEQK550573SK49106D3L440F637L5505739LA806FBBL3B03B7DLA806FBNL440492PL5505734M5317756MAA0AB68MAA0AB6AM6A04EDIM013BD4OM711FA2QM56177C3N390C545N621F857N5505739N550573DN1C037CHN000BAEPN5214784O3A0D546OAA0AB6OO460D6A5P3F0F5A7P5505739P550573DP1C037CHP1C037CLP1C037C", 4, 28)
        tpl["Shielding"] := IconPoints("B53D0754D5410659F5410559H5410759J53D075486420B59M64208599766167FL765117FA8E6ECF9C8AAB7D7E87887B0G87887B0I8E6ECF9K8AAB7D799AAB7D7B9AC774CD9B38A64F96A4236H9B38A64J96A4236L94B57856A4D0C658AAAB7D7AA6A4236CAAC774CEA6A4236GAAC774CIA6A4236KAAC774CMA4B5785OA4A03655B3F08579BE6ECF9BBAC774CDBB38A64FB6A4236HBB38A64JB6A4236LB4B5785PB3E02576C580D728CAAB7D7AC6A4236CCAC774CEC6A4236GCAC774CIC6A4236KCAC774CMC4B5785OC5605725D4107599DAAB7D7BDAC774CDDB38A64FD6A4236HDB38A64JD6A4236LD4B5785PD4003596E590A738E7887B0AE6A4236CEAC774CEE6A4236GEAC774CIE6A4236KEAC774CME7887B0OE5907745F4106599F7887B0BFAC774CDFB38A64FF6A4236HFB38A64JF6A4236LF7887B0PF4104596G590B738G7887B0AG6A4236CGAC774CEG6A4236GGAC774CIG6A4236KGAC774CMG7887B0OG5907735H4107589HAAB7D7BHAC774CDHB38A64FH6A4236HHB38A64JH6A4236LH7887B0PH4004586I560E708IE6ECF9AI6A4236CIAC774CEI6A4236GIAC774CII6A4236KIAC774CMI4B5785OI5506709JAAB7D7BJAC774CDJB38A64FJ6A4236HJB38A64JJ6A4236LJ4B57856K480A608KAAB7D7AK6A4236CKAC774CEK6A4236GKAC774CIK6A4236KKAC774CMK4B5785OK4603607L550D6FBLAC774CDLB38A64FL6A4236HLB38A64JL6A4236NL53046FAM4B5785CMAC774CEM6A4236GMAC774CIM6A4236KM4B5785BNAC774CDNB38A64FN6A4236HNB38A64JN6A42368O41045ACO4B5785EO7887B0GO4B5785IO4B5785MO40025A9P43035CLP41025C", 4, 28)
        tpl["Regen"] := IconPoints("A6470F61C63F0C57K6440E5DM6440E5D774F1268D75F197AF7430E5BH7491061P73F0B576852136BA8FFFFFFC8FFFFFFG8581671K8FFFFFFM8FFFFFFQ83E0A5759410D5899FFFFFFB9FFFFFFF9711F8CH9772192J9FFFFFFL9FFFFFFN99E33FF4A4910618AFFFFFFAA9E33FFCA9E33FFEAFFFFFFIAFFFFFFKA9E33FFMA9E33FFOAFFFFFF3B3F0C577B9E33FF9BDC5FFFBBDC5FFFDB9E33FFFBFFFFFFHBFFFFFFJBDC5FFFLBDC5FFFNBDC5FFFPB2E04896CFFFFFF8C9E33FFACDC5FFFCCDC5FFFEC9E33FFGCFFFFFFIC9E33FFKCDC5FFFMCDC5FFFOC9E33FFQC2E04893D4E11687D9E33FF9DDC5FFFBDDC5FFFDDFFFFFFFD9E33FFHD9E33FFJDDC5FFFLDDC5FFFNDDC5FFFPD2E04896EFFFFFF8E9E33FFAEDC5FFFCEFFFFFFEE9E33FFGE2E0489IE9E33FFKEFFFFFFMEDC5FFFOE9E33FFQE2E0489SE4000613F4F126A7F9E33FF9FDC5FFFBFDC5FFFDF9E33FFFF2E0489HF2E0489JFFFFFFFLFDC5FFFNFDC5FFFPF2E04896GFFFFFF8G9E33FFAGFFFFFFCG9E33FFEG9E33FFGG2E0489IG9E33FFKG9E33FFMGDC5FFFOG9E33FFQG2E0489SG3D005C3H450E5E7H9E33FF9HDC5FFFBH9E33FFDH2E0489FH2E0489HH2E0489JH2E0489LH9E33FFNHDC5FFFPH2E04896IFFFFFF8I9E33FFAI9E33FFCI2E0489EI2E0489GI2E0489II2E0489KI2E0489MIDC5FFFOI9E33FFQI2E04895J4A0C647J2E04899JDC5FFFBJ9E33FFDJ2E0489FJ2E0489HJ2E0489JJ2E0489LJ9E33FFNJDC5FFF6K590A78AKDC5FFFCKFFFFFFEKFFFFFFGK2E0489IKFFFFFFKKFFFFFFMK2E0489QK4302629L2E0489BLDC5FFFDLFFFFFFFL2E0489HL2E0489JLFFFFFFLLDC5FFFNL2E0489PL4502638M460463AM2E0489CMDC5FFFEMFFFFFFGM2E0489IMFFFFFFKMDC5FFF9N560975DNDC5FFFFNFFFFFFHNFFFFFFJN2E0489NN470563AO460563EO2E0489GODC5FFFIO2E0489BP460563DP2E0489FPDC5FFFHPDC5FFF", 4, 28)
        tpl["Flying"] := IconPoints("E44D0467G44D0368C660067BI6540272B750046AD7A723F1F7A723F1H79400D8J7680289A8400358E8A723F1G8490251I89400D8B95B0577D9A723F1F9490251H9490251L951016EAA4C0366EAA723F1GA6E0C79IA490251KA9400D8MA550273BB6A0689DB9400D8FB490251HB6E0C79JB9400D8NB4C0168AC5A0476EC9400D8GC6E0C79IC6E0C79KC9400D8MC6D03919D52046DDD490251FD490251HD490251JD490251LD9400D8CEA723F1EE490251GE490251IE6E0C79KE6E0C79OE4C01699F61057FDF490251FF490251HF490251JF6E0C79LF9400D8PF43015E8G460360CG9400D8EG490251GG490251IG6E0C79KG6E0C79MG9400D8QG43015E7H3F0258BHA723F1DH490251FH6E0C79HH490251JH6E0C79LH6E0C79NH9400D8PH6102838I5D047BAIA723F1CI490251EI490251GI490251II490251KI6E0C79MI9400D8QI5702765J4002587J6D068CBJ9400D8DJ6E0C79FJ6E0C79HJ490251JJ6E0C79LJ6E0C79NJ490251RJ43015D4K400258AK490251CK490251EK6E0C79GK490251IK490251KK6E0C79MK6E0C79OK9400D85L5E057B9LA723F1BL490251DL6E0C79FL6E0C79HL490251JL6E0C79LL6E0C79NL6E0C79RL5402736MA723F18MA723F1AM490251CM6E0C79EM6E0C79GM6E0C79IM490251KM6E0C79MM6E0C79OM490251QM9400D8SM4E016B3N4602607N6E0C799N6E0C79DN6E0C79FN6E0C79HN6E0C79JN6E0C79LN6E0C79NN6E0C79PN9400D8TN3E01586O6E0C798O6E0C79EO6E0C79GO6E0C79IO490251KO6E0C79MO6E0C79OO490251QO9400D8SO5402735P4B0167BP560077JP6E0C79LP6E0C79NP6E0C79PP9400D8", 4, 28)
        tpl["Health"] := IconPoints("954D0763B54D0863D5410657H5410557J54D0763L54C06636648065E86640D7BA66A0F82C6660E7DE653096AG653096AI6660D7DK66A0D82M6640B7BO648065E57640D7A77410E5297410E52B7410E52D7410E52F78B17A1H7410E52J7410E52L7410E52N7410E52P7640C7A484E076368410E5288D652EDA8D652EDC8D652EDE8410E52G8410E52I8D652EDK8D652EDM8AB2CC4O8410E52Q84F07643948065E59410E5279AB2CC499D652EDB9D652EDD9D652EDF9410E52H9D652EDJ9D652EDL9AB2CC4N9D652EDP9AB2CC4R953086A2A45045A4A410E526AAB2CC48AD652EDAAD652EDCAD652EDEAAB2CC4GAAB2CC4IAAB2CC4KAAB2CC4MAAB2CC4OAAB2CC4QA410E52SA44055A3B64097B5BAB2CC47BD652ED9BD652EDBBAB2CC4DBAB2CC4FBAB2CC4HBAB2CC4JBAB2CC4LBAB2CC4NBAB2CC4PBD652EDRB640C7B2C4D05634C410E526CAB2CC48CD652EDACD652EDCCAB2CC4ECAB2CC4GCAB2CC4ICAB2CC4KCAB2CC4MCAB2CC4OCD652EDQC410E52SC4D06633D6B0A835DAB2CC47DAB2CC49DAB2CC4BDAB2CC4DDAB2CC4FDAB2CC4HDAB2CC4JD8A1C9FLDAB2CC4NDAB2CC4PDD652EDRD6A0C832E4D05634E410E526EAB2CC48ED652EDAEAB2CC4CEAB2CC4EEAB2CC4GEAB2CC4IE8A1C9FKE8A1C9FME8A1C9FOEAB2CC4QE410E52SE4D06633F64097B5FAB2CC47FD652ED9FD652EDBFAB2CC4DFAB2CC4FFAB2CC4HFAB2CC4JF8A1C9FLF8A1C9FNFAB2CC4PFAB2CC4RF640A7B4G410E526GAB2CC48GAB2CC4AGAB2CC4CGAB2CC4EGAB2CC4GGAB2CC4IG410E52KG8A1C9FMG8A1C9FOGAB2CC4QG410E523H48055E5H410E527HAB2CC49HAB2CC4BHAB2CC4DHAB2CC4FHAB2CC4HHAB2CC4JH8A1C9FLH8A1C9FNHAB2CC4PH410E52RH48055E4I4F07646I410E528IAB2CC4AIAB2CC4CIAB2CC4EIAB2CC4GIAB2CC4II8A1C9FKI8A1C9FMI8A1C9FOI410E52QI4F06645J5409697J410E529JAB2CC4BJAB2CC4DJAB2CC4FJAB2CC4HJ8A1C9FJJ410E52LJ8A1C9FNJ410E52PJ5407696K5408698K410E52AK8A1C9FCKAB2CC4EKAB2CC4GK8A1C9FIK410E52KK8A1C9FMK410E52OK5306697L5408699L410E52BLAB2CC4DLAB2CC4FLAB2CC4HL410E52JL410E52LL410E52NL5206698M520669AM410E52CM410E52EM410E52GM410E52IM8A1C9FKM410E52MM5104699N510469BN410E52DN410E52FN410E52HN8A1C9FJN410E52LN510469AO4F0269CO750495EO8A1C9FGO8A1C9FIO770695KO500369BP4F0169DP410E52FP8A1C9FHP410E52JP500369", 4, 28)
        tpl["Wind"] := IconPoints("F540005CH542005DC64E006EE67675C6G6B0B9F0I6B0B9F0K6B0B9F0M63F005AQ67675C6B74F006FD77675C6F7B0B9F0H7B0B9F0J7B0B9F0L7560078N74B0069P77675C6A87675C6C8B0B9F0E8B0B9F0G87740B7I87740B7K87675C6M8610085O859007CQ8B0B9F07941005D99B0B9F0B9B0B9F0D97740B7F97740B7H97740B7J97740B7L9B0B9F0N97675C6P9B0B9F0R94400618A5C0080AAB0B9F0CA7740B7EA7740B7GA7740B7IA7740B7KA7740B7MA7675C6OA7675C6QAB0B9F07BB0B9F09B7675C6BB7740B7DB7675C6FB7675C6HB7740B7JBB0B9F0LBB0B9F0NBB0B9F0PB7675C66C4F006F8CB0B9F0AC7675C6CC7675C6EC7740B7GC7740B7ICB0B9F0KCB0B9F0MCB0B9F0OCB0B9F0QC5400747DB0B9F09D7740B7BD7675C6DD7740B7FD7740B7HD7740B7JDB0B9F0LDB0B9F0NDB0B9F0PD6100846E4D006D8E7675C6AEB0B9F0CEB0B9F0EEB0B9F0GEB0B9F0IEB0B9F0KE7675C6MEB0B9F0OE7675C67F7740B79F7675C6BFB0B9F0DFB0B9F0FFB0B9F0HFB0B9F0JFB0B9F0LFB0B9F0NFB0B9F0PF4900666G4600668G7740B7AGB0B9F0CGB0B9F0EGB0B9F0GGB0B9F0IG7675C6KGB0B9F0MGB0B9F0OG5900797H7675C69H70009DBH7675C6DH7675C6FH7675C6HH7675C6JHB0B9F0LHB0B9F0NHB0B9F0PH42005F8I7675C6AI71009FCI7675C6EI7675C6GIB0B9F0IIB0B9F0KI7675C6MI7675C6OI540075QI7675C69J7675C6BJ7675C6DJB0B9F0FJB0B9F0HJB0B9F0JJB0B9F0LJB0B9F0NJ7675C6PJ40005D8K3E005BAK7675C6CK7675C6EKB0B9F0GKB0B9F0IK7675C6KKB0B9F0MK7675C6OK7675C69L470068BL5B0083DL7740B7FL7675C6HL7675C6JLB0B9F0LL7675C6NL7675C6AM7675C6CM62008BEM7E00ADGMB0B9F0IMB0B9F0KMB0B9F0MM530074BN7675C6DN6B0095FN7675C6HNB0B9F0JNB0B9F0LN550077CO7675C6EOB0B9F0GOB0B9F0IOB0B9F0KO7675C6DP59007CFP7675C6HPB0B9F0JP630087", 4, 28)
        tpl["Exploding"] := IconPoints("6444055A75590A71954207574652076986630F7BA63F0854G63F035537500668577641C1B75C1173D7510769F75D0777H75E0879J7500868L7490860N745055CP74104576831367388F96BFFC86B1283G87641C1I8670C82M85D0B76394D066459313673797641C199F96BFFB99122A8D97C1097J9791496L9781594P97641C1R94104574A4E06648AF96BFFAAF96BFFEA9E19B9KAF96BFFOA7641C15B6B0D829B313673BB7641C1DB7641C1HB8D13ABNB9F1ABFRB45055D6C73108A8C313673AC7641C1CC7641C1GC9919B5KCF96BFFQC5D09775D4C05637D770D92BD7641C1DD7641C1FD7641C1HDB626CFLDF96BFFRD5009686E60077A8E9C13B9CE313673EE7641C1GE7641C1KEF96BFFME7641C1OEF96BFFSE4107575F4F05689FA815C5BF313673DFF96BFFFF7641C1LF7641C1PFF96BFFRF5E1076CG313673EG7641C1GG7641C1KGF96BFFMG7641C1OGF96BFFSG4D0A645H4D05659H9210B1DH313673FH7641C1HHF96BFFJH7641C1LHF96BFFNHF96BFFPHF96BFFRH6B14846I5807728I820FA0AIAF1ECDEI7641C1GI7641C1II7641C1KIF96BFFMIF96BFFOIF96BFFSI4F0B675J47075E7J6B10859J9C22B9FJ313673HJ7641C1JJ7641C1LJF96BFFNJ7641C1PJF96BFFRJ6C11856K600F79AKF96BFFCKF96BFFEKF96BFFGK313673IK7641C1KKF96BFFMK313673OK313673SK5008685L520C6ABLF96BFFDLF96BFFFLF96BFFHL7641C1JL7641C1LL313673NL7641C1PL313673RL6C0D858MF96BFFAM7641C1CM7641C1EMF96BFFGMF96BFFIMF96BFFKM313673MM313673OM313673SM5005685N4E0B65FNF96BFFHN7641C1JN7641C1LN7641C1NN313673PN313673RN6C09856O540D6C8O71128CAOA521C3GOF96BFFIO7641C1KO313673MO313673OO313673SO4C04637P4107579P6D1089HPF96BFFJP7641C1LP313673NP313673PP313673RP63097B", 4, 28)
    }
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        loop 56 {
            ly := 334 + A_Index
            loop 36 {
                lx := r.a.cx - 46 + A_Index
                if IconScore(scr, ox + lx, oy + ly, lab, 0.85) < 0.85
                    continue
                labelSeen := true
                best := "", bestV := 0, secondV := 0
                for name, pts in tpl {
                    v := 0
                    for sh in [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, -1], [1, -1], [-1, 1]]
                        v := Max(v, IconScore(scr, ox + lx + sh[1], oy + ly + sh[2], pts, 0.3))
                    if v > bestV
                        secondV := bestV, best := name, bestV := v
                    else if v > secondV
                        secondV := v
                }
                if bestV >= 0.4 && bestV - secondV >= 0.25
                    return best = "Shopping" ? "Money" : best
                static told := false
                if !told {
                    told := true
                    AddLog("A curse icon it doesn't know yet (best match " Round(bestV * 100) "%), reading the panel instead")
                    SaveDebugShot("curse_icon")
                }
                return ""
            }
        }
    }
    return ""
}

IconPoints(s, ox, oy) {
    static abc := "0123456789ABCDEFGHIJKLMNOPQRSTUV"
    pts := []
    loop StrLen(s) // 8 {
        i := (A_Index - 1) * 8 + 1, rgb := Integer("0x" SubStr(s, i + 2, 6))
        pts.Push([InStr(abc, SubStr(s, i, 1), true) - 1 - ox, InStr(abc, SubStr(s, i + 1, 1), true) - 1 - oy,
            (rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF])
    }
    return pts
}

IconScore(scr, sx, sy, pts, need) {
    allowed := Floor(pts.Length * (1 - need)), miss := 0
    for p in pts {
        col := scr.GetColor(sx + p[1], sy + p[2], 0)
        if Abs(((col >> 16) & 0xFF) - p[3]) > 25 || Abs(((col >> 8) & 0xFF) - p[4]) > 25 || Abs((col & 0xFF) - p[5]) > 25
            if ++miss > allowed
                return 0
    }
    return 1 - miss / pts.Length
}

DetectCurse() {
    static curses := 0
    if !IsObject(curses)
        curses := Map("Flying", CurseofFlight, "Wind", CurseOfWind, "Money", CurseOfMoney, "Health", CurseofHealth,
            "Shielding", CurseOfShielding, "Regen", CurseOfRegen, "Exploding", CurseOfExplosion)
    t0 := A_TickCount, n := 0
    while A_TickCount - t0 < 3000 {
        for name, pat in curses
            if Seen(121, 168, 681, 493, pat, 0.05)
                return name
        if Mod(++n, 2) = 1 && (name := CurseFromText()) != ""
            return name
        Wait(150)
    }
    return ""
}

CurseFromText() {
    static words := [["fli|fly", "Flying"], ["win", "Wind"], ["shop|mon", "Money"], ["hea|vit", "Health"],
        ["shi", "Shielding"], ["reg", "Regen"], ["exp|eru", "Exploding"]]
    static effects := [["m[o]n[e][yv]|[kh]on[e][vy]\b|drops|shop\s*pric|prices", "Money"],
        ["exp[il]|erupt|deaths\s*range", "Exploding"], ["f[il]y[il]ng|f[il]ight", "Flying"],
        ["sh[il]e[il]d", "Shielding"], ["regen", "Regen"], ["hea[il]th|v[il]ta[il]", "Health"], ["\bw[il]nd\b|enemy\s*speed", "Wind"]]
    global lastCurseRaw
    txt := ""
    try WinGetClientPos &ox, &oy, , , RBX
    catch
        return ""
    Stale()
    if Det("Enter", &ex, &ey) {
        cx := ex - 3, cy := ey - 32
        x := Max(0, cx - 210), y := Max(0, cy - 230)
        w := Min(800 - x, 420), h := Max(40, cy - 15 - y)
        for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}]
            try txt .= " " OCR.FromRect(ox + x, oy + y, w, h, OcrLang(), tf).Text
    }
    try txt .= " " OCR.FromRect(ox + 110, oy + 130, 570, 340, OcrLang(), {scale: 2, grayscale: true}).Text
    lastCurseRaw := Trim(RegExReplace(txt, "\s+", " "))
    if RegExMatch(txt, "i)curse\s*o\s*f\s*([a-z]{3,})", &m)
        for pr in words
            if RegExMatch(m[1], "i)^(" pr[1] ")")
                return pr[2]
    low := StrLower(txt)
    for pair in [["1", "l"], ["|", "l"], ["0", "o"], ["5", "s"], ["$", "s"]]
        low := StrReplace(low, pair[1], pair[2])
    for pr in effects
        if RegExMatch(low, pr[1])
            return pr[2]
    return ""
}

RoomPurple(r) => ColorShare(r.a.cx - 35, 328, r.a.cx + 35, 393, IsCurseRoom) >= 0.4

ReadRoomCurse(r, &seen := false, &tries := 0) {
    seen := false, tries := 0
    loop 3 {
        tries := A_Index
        if A_Index > 1 {
            Wait(150)
            Stale()
        }
        label := false
        c := CurseIcon(r, &label)
        if c != "" {
            seen := true
            return c
        }
        if label || RoomPurple(r)
            seen := true
    }
    return ""
}

AvoidCurse(name) {
    i := IndexOf(cfg["curseRank"], name)
    return i && i <= cfg["skipWorst"]
}

CurseBadness(name) {
    if name = ""
        return 5
    i := IndexOf(cfg["curseRank"], name)
    return i ? 10 - i : 1
}

PanelDepth(d, raw) {
    ok := IsInteger(d) && Integer(d) >= 1 && Integer(d) <= dungeonTotal
    if !RegExMatch(raw, "(?<!\d)(\d{1,2})\s*/\s*(\d{2})(?!\d)", &m) || Integer(m[2]) != dungeonTotal || Integer(m[1]) < 1 || Integer(m[1]) > dungeonTotal
        return ok ? Integer(d) : ""
    top := Integer(m[1])
    if ok && Integer(d) != top && IsInteger(curDepth) && (Integer(d) = curDepth || Integer(d) = curDepth + 1)
        return Integer(d)
    return top
}

EnterRoom() {
    global bossDone, stageActive, dungeonTotal, closeStreak
    Step("entering the room")
    CloseUnitPanel()
    if !WaitDet("Enter", 5000, &ex, &ey) {
        Stale()
        if ShrineButtons() {
            HandleShrine()
            return
        }
        switch TextScreen() {
            case "Shrine":
                HandleShrine()
                return
            case "Chest":
                AddLog("This is the chest screen, not the room picker")
                SaveDebugShot("chest_screen")
                HandleChests()
                return
        }
        closeStreak++
        AddLog("No Enter button, closing the room picker")
        if closeStreak >= 2
            SaveDebugShot("no_enter")
        ClickDet("RedX", -3, -32, 8000)
        Wait(800)
        return
    }
    closeStreak := 0
    if RoomIsFinal(&at, &total) {
        bossDone := true
        AddLog("Final room (depth " at "/" total ")")
    }
    if total
        dungeonTotal := total
    Step("reading the room panel")
    depth := "", raw := "", roomMap := ""
    t0 := A_TickCount
    loop {
        roomMap := ReadRoomPanel(ex, ey, &depth, &raw)
        if roomMap != "" {
            AddLog("Room panel read: " SubStr(Trim(RegExReplace(raw, "\s+", " ")), 1, 70))
            break
        }
        if A_TickCount - t0 > 2000
            break
        Wait(200)
    }
    if at && (!IsInteger(depth) || Integer(depth) != at)
        depth := at
    else if !at
        depth := PanelDepth(depth, raw)
    if roomMap = ""
        AddLog("Couldn't read the map on the room panel" (raw != "" ? ". It said: " SubStr(Trim(RegExReplace(raw, "\s+", " ")), 1, 70) : " (no text found)"))
    ClickDet("Enter", 0, -30, 15000)
    stat.rooms++
    UpdateStats()
    stageActive := false
    if !bossDone && IsInteger(depth) && Integer(depth) >= dungeonTotal {
        bossDone := true
        AddLog("Final room (depth " depth ")")
    }
    LoadStage(roomMap, depth, false, true)
}

SpecialScreen() => Det("Shop") || Det("Shrine") || Det("Chest") || ShrineButtons() || TextScreen() = "Shrine"

ShrineButtons() => ColorShare(366, 394, 470, 420, IsYellowish) >= 0.35 && ColorShare(496, 394, 598, 420, IsReddish) >= 0.35
    && ColorShare(476, 396, 488, 420, IsDarkish) >= 0.8 && ColorShare(360, 430, 600, 448, IsDarkish) >= 0.8
IsYellowish(r, g, b) => r > 190 && g > 140 && b < 110
IsCurseRoom(r, g, b) => b >= r + 12 && b >= g + 25 && r >= g + 5 && b >= 35
IsReddish(r, g, b) => r > 150 && g < 90 && b < 90
IsDarkish(r, g, b) => r + g + b < 170

ShrineGone() => !Det("Shrine") && !ShrineButtons() && TextScreen() != "Shrine"

PlayTo(where) {
    Clk(85, 295)
    t0 := A_TickCount
    while A_TickCount - t0 < 2500 {
        Wait(150)
        if PlayChooserUp() {
            Clk(where = "summer" ? 270 : where = "misty" ? 400 : 529, 323)
            return true
        }
        if PickTeleportUp() {
            PickTeleportSpot(where, &px, &py)
            Clk(px, py)
            return true
        }
        if SigLight(SceneSig()) <= 25
            break
    }
    return false
}
PlayChooserUp() => RowsWith(209, 285, 222, 365, (r, g, b) => g >= 200 && r <= 110 && b <= 140) >= 0.7
    && RowsWith(468, 285, 481, 365, (r, g, b) => g >= 180 && b >= 180 && r <= 90) >= 0.7
    && ColorShare(180, 285, 204, 365, (r, g, b) => Max(r, g, b) <= 35) >= 0.8
RowsWith(x1, y1, x2, y2, test) {
    hits := 0, total := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        py := y1
        while py <= y2 {
            px := x1, got := false
            while px <= x2 && !got {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                got := test((col >> 16) & 0xFF, (col >> 8) & 0xFF, col & 0xFF)
                px++
            }
            hits += got ? 1 : 0, total++
            py += 6
        }
    }
    return total ? hits / total : 0
}

ColorShare(x1, y1, x2, y2, test) {
    hits := 0, total := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        px := x1
        while px <= x2 {
            py := y1
            while py <= y2 {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                hits += test((col >> 16) & 0xFF, (col >> 8) & 0xFF, col & 0xFF) ? 1 : 0
                total++
                py += 6
            }
            px += 8
        }
    }
    return total ? hits / total : 0
}

ScreenText() {
    static cache := "", key := -1
    Fresh()
    if snapTick && key = snapTick
        return cache
    cache := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        cache := OCR.FromRect(ox + 100, oy + 120, 600, 400, OcrLang(), {scale: 1.5, grayscale: true}).Text
        cache := StrUpper(RegExReplace(cache, "\s+", " "))
    }
    key := snapTick
    return cache
}

TextScreen() {
    t := ScreenText()
    if t = ""
        return ""
    hits := 0
    for w in ["OFFER", "RECEIVE", "ACCEPT", "DENY"]
        if InStr(t, w)
            hits++
    if hits >= 2 || (hits && RegExMatch(t, "SHR[I1L!|]NE"))
        return "Shrine"
    if RegExMatch(t, "OPEN ?CHESTS")
        return "Chest"
    return ""
}

ShrineKindFromText() {
    static spellings := Map("Armor", "ARMOR", "Burst", "BURST", "Chaos", "CHAOS", "Frenzy", "FRENZY", "Vamparism", "VAMPARISM|VAMPIRISM", "Eruption", "ERUPTION", "Vitality", "VITALITY")
    static effects := [["BURST", "Burst"], ["ARMOU?RED", "Armor"], ["RANDOM", "Chaos"], ["ENEMY ?SPEED", "Frenzy"], ["REGEN", "Vamparism"], ["EXPLOSIVE ?DEATH|DEATH ?RANGE", "Eruption"], ["ENEMY ?HEALTH|VITAL", "Vitality"]]
    loop 4 {
        if A_Index > 1 {
            Clk(510, 300)
            Keys("{WheelDown 3}")
            Wait(450)
        }
        txt := ""
        for area in [[412, 236, 190, 145, {scale: 3, grayscale: true}], [412, 236, 190, 145, {scale: 3, grayscale: true, invertcolors: true}],
            [120, 160, 560, 320, {scale: 2.5, grayscale: true}]] {
            try {
                WinGetClientPos &ox, &oy, , , RBX
                txt .= " " StrUpper(OCR.FromRect(ox + area[1], oy + area[2], area[3], area[4], OcrLang(), area[5]).Text)
            }
        }
        txt := RegExReplace(txt, "\s+", " ")
        if RegExMatch(txt, "CURSE ?[O0]F ?([A-Z]{3,})", &m) {
            best := "", bestD := 3
            for k, spelled in spellings
                for sp in StrSplit(spelled, "|") {
                    d := Levenshtein(sp, m[1])
                    if d < bestD
                        best := k, bestD := d
                }
            if best != ""
                return best
        }
        if InStr(txt, "CURSE")
            for pr in effects
                if RegExMatch(txt, pr[1])
                    return pr[2]
    }
    if IsSet(m) && IsObject(m)
        AddLog("Shrine curse read as '" m[1] "', not one I know")
    return ""
}

ClickShrineButton(deny) {
    name := deny ? "ShrineDeny" : "ShrineAccept"
    if Det(name)
        return ClickDet(name, 0, -30, 6000)
    if OcrFindWord(120, 300, 560, 220, deny ? "i)^D[E3]NY" : "i)^ACC[E3]PT", &bx, &by) {
        loop 3 {
            Clk(bx, by)
            if WaitFor(ShrineGone, 1500, 250)
                return true
        }
    }
    if ShrineButtons() {
        loop 3 {
            Clk(deny ? 546 : 417, 407)
            if WaitFor(ShrineGone, 1500, 250)
                return true
        }
    }
    return false
}

OcrFindWord(x, y, w, h, re, &cx, &cy) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        res := OCR.FromRect(ox + x, oy + y, w, h, OcrLang(), {scale: 2, grayscale: true})
        for wd in res.Words {
            if RegExMatch(wd.Text, re) {
                cx := Round(x + wd.x + wd.w / 2), cy := Round(y + wd.y + wd.h / 2)
                return true
            }
        }
    }
    return false
}

SaveDebugShot(tag) {
    static done := Map()
    if done.Has(tag) || !WinExist(RBX)
        return
    done[tag] := true
    try {
        DirCreate A_ScriptDir "\Logs"
        Snap()
        WinGetPos &wx, &wy, &ww, &wh, RBX
        file := A_ScriptDir "\Logs\" tag "_" FormatTime(, "yyyyMMdd_HHmmss") ".bmp"
        FindText().SavePic(file, wx, wy, wx + ww - 1, wy + wh - 1, 0)
        AddLog("Saved a screenshot of it: Logs\" tag "_....bmp")
    }
}

RoomPickShot() => LogShot("roomShot", "rooms", "room", "the rooms")

ShopShot() => LogShot("shopShot", "shop", "shop", "the shop")

LogShot(key, sub, prefix, what) {
    if !cfg.Has(key) || !cfg[key] || !WinExist(RBX)
        return false
    try {
        dir := A_ScriptDir "\Logs\" sub
        DirCreate dir
        name := prefix "_" (IsInteger(curDepth) ? curDepth : "x") "_" FormatTime(, "yyyyMMdd_HHmmss") ".png"
        if !CaptureGamePng(dir "\" name)
            return false
        AddLog("Saved " what ": Logs\" sub "\" name)
        old := []
        loop files dir "\" prefix "_*.png"
            old.Push(A_LoopFileTimeModified "|" A_LoopFileFullPath)
        if old.Length > 300 {
            list := ""
            for f in old
                list .= f "`n"
            list := Sort(RTrim(list, "`n"))
            for f in StrSplit(list, "`n")
                if A_Index <= old.Length - 300
                    try FileDelete(SubStr(f, InStr(f, "|") + 1))
        }
        return true
    }
    return false
}

SHOP_ITEMS() => ["Philosophers Stone", "Mask of Riches", "Golden Mushroom", "Golden Branch", "Genie Lamp",
    "Golden Fishhook", "Fish Hook", "Shimmering Moon Fragment", "Celestial Blade", "Stormbringer", "Scimitar", "Archmage's Hat", "Aures Maul",
    "Magic Tome", "Solar Cleaver", "Headsplitter", "Axe", "Sword", "Mage Coat", "Reaper Scythe", "Glacial Axe", "Ice Dagger",
    "Speedy Boots", "Ninja Belt", "Nimble Cloak", "Elf Bow", "Longbow", "Dagger", "Bow"]
SHOP_MAGIC() => ["Archmage's Hat", "Magic Tome", "Mage Coat"]
SHOP_PHYSICAL() => ["Aures Maul", "Solar Cleaver", "Headsplitter", "Axe"]

SHOP_ICONS() {
    static m := 0
    if IsObject(m)
        return m
    m := Map()
    src := [
        "Archmage's Hat", "71484A77814D65B4914D65B4A14D65B4B14D65B4E14D65B462484A77724D65B4824D65B492484A77B24D65B4C2484A77D2484A77E24D65B4634D65B4734D9BE683484A7793484A77B3484A77C3484A77D34D65B4E3484A77644D9BE6744D9BE6844D65B494484A77A4484A7755484A77654D9BE6754D9BE6854D65B495484A77A5484A77564D65B4664D9BE6764D9BE6864D65B496484A77A6484A7747484A77574D65B4674D65B477484A7787484A7797484A77A7484A77B7484A77C7484A7738484A77484D65B4584D9BE6684D9BE6784D9BE6884D65B498484A77A8484A77B8484A77C8484A77D8484A7729484A77394D65B4494D9BE6594D9BE6694D9BE6794D9BE6894D65B4994D65B4A9484A77B9484A77C9484A77D9484A77E9484A772AE6904E3A4D65B44A4D9BE65A4D9BE66A4D9BE67A4D9BE68A4D65B49A4D65B4AA484A77BA484A77CA484A77DA484A77EACD683D3BFBB9544BFBB9545B4D9BE66B4D9BE67B4D9BE68B4D65B49B4D65B4AB4D65B4BBE6904ECBE6904EDBE6904E3CFBB9544CFBB9545C4D9BE66C4D9BE67C4D9BE68C4D65B49C4D65B4AC4D65B4BCE6904ECCE6904EDCE6904E5DFBB9546DFBB9547DFBB9548DFBB9549DFBB954ADFBB954",
        "Axe", "649BABB274CD683D849E453994694F62659BABB2759BABB2857F708A95694F62A59BABB2C5FFFFFFD5FFFFFF669BABB2769BABB2867F708A96694F62A69BABB2B69BABB2C69BABB2D6FFFFFF677F708A777F708A87694F62979BABB2A79BABB2B79BABB2C79BABB2D7FFFFFF48CD683D58CD683D689E4539787F708A88694F62987F708AA89BABB2B89BABB2C89BABB2D8FFFFFF49CD683D59CD683D699E4539797A3045997F708AA99BABB2B99BABB2C99BABB2D9FFFFFF3ACD683D4A9E45395A9E45396A7A30459A7F708AAA7F708ABA9BABB2CAFFFFFF3BCD683D4B9E45395B9E45396B7A3045AB7F708ABB9BABB2CBFFFFFF3C7A30454C7A30455C7A3045ACFFFFFFBCFFFFFF3D7A30454D7A30455D7A3045ADFFFFFFBDFFFFFF",
        "Bow", "002F3046102F3046202F3046302F3046402F3046502F3046602F3046702F3046802F3046902F3046A02F3046B02F3046C02F3046D02F3046E02F3046F02F3046G02F3046H02F3046I02F30463292A98423547E6433374E4A439E4539539E453963CD683D73CD683D24FCA790447A3045547A3045647A3045749E4539849E45399492A984B89E4539C9CD683DBA7A3045CC374E4ABDFCA790CD374E4A",
        "Dagger", "B1F79617C1F79617D1E83B3BE1E83B3BA2F79617B2AE2334C2AE2334D2AE2334E2E83B3B93F79617A3AE2334B3AE2334C37A3045D3AE2334E3E83B3B94F79617A4AE2334B4AE2334C47A3045D4AE2334E4E83B3B85F7961795AE2334A5AE2334B57A3045C5AE2334D5AE2334E5E83B3B369E453986F7961796AE2334A67A3045B6AE2334C6AE2334D6E83B3B379E4539479E4539579E453977F7961787AE2334977A3045A7AE2334B7AE2334C7E83B3B387A304548CD683D58CD683D68CD683D78CD683D887A304598AE2334A8E83B3BB8E83B3B397A3045499E4539599E453969E83B3B797A304589CD683D99E83B3B4A7A30455A7A30456ACD683D7AE83B3B8ACD683D3BCD683D4B9E45395B9E45396B7A30457B9E45398BCD683D9B9E45392C7A30453C9E45394C9E45395C7A30457C7A30458C7A30459C9E4539AC9E45392D7A30453D7A30454D7A3045",
        "Elf Bow", "002F3046102F3046202F3046302F3046402F3046502F3046602F3046702F3046802F3046902F3046A02F3046B02F3046C02F3046D02F3046E02F3046F02F3046G02F3046H02F3046I02F30463392A9844392A9845392A9846392A9847392A984C3547E64D392A98434FCA79064547E6474547E648492A984C4E6904ED4547E6435FCA7907592A98485547E649592A984A592A984B5E6904E36FCA79086CD683D96374E4AA6E6904EB6374E4A37F6818177CD683D879E453997E6904EA7374E4AB7374E4A38F6818168CD683D789E453988E6904E987A3045A87A3045B8547E64C8374E4A39F68181997A30453AF681818A7A3045CA547E64DA374E4ADB374E4ADC374E4A3D7A30454D7A30455D374E4A6DF681817DF681818DF681819DF68181ADFCA790BDFCA790CDFCA790DD374E4A5E7A3045",
        "Fish Hook", "002F3046102F3046202F3046602F3046702F3046802F3046902F3046A02F3046B02F3046C02F3046D02F3046E02F3046F02F3046G02F3046H02F3046I02F304631C7DCD0419BABB2519BABB222FFFFFF629BABB223C7DCD0639BABB234C7DCD0449BABB2549BABB2647F708A74966C6CC49BABB2D4FFFFFFE4C7DCD0F49BABB265966C6C75AB947A85966C6CD59BABB2E57F708A76966C6C86FFFFFFE69BABB2777F708A87FFFFFFF7C7DCD0787F708A88C7DCD0F8C7DCD0797F708A89C7DCD0F9C7DCD06AC7DCD07A9BABB2FA9BABB26BC7DCD0FB7F708A6CC7DCD07C9BABB2EC9BABB27D9BABB2ED7F708A7EC7DCD08E9BABB29E9BABB2DE7F708AAF7F708ABF7F708ACF7F708A",
        "Genie Lamp", "C0FFFFFFD0F9C22B61FFFFFF71F7961781F9C22B91F9C22BB1F9C22BC1F79617E1F7961742F9C22B52F9C22B62F79617729E453982F7961792FFFFFFA2F9C22BB29E4539F2F9C22B43F9C22B53F9C22B63F79617739E453983F7961793FFFFFFA3F9C22BB39E4539F3F9C22B44F7961754F7961764F9C22B74F7961784F7961794F79617A4F9C22BB49E4539C4F79617F4F7961745F9C22B55F9C22B65F7961775F9C22B85F7961795F79617A5F9C22BB59E4539C5F9C22BD5F79617E5F7961766FFFFFF76F7961786F7961796F9C22BA69E4539B6F79617C69E4539D6F9C22B47FFFFFF57FFFFFF67F9C22B77F9C22B87F9C22B979E4539A7F79617B7F7961738FFFFFF48F9C22B58F9C22B68F79617789E4539889E453998F79617A8F79617B89E4539C8F7961729F9C22B39F9C22B49F7961759F7961769F9C22B79F9C22B89F7961799F79617A99E4539B9F79617C9F9C22B1AF9C22B2A672A393AF796177A9E45398A9E45399A9E4539AAF79617BAFFFFFFCAF9C22B1BF796172BF796179BF79617ABF9C22BBBF9C22B",
        "Glacial Axe", "728FD3FF824D65B492473341834D9BE693473341A3694F62B3694F62E347334194473341C4694F62D4473341F44D65B485473341958FD3FFB5473341C5323353E54D65B4F54D9BE676473341864D9BE6C6473341D64D65B4E64D9BE6F68FD3FF77694F62C7323353E74D9BE6F7FFFFFF68625565D84D65B4E84D9BE6F88FD3FF49966C6C59966C6CC94D65B4E94D65B4F94D9BE63A6255659A4D65B4AA4D65B4BA4D65B4CA4D9BE6DA4D9BE6EA8FD3FF1B4733419B4D65B4AB8FD3FFBB4D9BE6CB8FD3FFDB8FD3FF1C8FD3FF8C4D65B49C4D9BE61D8FD3FF8D4D65B49D4D9BE6",
        "Golden Branch", "81F7961772F7961782F9C22BF2F7961773FFFFFF839E4539E3F9C22BF3F7961774F9C22B849E4539D4F9C22BE4F7961775F79617859E4539C5F9C22BD5F79617E59E453926F7961776F9C22B86F7961796F9C22BA6FFFFFFB6F9C22BC69E4539D69E453927F9C22B779E453987F7961797F79617A79E4539B79E4539289E453938F9C22B78F79617889E4539299E453939F7961769F79617799E45393A9E45394AF9C22B5AF9C22B6AF796177AF796178AF9C22B9AFFFFFFAAFFFFFFBAF9C22BCAF9C22B3BF9C22B4BF796175BF796176B9E45397B9E45398B9E45399B9E4539AB9E4539BB9E4539CBF79617DBF9C22BEBF9C22B3CF796174CF796175C9E45396C9E4539ECF79617FCF796173DF796174DF796175D9E45396D9E4539EDF79617FDF796173E9E45394E9E45395E9E45392FF796173F9E45394F9E45395F9E45396F9E45397F9E4539",
        "Golden Fishhook", "002F3046102F3046202F3046602F3046702F3046802F3046902F3046A02F3046B02F3046C02F3046D02F3046E02F3046F02F3046G02F3046H02F3046I02F304631F9C22B41F7961751F7961722FFFFFF62F7961723F9C22B63F7961734F9C22B44F7961754F79617649E453974966C6CC4F79617D4FFFFFFE4F9C22BF4F7961765966C6C75AB947A85966C6CD5F79617E59E453976966C6C86FFFFFFE6F79617779E453987FFFFFFF7F9C22B789E453988F9C22BF8F9C22B799E453989F9C22BF9F9C22B6AF9C22B7AF79617FAF796176BF9C22BFB9E45396CF9C22B7CF79617ECF796177DF79617ED9E45397EF9C22B8EF796179EF79617DE9E4539AF9E4539BF9E4539CF9E4539",
        "Golden Mushroom", "61FFFFFF71FFFFFF81FFFFFF91FFFFFFA1FFFFFFB1F9C22BC1F7961742FFFFFF52FFFFFF62F9C22B72F9C22B82F9C22B92F9C22BA2F9C22BB2F9C22BC2F79617D2F7961733FFFFFF43F9C22B53F9C22B63F9C22B739E4539839E4539939E4539A39E4539B39E4539C39E4539D3F79617E3F7961734FFFFFF44F9C22B54F9C22B64F9C22B749E4539849E4539949E4539A49E4539B49E4539C49E4539D4F79617E4F7961725FFFFFF35FFFFFF45F9C22B55F9C22B659E453975F7961785F79617959E4539A59E4539B5F79617C5F79617D59E4539E5F7961726FFFFFF36F9C22B46F9C22B56F9C22B669E4539769E453986F79617969E4539A69E4539B69E4539C69E4539D69E4539E6F7961727FFFFFF37F9C22B479E4539579E453967F79617779E4539879E4539973E3546A73E3546B73E3546C7F79617D79E4539E7F9C22B28FFFFFF38F9C22B489E4539589E4539689E453978F79617883E3546983E3546A8625565B8625565C89E4539D89E453929F9C22B39F9C22B499E4539599E453969F79617799E4539893E354699625565A9966C6CB9966C6CC99E45392AF9C22B3AF796174A9E45395A9E45396A9E45397AF796178A3E35469A625565AA966C6CBA966C6CCAAB947A3BF796174BF796175BF796176B9E45397B9E45398B9E45399B3E3546AB625565BB966C6CCB966C6CDBAB947AEBAB947A5CF796176CF796177CF79617AC3E3546BC625565CC966C6CDC966C6CEC966C6CFCAB947ABD3E3546CD625565DD625565ED625565FD966C6CCE3E3546DE3E3546EE3E3546",
        "Headsplitter", "70FFFFFF80F7961790E83B3B61FFFFFF71E83B3B81E83B3B52F7961762E83B3B72E83B3B82AE233492AE2334B2F79617C2F7961753F7961763E83B3B73E83B3B83AE233493AE2334B3F79617C3F7961754F7961764E83B3B74AE2334847A3045A462556555E83B3B75AE233495966C6CB5AE2334C5AE2334E5E83B3B86625565A67A3045B6AE2334C6AE2334D6E83B3BE6F796177747334197AE2334A7AE2334B7E83B3BC7E83B3BD7E83B3BE7F79617689E4539A8E83B3BB8E83B3BC8E83B3BD8F7961759CD683D99E83B3BA9F79617B9F79617C9F796174A7A30452BF796173B4733412CE83B3B3CAE2334",
        "Ice Dagger", "E0FFFFFFF0FFFFFFD1FFFFFFE14D9BE6F18FD3FFC28FD3FFD24D65B4E28FD3FFB34D9BE6C34D65B4D38FD3FFB44D9BE6C44D65B4D48FD3FF45FFFFFF55FFFFFF85FFFFFFA54D9BE6B54D65B4C54D9BE636FFFFFF864D9BE6964D65B4A6484A77B64D9BE637C7DCD0774D65B4874D65B497484A77A74D65B4387F708A48FFFFFF58FFFFFF784D65B488484A77984D65B4A84D65B4B84D9BE649C7DCD059C7DCD069C7DCD079FFFFFF89484A7799484A774AC7DCD05AC7DCD06A4D9BE67A9BABB23B4733414B694F625B694F626BC7DCD07B9BABB28B9BABB2BB7F708A2C4733413C966C6C4C966C6C5C4733418C7F708A9C7F708AAC9BABB21D4733412D694F623D4733414D4733411E4D9BE62E473341",
        "Longbow", "1292A98422374E4A32CD683D42CD683D52CD683D13FCA790439E4539539E453963CD683D73CD683D24FCA790747A3045849E453994CD683DA492A98435FCA79095374E4AA5547E64B592A98446F6818156F68181A6374E4AB6547E64C692A98467F68181B7374E4AC7CD683D78F68181C89E453989F68181C97A3045D99E45399AF68181DA9E4539ABF68181DB7A3045EB9E4539BCFCA790EC9E4539CEFCA790EE374E4AFE547E64DFFCA790EF547E64",
        "Mage Coat", "715D78BF815D78BF915D78BFA15D78BF628BA2DE7213245BA213245BB28BA2DE4313245B5313245B63D0D3F5B3D0D3F5C313245B3413245B44446ABE54446ABE6413245B74D0D3F5A4D0D3F5B413245BC4446ABED413245B25446ABE35446ABE45446ABE55446ABE65446ABE75D0D3F5A5D0D3F5B5446ABEC5446ABED5446ABEE5446ABE16446ABE26446ABE36203E924613245B5613245B66446ABE76D0D3F58613245B9613245BA6D0D3F5B6446ABEC613245BD6203E92E6446ABEF6446ABE17446ABE27203E923713245B4713245B5713245B67446ABE77D0D3F58713245B9713245BA7D0D3F5B7446ABEC713245BD713245BE7203E92F7446ABE4813245B5813245B68446ABE78D0D3F58813245B9813245BA8D0D3F5B8446ABEC813245B69446ABE79D0D3F58913245B9913245BA9D0D3F5B9446ABE4A203E925A203E926A446ABE7AD0D3F58A203E929A203E92AAD0D3F5BA446ABECA203E923B203E924B446ABE5B446ABE6B446ABE7BD0D3F58B203E929B203E92ABD0D3F5BB446ABECB446ABEDB203E922CBFCDF53C446ABE4C446ABE5C446ABE6C446ABE7CD0D3F58C203E929C203E92ACD0D3F5BC446ABECC446ABEDC446ABEECD0D3F52DBFCDF53D446ABE4D446ABE5D446ABE6D446ABE7DD0D3F58D203E929D203E92ADD0D3F5BD446ABECD446ABEDD446ABEEDD0D3F53EBFCDF54EBFCDF55E446ABE6E13245B7ED0D3F58E8BA2DE9E8BA2DEAED0D3F5BE13245BCE446ABEDED0D3F55FBFCDF56FBFCDF57FD0D3F5AFD0D3F5BFD0D3F5CFD0D3F5",
        "Magic Tome", "406538885065388831653888416538885165388861FFFFFF716538888165388891653888A1653888B1653888C19639A6D19639A6E1473C6B32653888426538885265388862FFFFFF72F9C22B8265388892653888A2653888B2653888C2653888D2653888E2653888F2473C6B23473C6B3365388843FFFFFF53FFFFFF63FFFFFF73F9C22B83473C6B93653888A3653888B3653888C3653888D3F9C22BE3FFFFFFF3473C6B249639A6349639A644F9C22B54F9C22B64F9C22B74F8932084F9C22B94F9C22BA4653888B4653888C4653888D4653888E4473C6BF4F89320259639A6359639A6459639A65565388865F9C22B75FB6B1D85F8932095F89320A5653888B5653888C5653888D5653888E5473C6BF5FB6B1D269639A6369639A6469639A6569639A666F9C22B76F8932086653888969639A6A69639A6B69639A6C69639A6D69639A6E665388817653888279639A6379639A6479639A6579639A66765388877F89320879639A6979639A6A79639A6B79639A6C79639A6D7653888E7653888189639A6289639A6389639A6489639A6589639A6689639A6789639A6889639A6989639A6A89639A6B89639A6C89639A6D8653888E865388819653888296538883965388849653888599639A6699639A6799639A6899639A6999639A6A9F9C22BB9FFFFFFC9FFFFFFD96538881AFFFFFF2AFFFFFF3AFFFFFF4AFFFFFF5A6538886A6538887A6538888A6538889A653888AA653888BA653888CA653888DAF893201BCEBFD72BCEBFD73BCEBFD74BCEBFD75BFFFFFF6BFFFFFF7BFFFFFF8BFFFFFF9BFFFFFFABFFFFFFBB653888CB653888DBFB6B1DBC653888CC6538881D473C6B2D473C6B3D473C6B4D473C6B5DCEBFD76DCEBFD77DCEBFD78DCEBFD79DCEBFD7ADCEBFD7BD653888CD6538885E473C6B6E473C6B7E473C6B8E473C6B9E473C6BAE653888BE653888CE653888",
        "Nimble Cloak", "618FD3FF718FD3FF818FD3FF918FD3FF424D9BE6524D9BE662484A7772484A7782484A7792484A77A28FD3FFB24D9BE6334D9BE643484A7753484A7763484A77A3484A77B38FD3FFC34D9BE6344D65B4444D9BE6544D9BE6948FD3FFA48FD3FFB44D9BE6C44D65B4454D65B4554D65B4658FD3FF858FD3FF954D9BE6A54D9BE6B54D65B4464D9BE6564D9BE666AB947A76AB947A86625565964D65B4A6484A77374D9BE6474D65B4574D65B4674D9BE6874D9BE6974D65B4A74D65B4B7484A77284D9BE6384D65B4484D9BE6584D9BE668484A77884D9BE6984D65B4A84D65B4B84D65B4C8484A77D8484A77294D65B439484A7749484A7759484A7789484A77994D9BE6A9484A77B94D65B4C94D65B4D9484A77E9484A771A4D65B42A484A773A4D65B48A484A779A4D9BE6AA4D65B4BA484A77CA4D65B4DA4D65B4EA484A771B484A772B4D65B43B484A779B484A77AB4D65B4BB484A77CB4D65B4DB484A77EB4D65B4FB4D65B41C484A772C4D65B43C484A774C484A779C484A77AC4D65B4BC4D65B4CC484A77DC4D65B4EC4D65B4FC484A771D484A772D4D65B43D484A774D484A779D484A77AD4D65B4BD4D65B4CD484A77DD4D65B4ED4D65B4FD484A772E484A773E484A774E484A77AE4D65B4BE4D65B4CE484A77DE484A77EE484A77FE484A773F484A774F484A77AF484A77BF484A77CF484A77DF484A77EF484A77",
        "Ninja Belt", "002F3046102F3046202F3046302F3046402F3046502F3046602F3046702F3046802F3046902F3046A02F3046B02F3046C02F3046D02F3046E02F3046F02F3046G02F3046H02F3046I02F3046624D9BE6724D9BE6824D9BE6924D9BE6A24D9BE6B24D9BE6234D9BE6334D9BE6434D65B4534D65B4634D65B4734D65B4834D65B4934D65B4A34D65B4B34D65B4C34D65B4D34D9BE6E34D9BE6244D9BE6344D65B444484A7754484A77C4484A77D44D65B4E44D9BE6164D9BE6264D65B4E64D65B4F64D9BE6274D65B4E74D65B4784D9BE6884D65B498484A77A84D9BE669484A77B9484A77BB4D9BE64C4D9BE66C4D65B4AC4D65B4CC4D65B43D4D9BE64D4D9BE65D4D65B46D4D65B47D484A77AD4D65B4BD4D65B4CD4D65B4DD484A773E484A774E484A775E484A776E484A77BE484A77CE484A77DE484A77",
        "Philosophers Stone", "30602141407C1D40507C1D40607C1D40707C1D40807C1D40907C1D40A07C1D40B07C1D40C07C1D40D060214121FB6B1D317C1D40417C1D40517C1D40619F173B719F173B819F173B919F173BA19F173BB19F173BC19F173BD17C1D40E1FB6B1D22602141327C1D40429F173B529F173B62CFECFB72CFECFB829F173B929F173BA29F173BB27C1D40C27C1D40D29F173BE260214123602141337C1D40439F173B539F173B63CFECFB73CFECFB839F173B939F173BA39F173BB37C1D40C37C1D40D39F173BE360214124602141347C1D40449F173B549F173B64CFECFB749F173B847C1D40947C1D40A47C1D40B4602141C4602141D47C1D40E451184A15F8932025602141357C1D40459F173B559F173B659F173B757C1D40857C1D40957C1D40A5602141B551184AC551184AD5602141E551184AF5F8932016F8932026602141367C1D40469F173B569F173B669F173B767C1D408660214196602141A651184AB69F173BC69F173BD6602141E651184AF6F8932017F8932027F9C22B377C1D40479F173B579F173B677C1D407760214187F9C22B97F9C22BA751184AB79F173BC79F173BD751184AE7F9C22BF7F8932028F8932038602141487C1D40587C1D40687C1D407860214188F9C22B98F9C22BA8602141B8602141C851184AD851184AE8F8932029FB6B1D39F8932049F8932059F893206960214179F9C22B89FFFFFF99FFFFFFA9F9C22BB951184AC9F89320D9F89320E9FB6B1D3AFB6B1D4AF893205AF893206AF9C22B7AF9C22B8AFFFFFF9AFFFFFFAAF9C22BBAF9C22BCAF89320DAFB6B1D6BF893207BF893208BF9C22B9BF9C22BABF89320BBF893207CFB6B1D8CF893209CF89320ACFB6B1D",
        "Reaper Scythe", "406255655062556560CD683D709E4539803E3546416255655162556561625565717F708A813E354691625565A1625565426255655262556562625565727F708A823E3546A2625565436255655362556563625565737F708A833E3546937F708AB3625565446255655462556564625565747F708A843E3546947F708AA47F708AB4625565C462556545CD683D55CD683D657F708A753E3546853E3546953E3546A57F708AB57F708AC57F708AD562556546CD683D56CD683D669E4539767A3045A63E3546B63E3546C67F708AD67F708AE662556547CD683D57CD683D677A3045C73E3546D77F708AE77F708A38CD683D489E4539589E4539687A3045D83E3546E87F708A39CD683D497A3045597A3045E93E35462ACD683D3A9E45394A7A30455A7A30452BCD683D3B7A30451CCD683D2C9E45393C7A30454C7A30451D7A30452D7A3045",
        "Scimitar", "D2F79617C3F79617D3F79617E3F79617B4E83B3BC4E83B3BD4F79617E4F79617B5AE2334C5E83B3BD5F79617E5F79617A6AE2334B6E83B3BC6E83B3BD6F79617E6F7961797AE2334A7E83B3BB7E83B3BC7F79617D7F7961748E83B3B58E83B3B68E83B3B88AE233498E83B3BA8E83B3BB8F79617C8F7961739E83B3B49F7961759F79617697A304579AE233489E83B3B99F79617A9F796173AE83B3B4AF796175AF796176A7A30457A7A30458AF796173B6255654BAE23345BAE23346BE83B3B7BE83B3B2C6255653C966C6C4C966C6C5C3E35466CAE23347CAE23342D6255653D966C6C4D966C6C5D3E35466DAE23347DAE23341E6255652E966C6C3E3E35464E3E35461F3E35462F3E3546",
        "Shimmering Moon Fragment", "815B5F90915B5F90A15B5F90B196B0C37296B0C38296B0C39296B0C3A296B0C3B296B0C3C296B0C3D296B0C36396B0C373BAD3DA83BAD3DA93BAD3DAA3BAD3DAB3BAD3DAC3BAD3DAD396B0C3E396B0C36496B0C374BAD3DA84FFFFFF94FFFFFFA4FFFFFFB4BAD3DAC4BAD3DAD496B0C3E496B0C36596B0C375BAD3DA85FFFFFF95FFFFFFA5BAD3DAB5BAD3DAC5BAD3DAD596B0C3E55B5F90565B5F906696B0C376BAD3DA86FFFFFF96FFFFFFA6BAD3DAB6BAD3DAC6BAD3DAD696B0C3E65B5F904796B0C35796B0C367BAD3DA77BAD3DA87BAD3DA97BAD3DAA7BAD3DAB796B0C3C796B0C3D796B0C3E75B5F904896B0C35896B0C368BAD3DA78BAD3DA88BAD3DA98BAD3DAA8BAD3DAB896B0C3C896B0C3D896B0C3E85B5F903996B0C34996B0C359BAD3DA69BAD3DA7996B0C38996B0C39996B0C3A996B0C3B996B0C3C996B0C3D95B5F902A96B0C33ABAD3DA4ABAD3DA5AFFFFFF6ABAD3DA7A96B0C38A96B0C39A96B0C3AA96B0C3BA5B5F90CA5B5F902B5B5F903B96B0C34BBAD3DA5BBAD3DA6B96B0C37B96B0C38B96B0C39B96B0C3AB96B0C32C96B0C33CBAD3DA4CBAD3DA5C96B0C36C96B0C37C5B5F908C5B5F903D96B0C34D96B0C35D5B5F906D5B5F90",
        "Solar Cleaver", "002F3046102F3046202F3046302F3046402F3046502F3046602F3046702F3046802F3046902F3046A02F3046B02F3046C02F3046D02F3046E02F3046F02F3046G02F3046H02F3046I02F304672FFFFFF73F9C22B83F7961784F79617949E4539859E453995F9C22BA5F9C22BB5F7961786F9C22B968FD3FFA6FFFFFFB69E4539F6FFFFFF87F9C22B974D65B4A74D9BE6B7F79617C79E4539D7F79617E7F9C22BF7FFFFFF88F79617989E4539A8F79617B89E4539C89E4539D8F79617E89E4539F8FFFFFF89F79617999E4539A9F79617B99E4539C99E4539D9F79617E99E4539F9FFFFFF7A6B3E75AA9E4539BA9E4539CAF79617DAF79617EAF9C22BFAFFFFFF6BEAADEDAB9E4539BBF79617CBF79617DBF9C22BEBFFFFFF3CF796174C6B3E755C6B3E75AC9E4539BC9E4539CCF9C22BDCFFFFFF2D4D65B43D484A774D484A775D9E45399D9E4539ADF9C22BBDF9C22BCDFFFFFF2E8FD3FF3E4D9BE64E4D9BE68EF9C22B9EFFFFFFAEFFFFFFBEF9C22B",
        "Speedy Boots", "60484A77804D9BE6908FD3FFA08FD3FFB04D9BE6C04D9BE6D04D9BE6E04D65B451484A77714D9BE681484A7791484A77A1484A77B1484A77C1484A77D1484A77E1484A77F14D9BE652484A77728FD3FF82484A77E2484A77F28FD3FF53484A77734D65B4834D65B4F34D9BE654484A7774484A77844D65B4944D9BE6A44D65B4B48FD3FFC48FD3FFD44D9BE6E44D65B4F4484A7755484A7765484A77A54D65B4B54D65B4C54D65B4D54D65B4E5484A77F5484A7756484A7766484A77868FD3FF968FD3FFB64D65B4C64D65B4D6484A77E6484A77F6484A7747484A7757484A7767484A77878FD3FF978FD3FFA74D9BE6D74D65B4E7484A77F7484A7728484A7738484A77788FD3FF888FD3FF988FD3FFA84D9BE6B8484A77C8484A77E8484A7719484A7729484A77498FD3FF59484A77698FD3FF798FD3FF898FD3FF994D9BE6A94D9BE6B9484A77C9484A77D94D65B41A484A773A8FD3FF4A8FD3FF5A8FD3FF6A484A777A484A778A4D9BE69A4D9BE6AA484A77BA4D65B4CA4D65B4DA4D65B4EA484A771B484A773B8FD3FF4B8FD3FF5B4D9BE66B4D9BE67B4D9BE68B484A779B484A77AB4D65B4BB4D65B4CB4D65B4DB484A77EB484A771C484A773C8FD3FF4C8FD3FF5C4D9BE66C4D9BE67C4D9BE68C484A779C484A77AC4D65B4BC4D65B4CC4D65B4DC484A77EC484A773D8FD3FF4D4D9BE65D8FD3FF6D484A777D484A778D4D65B49D4D65B4AD484A77BD484A77CD484A77DD484A775E484A776E4D65B47E4D65B48E4D65B49E484A77AE484A77",
        "Stormbringer", "7000000080FFFFFF90FFFFFFA0000000C0000000D0000000E0FFFFFFF0FFFFFFG00000006100000071FFFFFF814D65B491000000B1000000C1FFFFFFD1FFFFFFE14D65B4F1484A77G100000052000000624D9BE6724D65B482000000A2000000B24D9BE6C24D65B4D24D65B4E2484A77F200000043000000534D9BE6634D65B4734D65B4834D65B493000000A3484A77B34D65B4C34D65B4D3484A77E300000044000000544D9BE6644D65B4744D65B4844D65B494000000A4484A77B44D65B4C44D65B4D4484A77E400000035000000454D9BE6554D65B465000000758FD3FF854D65B4954D65B4A54D65B4B5484A77C5484A77D5000000F500000026000000364D9BE6464D65B4560000007600000086000000968FD3FFB6000000C6000000E6000000F64D9BE6G60000001700000027484A77374D65B44700000097000000D7000000F7484A77G700000008000000184D65B4284D65B438000000487A30455800000098000000A88FD3FFE8484A77F8000000090000003900000049000000597A304569000000A9000000D9484A77E90000001A0000002A0000005A0000006A7A30457A0000009A000000BA484A77CA484A77DA0000006B0000007B7A30458B000000AB484A77BB000000CB0000006C0000007C0000009C484A77AC0000005D0000008D484A779D0000005E0000008E0000006F0000007F000000",
        "Sword", "C0F79617D0F79617E0F79617F0E83B3BB1F79617C1AE2334D1AE2334E1AE2334F1E83B3BA2F79617B2AE2334C2AE2334D27A3045E2AE2334F2E83B3BA3F79617B3AE2334C37A3045D3AE2334E3AE2334F3E83B3BA4F79617B4AE2334C47A3045D4AE2334E4AE2334F4E83B3B95F79617A5AE2334B57A3045C5AE2334D5AE2334E5E83B3B86F7961796AE2334A67A3045B6AE2334C6E83B3BD6E83B3B279E453977F7961787AE2334977A3045A7AE2334B7E83B3B287A304538CD683D68CD683D78AE2334887A304598AE2334A8E83B3B297A3045397A3045499E4539599E453969E83B3B797A304589AE233499E83B3B4A7A30455A7A30456ACD683D7AE83B3B8ACD683D3BCD683D4B9E45395B9E45396B7A30457B9E45392CCD683D3C9E45394C9E45395C7A30457C7A30458CCD683D1D7A30452D9E45393D7A30454D7A30457D7A30458D7A30459D9E45391E7A30452E7A3045"
    ]
    loop src.Length // 2 {
        pts := IconPoints(src[A_Index * 2], 0, 0)
        for pt in pts
            pt[1] *= 2, pt[2] *= 2
        m[src[A_Index * 2 - 1]] := pts
    }
    return m
}

ShopIconName(y) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        best := "", bestV := 0, secondV := 0
        for name, pts in SHOP_ICONS() {
            v := 0
            for sx in [0, -1, 1]
                for sy in [0, -1, 1, -2, 2]
                    v := Max(v, IconScore(scr, ox + 390 + sx, oy + y - 14 + sy, pts, 0.5))
            if v > bestV
                secondV := bestV, best := name, bestV := v
            else if v > secondV
                secondV := v
        }
        if bestV >= 0.8 && bestV - secondV >= 0.2 && IndexOf(cfg["shopRank"], best)
            return best
    }
    return ""
}

ShopWanted(name) {
    if name = ""
        return false
    if cfg["shopOff"].Has(name) && cfg["shopOff"][name]
        return false
    if cfg["dmgType"] = "Magic" && IndexOf(SHOP_PHYSICAL(), name)
        return false
    if cfg["dmgType"] = "Physical" && IndexOf(SHOP_MAGIC(), name)
        return false
    return true
}

ShopRowText(y) {
    txt := ""
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt .= " " OCR.FromRect(ox + 424, oy + y - 22, 112, 38, OcrLang(), tf).Text
        }
    }
    return txt
}

ShopMaskText(x, y, w, h) {
    txt := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        k := 4, pad := 6
        pw := (w + 2 * pad) * k, ph := (h + 2 * pad) * k
        pix := Buffer(pw * ph * 4, 0xFF)
        ink := 0
        loop h {
            yy := A_Index - 1
            loop w {
                xx := A_Index - 1
                if ((scr.GetColor(ox + x + xx, oy + y + yy, 0) >> 16) & 0xFF) < 120
                    continue
                ink++
                loop k {
                    base := (((yy + pad) * k + A_Index - 1) * pw + (xx + pad) * k) * 4
                    loop k
                        NumPut("uint", 0xFF000000, pix, base + (A_Index - 1) * 4)
                }
            }
        }
        if ink < 8
            return ""
        bi := Buffer(40, 0)
        NumPut("uint", 40, bi, 0), NumPut("int", pw, bi, 4), NumPut("int", -ph, bi, 8)
        NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
        hbm := DllCall("CreateDIBSection", "ptr", 0, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
        if !hbm
            return ""
        DllCall("RtlMoveMemory", "ptr", bits, "ptr", pix, "uptr", pw * ph * 4)
        try txt := OCR.FromBitmap(hbm, OcrLang()).Text
        DllCall("DeleteObject", "ptr", hbm)
    }
    return Trim(RegExReplace(txt, "\s+", " "))
}

ShopNameText(y) {
    top := 0, bot := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        loop 51 {
            yy := y - 31 + A_Index
            loop 101 {
                col := scr.GetColor(ox + 427 + A_Index, oy + yy, 0)
                if ((col >> 16) & 0xFF) >= 200 && (col & 0xFF) <= 90 {
                    if !top
                        top := yy
                    bot := yy
                    break
                }
            }
        }
    }
    if !top
        return ShopMaskText(424, y - 17, 108, 14)
    return ShopMaskText(424, top - 2, 108, Min(bot - top + 5, 30))
}

ShopRowName(raw, line := "") {
    name := line != "" ? ShopNameGuess(line, false) : ""
    if name = ""
        name := ShopNameGuess(raw " " line)
    return ShopFixShort(name, raw " " line)
}

ShopNameGuess(raw, useEffect := true) {
    name := FuzzyPick(raw, cfg["shopRank"])
    low := StrLower(raw)
    if name = "" {
        for kw, full in Map("philos", "Philosophers Stone", "celest", "Celestial Blade", "shimmer", "Shimmering Moon Fragment",
            "archmage", "Archmage's Hat", "stormbr", "Stormbringer", "headspl", "Headsplitter", "riches", "Mask of Riches",
            "reaper", "Reaper Scythe", "scyth", "Reaper Scythe", "solar", "Solar Cleaver", "glacial", "Glacial Axe",
            "mushroom", "Golden Mushroom", "genie", "Genie Lamp", "tome", "Magic Tome", "maul", "Aures Maul",
            "longb", "Longbow", "iongb", "Longbow", "ringer", "Stormbringer", "sopher", "Philosophers Stone",
            "stone", "Philosophers Stone")
            if InStr(low, kw) && IndexOf(cfg["shopRank"], full) {
                name := full
                break
            }
    }
    if name = "" {
        sq := RegExReplace(low, "[^a-z0-9%]")
        for re, full in Map("g[o0][il1]?d[ae]nf", "Golden Fishhook", "g[o0][il1]?d[ae]n[mn]u", "Golden Mushroom",
            "g[il1]ac[il1]", "Glacial Axe", "da[gvq][gvoa][eo]r", "Dagger", "[rq][eo]{0,2}a?p[ae]r", "Reaper Scythe",
            "[sg]c[il1][mn][il1]", "Scimitar", "ph[il1]{1,3}[o0][s5]|[o0][s5][o0]ph", "Philosophers Stone")
            if RegExMatch(sq, re) && IndexOf(cfg["shopRank"], full) {
                name := full
                break
            }
        if name = "" && RegExMatch(low, "\bha[tf+](?![a-z])") && IndexOf(cfg["shopRank"], "Archmage's Hat")
            name := "Archmage's Hat"
        if name = "" && RegExMatch(low, "^\W*magic\b") && IndexOf(cfg["shopRank"], "Magic Tome")
            name := "Magic Tome"
        if name = "" && RegExMatch(low, "\bto[mn][ae]\b") && IndexOf(cfg["shopRank"], "Magic Tome")
            name := "Magic Tome"
        else if name = "" && RegExMatch(low, "\bc[o0]a\s?[ft+](?![a-z])") && IndexOf(cfg["shopRank"], "Mage Coat")
            name := "Mage Coat"
    }
    if name = "" && (RegExMatch(low, "(?:^|[^a-z])[sg5f][uvwn]{1,2}[o0]?\s?r\s?d\b") || RegExMatch(low, "^\W*rd\b.*a[tf+]{2}ac"))
        && IndexOf(cfg["shopRank"], "Sword")
        name := "Sword"
    if name = "" {
        if RegExMatch(low, "\belf\b")
            name := "Elf Bow"
        else if RegExMatch(low, "\b[hm]a[gq][eo]\s*[ce][o0]")
            name := "Mage Coat"
        else if useEffect && RegExMatch(low, "[rgl]an[gq]e")
            name := RegExMatch(low, "5\s*0\s*%") ? "Elf Bow" : "Bow"
        if name != "" && !IndexOf(cfg["shopRank"], name)
            name := ""
    }
    if name = "Axe" && RegExMatch(low, "[mh]a[gq][il1]?[ce]?\s*da|magic") && !RegExMatch(low, "cr[il1]|er[il1]\+")
        name := ""
    if InStr(low, "torw") && IndexOf(cfg["shopRank"], "Magic Tome")
        name := "Magic Tome"
    if name = "" && useEffect
        name := ShopByEffect(low)
    return name
}

ShopFixShort(name, raw) {
    if name = "Fish Hook" && RegExMatch(raw, "4\s*0\s*%")
        name := "Golden Fishhook"
    else if name = "Bow" && RegExMatch(raw, "5\s*0\s*%")
        name := "Elf Bow"
    else if name = "Dagger" && RegExMatch(raw, "i)\b[il1]ce\b|2\s*0\s*%|speed")
        name := "Ice Dagger"
    else if name = "Ice Dagger" && RegExMatch(raw, "1\s*5\s*%|attack") && !RegExMatch(raw, "i)\b[il1]ce\b")
        name := "Dagger"
    else if name = "Axe" && RegExMatch(raw, "i)g[il1]ac|slow|speed|3\s*0\s*%")
        name := "Glacial Axe"
    else if name = "Glacial Axe" && RegExMatch(raw, "i)crit") && !RegExMatch(raw, "i)g[il1]ac")
        name := "Axe"
    return name
}

ShopByEffect(low) {
    for kw, full in Map("cloak", "Nimble Cloak", "ninja", "Ninja Belt", "eeper", "Reaper Scythe", "eaper", "Reaper Scythe",
        "golden roo", "Golden Mushroom",
        "peedv", "Speedy Boots", "peedy", "Speedy Boots", "boots", "Speedy Boots", "eoo+s", "Speedy Boots")
        if InStr(low, kw)
            return IndexOf(cfg["shopRank"], full) ? full : ""
    pct := ShopPct(low)
    for g in [["c[o0]{2}[l1i]\s*d[o0]", Map(7, "Nimble Cloak", 12, "Ninja Belt", 20, "Speedy Boots", 50, "Stormbringer")],
        ["(cr[il1]|er[il1])[t+*]?\W{0,2}\s*c?ha[nr]", Map(50, "Axe", 100, "Solar Cleaver")],
        ["(?:[mh]a[gq][il1]?[ce]?|ha[o0][il1][ce])\b.{0,12}da[trm]|magic", Map(50, "Mage Coat", 100, "Magic Tome", 250, "Archmage's Hat")],
        ["en[eo]r[•mnu]", Map(20, "Ice Dagger", 30, "Glacial Axe")],
        ["a[tf+]{2}ac?[khw]", Map(15, "Dagger", 30, "Sword", 75, "Scimitar")],
        ["\bl[uv]ck\b", Map(40, "Golden Fishhook", -1, "Fish Hook", -2, "Genie Lamp")],
        ["[rgl]an[gq]e", Map(20, "Bow", 30, "Longbow", 50, "Elf Bow")]] {
        if !RegExMatch(low, g[1])
            continue
        if !g[2].Has(pct) && pct >= 400 && g[2].Has(pct - 400)
            pct -= 400
        if g[2].Has(pct)
            return IndexOf(cfg["shopRank"], g[2][pct]) ? g[2][pct] : ""
        worst := "", at := 0
        for , full in g[2] {
            if !ShopWanted(full)
                return ""
            if (i := IndexOf(cfg["shopRank"], full)) > at
                worst := full, at := i
        }
        return worst
    }
    return ""
}

ShopPct(low) {
    for re in ["([\dso]{1,3})\s*%", "(?<![a-z])([\dso]{1,3})x(?![a-z])"]
        if RegExMatch(low, re, &m) && RegExMatch(m[1], "\d|^so$|^s[o0]{2}$")
            return Integer(StrReplace(StrReplace(m[1], "s", "5"), "o", "0"))
    return 0
}

ReadShopRows() {
    rows := []
    Snap()
    for y in [225, 280, 335] {
        if (icon := ShopIconName(y)) != "" {
            rows.Push({y: y, name: icon, raw: "", line: "", icon: true})
            continue
        }
        line := ShopNameText(y)
        raw := ShopRowText(y)
        name := ShopRowName(raw, line)
        if name = "" {
            Wait(250)
            Snap()
            line2 := ShopNameText(y)
            raw2 := ShopRowText(y)
            if line2 != "" && line2 != line
                line := Trim(line " " line2)
            if Trim(raw2) != "" && raw2 != raw
                raw := Trim(raw) = "" ? raw2 : raw " " raw2
            name := ShopRowName(raw, line)
        }
        rows.Push({y: y, name: name, raw: raw, line: line, icon: false})
    }
    return rows
}

ShopByText() {
    if !ContinueGreen(&cx, &cy)
        return false
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + 190, oy + 170, 150, 45, OcrLang(), {scale: 2, grayscale: true}).Text
        return RegExMatch(Trim(t), "i)^\W*SH[O0Q]P\W*$")
    }
    return false
}

HandleShop() {
    Step("shop")
    Wait(700)
    ShopShot()
    if !cfg["buyShop"] {
        AddLog("Shop: skipping (buying is off)")
    } else {
        rows := ReadShopRows()
        named := 0, shopRead := ""
        for r in rows {
            named += r.name != "" ? 1 : 0
            shopRead .= (shopRead = "" ? "" : "  |  ") (r.name != "" ? r.name : "?") (r.icon ? " (icon)" : " (name: " SubStr(r.line, 1, 32)
                . " / read: " SubStr(Trim(RegExReplace(r.raw, "\s+", " ")), 1, 30) ")")
        }
        AddLog("Shop rows: " shopRead)
        SaveDebugShot("shop_seen")
        if !named {
            AddLog("Shop: couldn't read the items, skipping")
            SaveDebugShot("shop")
        } else {
            tried := Map(), picked := "", skipped := ""
            loop 3 {
                if A_Index > 1
                    rows := ReadShopRows()
                pick := 0
                for r in rows {
                    if tried.Has(r.name)
                        continue
                    if !ShopWanted(r.name) {
                        if r.name != "" && !InStr(", " skipped ", ", ", " r.name ", ")
                            skipped .= (skipped = "" ? "" : ", ") r.name
                        continue
                    }
                    rank := IndexOf(cfg["shopRank"], r.name) || 500
                    if !pick || rank < pick.rank || (rank = pick.rank && r.y > pick.y)
                        pick := {y: r.y, name: r.name, rank: rank}
                }
                if !pick
                    break
                tried[pick.name] := true
                Clk(560, pick.y), Wait(900)
                picked .= (picked = "" ? "" : ", ") pick.name
            }
            AddLog("Shop: " (picked != "" ? "picked " picked : "nothing on your list") (skipped != "" ? ". Skipped " skipped : ""))
        }
    }
    Clk(485, 410)
    ClickDungeonContinue()
    WaitFor(() => !Det("Shop"), 1500)
}

FuzzyPick(txt, names) {
    words := []
    for w in StrSplit(Trim(RegExReplace(StrLower(txt), "[^a-z]+", " ")), " ")
        if w != ""
            words.Push(w)
    if !words.Length
        return ""
    toks := []
    for i, w in words {
        glued := ""
        loop 3 {
            k := i + A_Index - 1
            if k > words.Length
                break
            glued .= words[k]
            toks.Push({txt: FoldOcr(glued), first: i, last: k})
        }
    }
    bestName := "", best := 9, second := 9, bestLen := 0
    for name in names {
        nws := []
        for w in StrSplit(Trim(RegExReplace(StrLower(name), "[^a-z]+", " ")), " ")
            if w != ""
                nws.Push(FoldOcr(w))
        whole := ""
        for nw in nws
            whole .= nw
        if whole = ""
            continue
        total := 0, pos := 0, ok := true
        for nw in nws {
            low := 9, lowEnd := 0, slack := Max(1, StrLen(nw) // 3)
            for tk in toks {
                if tk.first <= pos || Abs(StrLen(tk.txt) - StrLen(nw)) > slack
                    continue
                cost := Levenshtein(tk.txt, nw) / StrLen(nw)
                if cost < low
                    low := cost, lowEnd := tk.last
            }
            if low > (StrLen(nw) <= 3 ? 0 : 0.34) {
                ok := false
                break
            }
            total += low * StrLen(nw), pos := lowEnd
        }
        slack := Max(1, StrLen(whole) // 3)
        for tk in toks {
            if Abs(StrLen(tk.txt) - StrLen(whole)) > slack
                continue
            cost := Levenshtein(tk.txt, whole) / StrLen(whole)
            if cost <= 0.25 && (!ok || cost * StrLen(whole) < total)
                ok := true, total := cost * StrLen(whole)
        }
        if !ok
            continue
        score := total / StrLen(whole)
        if score < best || (score = best && StrLen(whole) > bestLen)
            second := (score < best ? best : second), best := score, bestName := name, bestLen := StrLen(whole)
        else if score < second
            second := score
    }
    if bestName != "" && best > 0 && second - best < 0.08
        return ""
    return bestName
}

HandleShrine() {
    static kinds := 0
    if !IsObject(kinds)
        kinds := Map("Armor", CurseOfArmor, "Burst", CurseOfBurst, "Chaos", CurseOfChaos,
            "Frenzy", CurseOfFrenzy, "Vamparism", CurseOfVamparism)
    Step("shrine")
    Wait(300)
    kind := ""
    for name, pat in kinds {
        if Seen(327, 320, 506, 484, pat, 0.1) {
            kind := name
            break
        }
    }
    if kind = ""
        kind := ShrineKindFromText()
    deny := cfg["denyAllShrines"]
        || (kind = "" && cfg["denyUnknownShrine"])
        || (kind != "" && cfg["denyShrine"].Has(kind) && cfg["denyShrine"][kind])
    label := kind = "" ? "unknown shrine" : "shrine of " kind
    AddLog((deny ? "Denied " : "Accepted ") label)
    if !ClickShrineButton(deny) {
        AddLog("Couldn't find the " (deny ? "Deny" : "Accept") " button on the shrine")
        SaveDebugShot("shrine")
        Wait(1000)
        return
    }
    WaitFor(ShrineGone, 1500, 250)
}

ChestsHook() {
    static hookTick := 0
    if A_TickCount - hookTick > 60000 || !hookTick {
        hookTick := A_TickCount
        shot := A_ScriptDir "\Logs\chests.png"
        img := CaptureGamePng(shot) ? shot : ""
        desc := "**" curMap "**" (IsInteger(curDepth) ? "   Room " curDepth " of " dungeonTotal : "")
        SendWebhook("Opening chests", desc, 0xA855F7, "", img, false)
        if (u := ChestHookUrl()) != "" && !IndexOf(WebhookUrls(), u)
            SendWebhookTo(u, "Opening chests", desc, 0xA855F7, "", img, false)
    }
}

HandleChests() {
    global bossDone, chestsDone, chestLost
    if !bossDone && IsInteger(curDepth) && Integer(curDepth) >= dungeonTotal {
        bossDone := true
        AddLog("That was the last room (depth " curDepth "), opening the saved chests")
    }
    if !(bossDone || !cfg["saveChests"]) {
        AddLog("Saving chests for after the boss")
        ClickDungeonContinue()
        WaitFor(() => !ChestUp() || LeavePopupUp(), 1500)
        return
    }
    Step("opening chests")
    ChestsHook()
    chestLost := false
    n := OpenChestSlot(565, 260) + OpenChestSlot(565, 320)
    stat.chests += n
    UpdateStats()
    AddLog("Opened " n " chest" (n = 1 ? "" : "s"))
    if chestLost && !ChestUp() {
        AddLog("The chest screen didn't come back. Going on with the rest when it's open again")
        return
    }
    chestsDone := true
    ClickDungeonContinue()
    WaitFor(() => !ChestUp() || LeavePopupUp(), 1500)
}

OpenChestSlot(x, y) {
    opened := 0
    loop chestLost ? 0 : 30 {
        if A_Index > 1 && !WaitFor(ChestUp, 2500)
            break
        Clk(x, y)
        if !WaitFor(() => !ChestUp(), 1500)
            break
        back := CollectRewards()
        opened++
        if !back
            break
    }
    return opened
}

global chestLoot := Map()
global lostRooms := Map(), lastRoomI := 0
global dungeonLoot := Map()

ReadRewardText() {
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        txt := ""
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 180, oy + 330, 440, 190, OcrLang(), tf).Text
        }
        if IsObject(r := ParseReward(txt))
            return r
    }
    return ""
}

ParseReward(txt) {
    static rarities := "i)^\W*([s5]ecr[e3]t|myth[il1]c|legendary|ep[il1]c|rare|uncommon|common|exclusive|celestial|divine)\b"
    if Trim(txt) = ""
        return ""
    lines := []
    for ln in StrSplit(txt, "`n", "`r")
        if Trim(ln) != ""
            lines.Push(Trim(ln))
    rarity := "", at := 0
    for i, ln in lines
        if RegExMatch(ln, rarities, &rm) {
            rarity := StrTitle(RegExReplace(RegExReplace(RegExReplace(rm[1], "^5", "s"), "3", "e"), "[1l](?=c)", "i")), at := i
            break
        }
    if RegExMatch(txt, "i)([A-Za-z][A-Za-z' ]*?(?:\s*\(\s*[A-Za-z][A-Za-z ]*\))?)\s*\(\s*[x×]\s*(\d[\d,. ]*)\)", &m) {
        name := RewardName(m[1]), n := RegExReplace(m[2], "\D")
        if name != "" && n != "" && Integer(n) > 0
            return {name: name, n: Integer(n), rarity: rarity}
    }
    if at > 1 {
        name := Trim(RegExReplace(lines[at - 1], "[^A-Za-z0-9'(),. ]"))
        n := 1
        if RegExMatch(name, "i)^(.*?)\s*\(?\s*[x×]\s*(\d[\d,.]*)\s*\)?\s*$", &mm) && Trim(mm[1]) != ""
            name := RewardName(mm[1]), n := Integer(RegExReplace(mm[2], "\D"))
        if StrLen(name) >= 3 && !InStr(name, "click") && n > 0
            return {name: name, n: n, rarity: rarity}
    }
    if !at {
        for i, ln in lines {
            if !RegExMatch(ln, "i)click\s*anywhere")
                continue
            j := i - 1
            if j >= 1 && StrLen(NormName(lines[j])) < 6 && j > 1
                j--
            if j < 1
                break
            name := Trim(RegExReplace(lines[j], "[^A-Za-z0-9'(),. ]"))
            item := false
            for k in ChestItems()
                item := item || RewardName(name) = k
            if StrLen(NormName(name)) >= 6 && !item
                return {name: name, n: 1, rarity: "Secret"}
            break
        }
    }
    return ""
}

ChestItems() => ["Star Remnant (Limited)", "Perfect Stat Cube", "Trait Crystal", "Cursed Token", "Stat Cube", "Gems", "Lotus Token"]

RewardName(raw) {
    known := ChestItems()
    flat := NormName(raw)
    if flat = ""
        return ""
    for k in known {
        kf := NormName(k)
        tail := StrLen(flat) > StrLen(kf) ? SubStr(flat, -StrLen(kf)) : flat
        if Levenshtein(tail, kf) / StrLen(kf) <= 0.25
            return k
    }
    if InStr(flat, "limited")
        return "Star Remnant (Limited)"
    words := StrSplit(Trim(RegExReplace(raw, "[^A-Za-z0-9'() ]+", " ")), " ")
    clean := ""
    loop Min(3, words.Length)
        clean := Trim(words[words.Length - A_Index + 1] " " clean)
    return StrLen(NormName(clean)) >= 5 ? clean : ""
}

ReadChestReward(ms := 2500) {
    t0 := A_TickCount
    loop {
        if IsObject(r := ReadRewardText())
            return r
        if A_TickCount - t0 > ms
            return ""
        Wait(200)
    }
}

CollectRewards() {
    if ChestCode()
        return ChestCollect()
    last := ReadChestReward(2500)
    if !IsObject(last)
        return ClaimReward()
    AddLoot(last)
    loop 6 {
        ClickAway()
        t0 := A_TickCount, gone := 0
        loop {
            Wait(150)
            Stale()
            if ChestBack()
                return true
            if !ndOpening && Det("EndScreen")
                return ClaimReward()
            r := ReadRewardText()
            if !IsObject(r) {
                if !gone
                    gone := A_TickCount
            } else if r.name != last.name || r.n != last.n || (gone && A_TickCount - gone >= 600) {
                AddLoot(r), last := r
                break
            } else
                gone := 0
            if A_TickCount - t0 > 3000
                break
        }
    }
    return ClaimReward()
}

AddLoot(r) {
    global chestLoot
    key := r.name, norm := NormName(r.name)
    for k in chestLoot
        if NormName(k) = norm || Levenshtein(NormName(k), norm) <= 2 {
            key := k
            break
        }
    chestLoot[key] := chestLoot.Get(key, 0) + r.n
    dungeonLoot[key] := dungeonLoot.Get(key, 0) + r.n
    if InStr(key, "Star Remnant")
        AllTimeRemnants(r.n)
    AddLog("Chest: " key " x" r.n (r.rarity != "" ? "  (" r.rarity ")" : ""))
    if r.rarity = "Secret" && r.n = 1 {
        AddLog("*** SECRET UNIT: " key " ***")
        SaveDebugShot("secret_unit")
        Notify("Secret unit: " key "!")
        SendWebhook("Secret unit!", "**" key "** dropped from a chest", 0xF59E0B)
    }
    LootChanged()
}

AllTimeRemnants(add := 0) {
    static n := -1
    file := A_ScriptDir "\Settings\totals.ini"
    if n < 0 {
        v := IniRead(file, "AllTime", "StarRemnants", "")
        if IsInteger(v)
            n := Integer(v)
        else {
            n := 0
            try {
                loop read A_ScriptDir "\Logs\log.txt"
                    if RegExMatch(A_LoopReadLine, "Chest: Star Remnant[^x]*x(\d+)", &m)
                        n += Integer(m[1])
            }
            try IniWrite n, file, "AllTime", "StarRemnants"
            if n > 0
                AddLog("All-time Star Remnants: started from the " n " already in the log")
        }
    }
    if add > 0 {
        n += add
        try IniWrite n, file, "AllTime", "StarRemnants"
        catch as e
            AddLog("Couldn't save the all-time Star Remnants: " e.Message)
    }
    return n
}

LootText(loot) {
    if !loot.Count
        return "Nothing from chests"
    out := ""
    for e in LootList(loot) {
        part := e[1] " x" RegExReplace(e[2], "\G\d+?(?=(\d{3})+$)", "$0,")
        if StrLen(out) + StrLen(part) > 1000
            return out " · ..."
        out .= (out = "" ? "" : " · ") part
    }
    return out
}

LootList(loot := "") {
    if !IsObject(loot)
        loot := chestLoot
    out := []
    for name, n in loot {
        i := out.Length + 1
        while i > 1 && out[i - 1][2] < n
            i--
        out.InsertAt(i, [name, n])
    }
    return out
}

ClaimReward() {
    global chestLost
    loop 8 {
        ClickAway()
        if WaitFor(ChestBack, 700, 100)
            return true
        if A_Index >= 2 && ChestReopen()
            return true
    }
    chestLost := true
    SaveDebugShot("chest_lost")
    return false
}

ContinueGreen(&bx, &by) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        n := 0, sx := 0, sy := 0, y := 370
        while y <= 450 {
            x := 360
            while x <= 600 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if g >= 150 && r <= 70 && b <= 70
                    n++, sx += x, sy += y
                x += 5
            }
            y += 4
        }
        if n >= 80 {
            bx := Round(sx / n), by := Round(sy / n)
            return true
        }
    }
    return false
}
ChestScreenUp() => ContinueGreen(&cx, &cy) && OcrFindWord(120, 160, 320, 70, "i)chest", &wx, &wy)
ChestUp() => Det("Chest") || ChestScreenUp()

ClickDungeonContinue() {
    t0 := A_TickCount, clicked := false
    loop {
        if A_TickCount - t0 > 30000 || LeavePopupUp()
            break
        if Det("DungeonContinue", &fx, &fy) {
            Clk(fx - 3, fy - 35)
            WaitFor(() => !Det("DungeonContinue") || LeavePopupUp(), 1000)
        } else if ContinueGreen(&cx, &cy) || OcrFindWord(200, 260, 420, 280, "i)^c[o0]nt[il1|]nue", &cx, &cy) {
            Clk(cx, cy), clicked := true
            WaitFor(() => !ChestUp() || LeavePopupUp(), 1500)
        } else {
            if !clicked && A_TickCount - t0 < 1500 && ChestUp() {
                Wait(300)
                continue
            }
            if ChestUp()
                SaveDebugShot("chest_continue")
            break
        }
    }
}

LeavePopupUp() => Det("FinishDungeon") || Det("FinishText") || Det("FinishButton") || LeaveByLook()

LeaveByLook() {
    static lastShot := -1, was := false
    Fresh()
    if snapTick = lastShot
        return was
    was := FindLeaveButtons(&fx, &fy, &cx, &cy)
        && OcrFindWord(Max(0, fx - 100), Max(0, fy - 115), cx - fx + 200, 60, "i)^l[e3]av", &lx, &ly)
    lastShot := snapTick
    return was
}

FindLeaveButtons(&fx, &fy, &cx, &cy) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        gX := [], cX := [], ys := []
        py := 250
        while py <= 450 {
            runs := [], was := "", runFrom := 0, px := 150
            while px <= 702 {
                kind := ""
                if px <= 700 {
                    col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    kind := g > 160 && g > r + 40 && b < 120 ? "g" : r > 190 && g < 150 && b < 100 && r - g >= 80 ? "o" : ""
                }
                if kind !== was {
                    if was != "" {
                        if runs.Length && runs[runs.Length][1] == was && runFrom - runs[runs.Length][3] <= 24
                            runs[runs.Length][3] := px - 2
                        else
                            runs.Push([was, runFrom, px - 2])
                    }
                    was := kind, runFrom := px
                }
                px += 2
            }
            for i, gr in runs {
                if gr[1] !== "g" || gr[3] - gr[2] < 60
                    continue
                j := i + 1
                while j <= runs.Length {
                    orr := runs[j]
                    if orr[2] - gr[3] > 40
                        break
                    if orr[1] == "o" && orr[3] - orr[2] >= 60 {
                        gX.Push((gr[2] + gr[3]) // 2), cX.Push((orr[2] + orr[3]) // 2), ys.Push(py)
                        break
                    }
                    j++
                }
            }
            py += 3
        }
        keepG := [], keepC := [], keepY := []
        for i, y in ys
            if y - ys[1] <= 40
                keepG.Push(gX[i]), keepC.Push(cX[i]), keepY.Push(y)
        gX := keepG, cX := keepC, ys := keepY
        if ys.Length < 2
            return false
        fx := MiddleOf(gX), cx := MiddleOf(cX), fy := MiddleOf(ys), cy := fy
        greenAt(y) => (col := scr.GetColor(ox + fx - 50, oy + y, 0) & 0xFFFFFF,
            g := (col >> 8) & 0xFF, g > 90 && g > ((col >> 16) & 0xFF) + 30 && g > (col & 0xFF) + 30)
        top := fy, bot := fy
        while top > fy - 30 && greenAt(top - 1)
            top--
        while bot < fy + 40 && greenAt(bot + 1)
            bot++
        if bot - top >= 12
            fy := (top + bot) // 2, cy := fy
        return true
    }
    return false
}

AnswerLeave(finish) {
    loop 4 {
        if !LeavePopupUp()
            return true
        if FindLeaveButtons(&fx, &fy, &cx, &cy) {
            if finish
                Clk(fx, fy)
            else
                Clk(cx, cy)
        } else if finish && Det("FinishButton", &bx, &by)
            Clk(bx - 3, by - 35)
        else if finish
            Clk(298, 345)
        else
            Clk(459, 345)
        if WaitFor(() => !LeavePopupUp(), 1500)
            return true
    }
    SaveDebugShot(finish ? "leave_finish" : "leave_cancel")
    return false
}

HandleDungeonPopups() {
    global bossDone, chestsDone
    static cleared := Map(), cancels := 0, firstCancel := 0
    if LeavePopupUp() {
        if cfg["saveChests"] && !chestsDone {
            if A_TickCount - firstCancel > 180000
                cancels := 0, firstCancel := A_TickCount
            if ++cancels <= 3 {
                AddLog("Last room: opening the saved chests before leaving")
                bossDone := true
                AnswerLeave(false)
                WaitFor(() => Det("Chest"), 2500)
                return true
            }
            AddLog("Couldn't get back to the chests, finishing the dungeon")
        }
        Step("finishing the dungeon")
        AnswerLeave(true)
        Wait(1500)
        if A_TickCount - cleared.Get(RBX, -120001) > 120000 {
            stat.dungeons++
            UpdateStats()
            AddLog("Dungeon cleared!")
            SendWebhook("Dungeon cleared", Summary(), 0x22C55E,
                [["Rewards this dungeon", LootText(dungeonLoot)], ["Since Start", LootText(chestLoot)]])
            global dungeonLoot := Map(), lostRooms := Map(), lastRoomI := 0
        }
        cleared[RBX] := A_TickCount, cancels := 0
        chestsDone := false, bossDone := false
        if !Det("EndScreen")
            Clk(666, 145)
        WaitFor(() => Det("EndScreen") || Det("Lobby") || EndButtonsSeen(true), 3000)
        BackToLobby()
        return true
    }
    if Det("DungeonDeath") {
        static deaths := 0, deathFirst := 0
        if A_TickCount - deathFirst > 90000
            deaths := 0, deathFirst := A_TickCount
        if ++deaths = 1
            AddLog("Out of lives in this dungeon, starting a new one")
        if !Det("Lobby") && (EndButtonsSeen(true) || InStageWorld()) {
            if WaitDet("RedX", 800)
                ClickDet("RedX", -3, -35)
            Wait(500)
            Stale()
            if BackToLobby() {
                bossDone := false, chestsDone := false
                deaths := 0
                return true
            }
        }
        if Det("DeathContinue")
            ClickDet("DeathContinue", 0, -30)
        else if OcrFindWord(120, 300, 560, 180, "i)^(continue|new|start|retry|ok)", &bx, &by)
            Clk(bx, by)
        else
            Clk(396, 383)
        bossDone := false, chestsDone := false
        if WaitFor(() => !Det("DungeonDeath"), 4000, 250) {
            if WaitDet("RedX", 1500)
                ClickDet("RedX", -3, -35)
            Wait(500)
            return true
        }
        if deaths >= 3 {
            AddLog("The out-of-lives screen won't go away, rejoining Roblox to get back to the lobby")
            SaveDebugShot("out_of_lives")
            deaths := 0
            RejoinToLobby()
        }
        return true
    }
    return false
}

LoadStage(knownMap := "", knownDepth := "", lenient := false, fromRoom := false) {
    global curMap, curDepth, mapHow, stageActive
    stageActive := false
    Step("loading the map")
    global wdRoundAt := WdNow()
    global prevDepth := curDepth
    if NightmareMode()
        knownMap := STADIUM_MAP()
    curMap := knownMap != "" ? knownMap : "Unknown", curDepth := SaneDepth(knownDepth)
    UpdateMapLabel()
    if knownMap != ""
        AddLog("Map: " knownMap (knownDepth != "" ? ", depth " knownDepth : "") (NightmareMode() ? "  (Nightmare mode)" : fromRoom ? "  (from the room panel)" : "  (from the stage picked)"))
    ld := {checked: knownMap = "" || NightmareMode(), t0: A_TickCount, shot: false, lenient: lenient, fromRoom: fromRoom}
    if MultiSoloLoad(ld)
        return
    if LoadWait(ld) = "loaded"
        LoadDone()
}

LoadWait(ld, stopAt := 0) {
    global curMap, mapHow
    loop {
        Snap()
        if curMap = "Unknown" || !ld.checked {
            name := MatchLoadingScreen()
            if name = "" && curMap = "Unknown"
                name := MapFromBanner(), mapHow := "map banner"
            if name != "" && curMap = "Unknown" {
                curMap := name
                AddLog("Map: " name (curDepth != "" ? ", depth " curDepth : "") "  (" mapHow ", " Round((A_TickCount - ld.t0) / 1000, 1) "s)")
                UpdateMapLabel()
            } else if name != "" && mapHow != "scenery picture" {
                ld.checked := true
                if name != curMap {
                    AddLog("The room panel said " curMap ", the loading screen says " name ". Going with " name)
                    curMap := name
                    UpdateMapLabel()
                }
            }
        }
        enterUp := ld.fromRoom && Det("Enter")
        roomsUp := ld.fromRoom && !enterUp && IsLoaded() && ScanRooms().Length
        if (IsLoaded() && !enterUp && !roomsUp) || (ld.lenient && InStageWorld())
            return "loaded"
        if A_TickCount - ld.t0 > 6000 && (enterUp || roomsUp || SpecialScreen() || ScanRooms().Length || Det("FinishDungeon")) {
            if !ld.HasOwnProp("backAt") || !ld.backAt
                ld.backAt := A_TickCount
        } else
            ld.backAt := 0
        if ld.backAt && A_TickCount - ld.backAt >= 1500 {
            if enterUp
                AddLog("The room's Enter button is still there (it didn't go in): picking the room again")
            else if roomsUp
                AddLog("The room didn't load (the game couldn't teleport you yet): picking the room again")
            return ""
        }
        if A_TickCount - ld.t0 > 30000 && !ld.shot {
            ld.shot := true
            AddLog("Still waiting for the stage after 30s. Send Logs\load_wait_....bmp in Discord if it stays like this")
            SaveDebugShot("load_wait")
        }
        if A_TickCount - ld.t0 > 120000 {
            AddLog("The map took over 2 minutes to load")
            return ""
        }
        if CheckConnection()
            return ""
        if stopAt && A_TickCount >= stopAt
            return "wait"
        Wait(150)
    }
}

LoadDone() {
    NdMapGuess()
    if curMap = "Unknown" && !FoolMode() {
        said := Trim(RegExReplace(lastMapRaw, "\s+", " "))
        AddLog("Couldn't tell which map this is, using the auto pattern" (said != "" ? ". Last text read: " SubStr(said, 1, 80) : ""))
        SaveDebugShot("map_unknown")
    }
    if !cfg["useBuild"] && cfg["build"].Length {
        static buildTold := false
        if !buildTold
            buildTold := true, AddLog("Your build order has " cfg["build"].Length " steps but it's switched off (Units page), so your old unit slots are used")
    }
    PlayStage()
}

MatchLoadingScreen() {
    global mapHow
    if FoolMode() && cfg.Has("foolMatch") && cfg["foolMatch"]
        return ""
    name := MapFromLoadingText(), mapHow := "loading screen text"
    if name != ""
        return name
    if FoolMode()
        return ""
    name := MapFromNamePics(), mapHow := "map name picture"
    if name != ""
        return name
    mapHow := "scenery picture"
    Snap()
    static strong := "|aircraft|antkingdom3|antkingdomraid|assassinpark|dungeonthrone2|fabledkingdom|magichill3|magichills2|magictown|planetgreenie|rainvillage2|sacredplanet|spacecenter2|spirittown2|virtualdungeon2|"
    static detailed := "|aircraft|antkingdomraid|dungeonthrone2|fabledkingdom|magichill3|magichills2|planetgreenie|rainvillage2|sacredplanet|spacecenter2|spirittown2|virtualdungeon2|"
    static lists := 0, sharp := 0
    if !IsObject(lists) {
        lists := Map(), sharp := Map()
        for name, files in LoadingScreens() {
            paths := [], good := []
            for f in files {
                if !InStr(strong, "|" f "|") || !FileExist("Images\loading_screens\" f ".png")
                    continue
                paths.Push("Images\loading_screens\" f ".png")
                if InStr(detailed, "|" f "|")
                    good.Push("Images\loading_screens\" f ".png")
            }
            if paths.Length
                lists[name] := paths
            if good.Length
                sharp[name] := good
        }
    }
    for name, paths in lists
        if ImgFind(paths, 0, 0, 800, 600, &ix, &iy)
            return name
    found := ""
    for name, paths in sharp {
        if ImgFind(paths, 0, 0, 800, 600, &ix, &iy, 20, 0.04) {
            if found != ""
                return ""
            found := name
        }
    }
    return found
}

MapFromNamePics() {
    static pics := 0
    if !IsObject(pics)
        pics := [
            ["Sacred Planet", SacredPlanet],
            ["Planet Greenie", PlanetGreenie],
            ["Walled City", WalledCity],
            ["Snowy Town", SnowyTown],
            ["Sand Village", Sand],
            ["Navy Bay", Navy],
            ["Fiend City", Fiend],
            ["Spirit World", Spirit],
            ["Ant Kingdom", Ant],
            ["Magic Town", MagicTown],
            ["Magic Hills", MagicHills],
            ["Haunted Academy", Academy],
            ["Alien Spaceship", AlienSpaceship],
            ["Space Center", SpaceCenter],
            ["Fabled Kingdom", Fabled],
            ["Ruined City", Ruined],
            ["Puppet Island", Puppet],
            ["Virtual Dungeon", Virtual],
            ["Snowy Kingdom", SnowyKingdom],
            ["Dungeon Throne", DungeonThrone],
            ["Rain Village", RainVillage],
            ["Spirit Town", SpiritTown],
            ["Mountain Temple", Mount],
            ["Cursed Festival", Cursed],
            ["Nightmare Train", Nightmare],
            ["Air Craft", AirCraft],
            ["Hellish City", Hellish],
            ["Shibuya District", Shibuya],
            ["Storm Hideout", Storm]
        ]
    for pr in pics
        if FT(&fx, &fy, 10, 90, 415, 160, 0, 0, pr[2])
            return pr[1]
    return ""
}

OcrMissing(err) {
    static told := false
    if told
        return
    told := true
    AddLog("Windows' text reader doesn't work on this PC (" err.Message "). The macro carries on with pictures only, "
        . "but map names, the shop, Teleport to Spawn and chest rewards can fail. Fix: Windows Settings > Apps > "
        . "Optional features > add 'Media Feature Pack' (Windows N), then restart the PC. A 'lite' or debloated Windows can be missing it for good")
}

OcrLang() {
    static lang := ""
    if lang != ""
        return lang
    for l in ["en-US", "en-GB", "en-AU", "en-CA", "en-IN"] {
        try {
            OCR.LoadLanguage(l)
            return lang := l
        }
    }
    lang := "FirstFromAvailableLanguages"
    try {
        prim := Integer("0x" A_Language) & 0x3FF
        for id in [0x01, 0x02, 0x04, 0x08, 0x0D, 0x11, 0x12, 0x19, 0x1E, 0x22, 0x39, 0x29]
            if prim = id {
                AddLog("Your Windows language uses a different alphabet, so map names and yen can be misread. Fix: Windows Settings > Time & language > Language > Add a language > English (United States), then restart the macro.")
                break
            }
    }
    return lang
}

RoomIsFinal(&at := 0, &total := 0) {
    at := 0, total := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox, oy, 800, 230, OcrLang(), {scale: 2, grayscale: true}).Text
    } catch
        return false
    if !RegExMatch(txt, "i)D\s*E\s*P\s*T\s*H\W{0,4}(?:[a-z]{1,6}\W{0,4})?(?<!\d)(\d{1,2})\s*/\s*(\d{1,2})(?!\d)", &m)
        return false
    if Integer(m[2]) < 10 || Integer(m[2]) > 40 || Integer(m[1]) < 1 || Integer(m[1]) > Integer(m[2])
        return false
    at := Integer(m[1]), total := Integer(m[2])
    return at >= total
}

DungeonTitleCheck() {
    global curMap, curDepth
    t0 := A_TickCount
    while A_TickCount - t0 < 2500 {
        for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
            raw := "", name := "", depth := ""
            try {
                WinGetClientPos &ox, &oy, , , RBX
                raw := OCR.FromRect(ox + 150, oy + 30, 500, 24, OcrLang(), tf).Text
            }
            if raw != ""
                name := MatchMapStrict(RegExReplace(raw, "i)dungeon.*$", ""))
            if RegExMatch(raw, "i)depth\D{0,4}(\d{1,2})", &dm)
                depth := dm[1]
            if name != "" {
                if name != curMap {
                    AddLog((curMap = "Unknown" ? "Map: " name : "The room panel said " curMap ", the title says " name ". Going with " name) "  (the title)")
                    curMap := name
                    UpdateMapLabel()
                }
                if depth != "" && curDepth = ""
                    curDepth := SaneDepth(depth)
                return
            }
        }
        Wait(300)
    }
}

SummerRoundMap() {
    global curMap, mapHow
    if !(cfg.Has("foolMatch") && cfg["foolMatch"]) && (name := SummerTitleMap(5000)) != "" {
        if name != curMap
            AddLog((curMap = "Unknown" ? "Map: " name : "The " (mapHow != "" ? mapHow : "loading screen") " said " curMap ", the title says " name ". Going with " name) "  (the green title)")
        curMap := name, mapHow := "title"
        UpdateMapLabel()
        MinimapNote(name)
        return
    }
    if mapHow = "map banner" && curMap != "Unknown" {
        mm := MinimapNote(curMap, &mmScore)
        MinimapOverBanner(curMap, mm, mmScore, "")
        return
    }
    Step("reading the map name")
    name := "", mm := "", mmScore := 0, t0 := A_TickCount, tEnd := A_TickCount + 10000
    while A_TickCount < tEnd {
        if (name := MapFromBanner()) != ""
            break
        if mm = ""
            mm := MinimapMap(&mmScore)
        if mm != "" && (SameMap(mm, curMap) || (curMap = "Unknown" && mmScore >= 0.95))
            break
        if RegExMatch(lastMapRaw, "i)start\S*\s*in\W*\d|change\s*your")
            && A_TickCount - t0 < (curMap != "Unknown" && !(cfg.Has("foolMatch") && cfg["foolMatch"]) ? 20000 : 75000)
            tEnd := Max(tEnd, A_TickCount + 5000), Step("reading the map name (the round starts after its countdown)")
        Wait(200)
    }
    if name = "" && mm = ""
        mm := MinimapMap(&mmScore)
    if name = "" && mm != "" {
        if curMap = "Unknown" || SameMap(curMap, mm)
            AddLog("Map: " mm "  (minimap, " Round(mmScore * 100) "%)")
        else
            AddLog("The " (mapHow != "" ? mapHow : "loading screen") " said " curMap ", the minimap says " mm " (" Round(mmScore * 100) "%). Going with " mm)
        curMap := mm, mapHow := "minimap"
        UpdateMapLabel()
        return
    }
    if name = "" {
        if !(cfg.Has("foolMatch") && cfg["foolMatch"]) && (t := SummerTitleMap(8000)) != "" {
            AddLog((curMap = "Unknown" ? "Map: " t : "The " (mapHow != "" ? mapHow : "loading screen") " said " curMap ", the title says " t ". Going with " t)
                . "  (the green title, after the start countdown)")
            curMap := t, mapHow := "title"
            UpdateMapLabel()
            MinimapNote(t)
            return
        }
        if cfg.Has("foolMatch") && cfg["foolMatch"] && curMap != "Unknown" {
            AddLog("Didn't see the blue map name, and with Find Match the loading screen's " curMap " can be wrong: using the auto pattern")
            curMap := "Unknown"
            UpdateMapLabel()
        }
        return
    }
    if mm = ""
        mm := MinimapNote(name, &mmScore)
    if MinimapOverBanner(name, mm, mmScore, curMap)
        return
    if curMap = "Unknown"
        AddLog("Map: " name "  (the blue map name)")
    else if name != curMap
        AddLog("The loading screen said " curMap ", the blue map name says " name ". Going with " name)
    curMap := name, mapHow := "map banner"
    UpdateMapLabel()
    if mm != "" && mm != name
        AddLog("  (the minimap said " mm " " Round(mmScore * 100) "%, the blue name wins)")
}

SameMap(a, b) => a != "" && StrReplace(a, " (Summer)") = StrReplace(b, " (Summer)")

MinimapOverBanner(banner, mm, score, loadName) {
    global curMap, mapHow
    if mm = "" || StrReplace(mm, " (Summer)") = StrReplace(banner, " (Summer)")
        return false
    if !(score >= 0.95 || mm = loadName)
        return false
    AddLog("The blue map name says " banner ", the minimap says " mm " (" Round(score * 100) "%" (mm = loadName ? ", the loading screen too" : "") "). Going with " mm)
    curMap := mm, mapHow := "minimap"
    UpdateMapLabel()
    return true
}

MinimapMap(&score := 0, &guess := "") {
    static refs := 0
    score := 0, guess := ""
    if !IsObject(refs)
        refs := MinimapRefs()
    cells := MinimapCells()
    if !refs.Length || cells.Length < 20
        return ""
    near := MinimapNear(cells), best := Map()
    for r in refs {
        s := MinimapSim(cells, near, r.cells, r.near)
        if s > best.Get(r.name, 0)
            best[r.name] := s
    }
    s1 := 0, s2 := 0
    for name, s in best {
        if s > s1
            s2 := s1, s1 := s, guess := name
        else if s > s2
            s2 := s
    }
    score := s1
    return (s1 >= 0.8 && s1 - s2 >= 0.05) ? guess : ""
}

MinimapCells() {
    cells := [], seen := Map()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        py := 0
        while py < 136 {
            px := 0
            while px < 136 {
                col := scr.GetColor(ox + 652 + px, oy + 452 + py, 0) & 0xFFFFFF
                cr := (col >> 16) & 0xFF, cg := (col >> 8) & 0xFF, cb := col & 0xFF
                if cg >= 150 && cg - cr >= 60 && cg - cb >= 70 {
                    k := (py * 32 // 136) * 34 + px * 32 // 136
                    if !seen.Has(k)
                        seen[k] := 1, cells.Push(k)
                }
                px += 2
            }
            py += 2
        }
    }
    return cells
}

MinimapNear(cells) {
    near := Map()
    for k in cells
        for d in [-35, -34, -33, -1, 0, 1, 33, 34, 35]
            near[k + d] := 1
    return near
}

MinimapSim(a, nearA, b, nearB) {
    if !a.Length || !b.Length
        return 0
    hitA := 0, hitB := 0
    for k in a
        hitA += nearB.Has(k)
    for k in b
        hitB += nearA.Has(k)
    return Min(hitA / a.Length, hitB / b.Length)
}

MinimapRefs() {
    refs := []
    try txt := FileRead(A_ScriptDir "\Lib\minimaps.txt")
    catch
        return refs
    for line in StrSplit(txt, "`n", "`r") {
        if !RegExMatch(line, "^([^;|][^|]*)\|([0-9A-Fa-f]{256})$", &m)
            continue
        cells := []
        loop 32 {
            y := A_Index - 1, v := Integer("0x" SubStr(m[2], y * 8 + 1, 8))
            loop 32 {
                x := A_Index - 1
                if (v >> (31 - x)) & 1
                    cells.Push(y * 34 + x)
            }
        }
        refs.Push({name: m[1], cells: cells, near: MinimapNear(cells)})
    }
    return refs
}

MinimapNote(known, &score := 0) {
    t0 := A_TickCount
    loop {
        mm := MinimapMap(&score, &guess)
        if mm != "" || guess != "" || A_TickCount - t0 >= 3000
            break
        Wait(500)
    }
    pct := Round(score * 100)
    same := StrReplace(mm, " (Summer)") = StrReplace(known, " (Summer)")
    if mm != ""
        AddLog("  Minimap: " mm " (" pct "%)" (same ? ", same" : ", not " known))
    else
        AddLog("  Minimap: not sure" (guess != "" ? " (closest " guess " " pct "%)" : " (no path seen)"))
    return mm
}

SummerTitleMap(timeout) {
    t0 := A_TickCount
    loop {
        for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
            raw := ""
            try {
                WinGetClientPos &ox, &oy, , , RBX
                raw := OCR.FromRect(ox + 150, oy + 30, 500, 24, OcrLang(), tf).Text
            }
            raw := RegExReplace(raw, "i)\W*s\s*u\s*m\s*m\s*e\s*r.*$")
            if raw != "" && (name := MatchMapStrict(raw)) != ""
                return name
        }
        if A_TickCount - t0 >= timeout
            return ""
        Wait(300)
    }
}

MapFromBanner() {
    global curDepth
    depth := "", raw := ""
    for tf in [{scale: 2, grayscale: true}, {scale: 2, grayscale: true, invertcolors: true}] {
        name := MapFromScreenText(150, 85, 500, 150, &depth, &raw, tf)
        if name != "" {
            if depth != ""
                curDepth := SaneDepth(depth)
            return name
        }
    }
    return ""
}

ReadRoomPanel(ex, ey, &depth := "", &raw := "") {
    cx := ex - 3, cy := ey - 32
    x := Max(0, cx - 210), y := Max(0, cy - 230)
    w := Min(800 - x, 420), h := Max(40, cy - 15 - y)
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}, {scale: 2}] {
        name := MapFromScreenText(x, y, w, h, &depth, &raw, tf)
        if name != ""
            return name
    }
    return ""
}

MapFromScreenText(x, y, w, h, &depth := "", &raw := "", tf := "") {
    global lastMapRaw, icFloor
    static warned := false
    raw := "", depth := ""
    if !WinExist(RBX)
        return ""
    if !IsObject(tf)
        tf := {scale: 1.5, grayscale: true}
    try {
        WinGetClientPos &ox, &oy, , , RBX
        raw := OCR.FromRect(ox + x, oy + y, w, h, OcrLang(), tf).Text
        if Trim(raw) != ""
            lastMapRaw := raw
    } catch as err {
        if !warned {
            warned := true
            OcrMissing(err)
        }
        return ""
    }
    pos := 1
    while pos := RegExMatch(raw, "i)depth\D{0,4}(\d(?: ?\d)?)(?!\d)(\W{0,2}/)?", &m, pos) {
        if m[2] = ""
            depth := StrReplace(m[1], " ")
        pos += m.Len
    }
    if RegExMatch(raw, "i)f[il1]oor\D{0,4}(\d+)", &m)
        icFloor := Integer(m[1])
    return MapVariant(raw, MatchMapName(RegExReplace(raw, "i)summer\s*hunt", " ")))
}

MapVariant(txt, name) {
    if name = "" || !FoolMode()
        return name
    if RegExMatch(txt, "i)\(\s*([a-z]{4,12})\s*\)", &m) && !RegExMatch(m[1], "i)^(depth|max|hard|normal|frozen)$")
        return name " (" StrUpper(SubStr(m[1], 1, 1)) StrLower(SubStr(m[1], 2)) ")"
    return name
}

SaneDepth(d) {
    static alike := Map("0", "8", "8", "0369", "3", "8", "6", "8", "9", "8")
    static told := ""
    if !IsInteger(d) || Integer(d) = 1
        return d
    wants := []
    for r in [prevDepth, curDepth]
        if IsInteger(r) && r != ""
            wants.Push(Integer(r) + 1, Integer(r))
    n := Integer(d), s := String(n)
    for w in wants
        if n = w
            return d
    for want in wants
        loop StrLen(s) {
            i := A_Index, ch := SubStr(s, i, 1)
            if alike.Has(ch)
                for alt in StrSplit(alike[ch])
                    if Integer(SubStr(s, 1, i - 1) alt SubStr(s, i + 1)) = want {
                        if told != n "/" want
                            told := n "/" want, AddLog("Room number read as " n ", taken as " want " (rooms go up one at a time)")
                        return want
                    }
        }
    return cfg["mode"] = "Dungeon" && n > dungeonTotal ? "" : d
}

MapFromLoadingText() {
    global curDepth, icFloor
    static lastLogged := "", warned := false, floorTold := false
    if !WinExist(RBX)
        return ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 8, oy + 50, 470, 125, OcrLang(), {scale: 2, grayscale: true}).Text
    } catch as err {
        if !warned {
            warned := true
            OcrMissing(err)
        }
        return ""
    }
    if FoolMode() && !RegExMatch(txt, "i)summ|weath|hunt")
        return ""
    if RegExMatch(txt, "i)depth\D{0,4}(\d+)", &m)
        curDepth := SaneDepth(m[1])
    if RegExMatch(txt, "i)f[il1]oor\D{0,4}(\d+)", &m)
        icFloor := Integer(m[1])
    name := MapVariant(txt, MatchMapName(txt))
    one := Trim(RegExReplace(txt, "\s+", " "))
    if !floorTold && RegExMatch(one, "i)castle") && !RegExMatch(one, "i)f[il1]oor\D{0,4}\d") {
        floorTold := true
        AddLog("Loading screen says: " SubStr(one, 1, 70) "  (no floor number in it)")
    }
    if name = "" && one != "" && one != lastLogged && (InStr(StrLower(one), "dungeon") || InStr(StrLower(one), "depth")) {
        lastLogged := one
        AddLog("Loading screen says: " SubStr(one, 1, 60))
    }
    return name
}

MatchMapName(txt) {
    name := MatchMapStrict(txt)
    name := name != "" ? name : MatchMapLoose(txt)
    if RegExMatch(name, "^(Snowy|Fabled) Kingdom") {
        snowy := RegExMatch(txt, "i)\bsn[o0]|n[o0]wy|[o0]wy\b"), fabled := RegExMatch(txt, "i)fab|ab[l1I]ed|b[l1I]ed\b")
        if snowy && !fabled
            name := RegExReplace(name, "^Fabled", "Snowy")
        else if fabled && !snowy
            name := RegExReplace(name, "^Snowy", "Fabled")
        else if !snowy && !fabled
            return ""
    }
    return name
}

MatchMapStrict(txt) {
    static names := 0, folded := Map()
    if !IsObject(names) {
        names := []
        for name in LoadingScreens()
            names.Push(name)
        for name in names {
            parts := []
            for w in StrSplit(StrLower(name), " ")
                parts.Push(FoldOcr(w))
            folded[name] := parts
        }
    }
    flat := NormName(txt)
    if flat = ""
        return ""
    for name in names
        if InStr(flat, NormName(name))
            return name
    clean := RegExReplace(txt, "i)dungeon\s*r\s*[o0]{1,2}\s*[mn]\b|dungeon\W*(\w+\W*)?d\s*e\s*p\s*t\s*h\W*(\w+\W*)?\d+\s*/\s*\d+", " ")
    clean := RegExReplace(clean, "i)\b(r\s*[o0]\s*[o0]?\s*[mn]|d\s*e\s*p\s*t\s*h|honey|drops|difficult\w*|chests?|curse\s+of|boss|rare|hoard|shop|shrine|hard|easy|normal)\b", " ")
    words := []
    for w in StrSplit(Trim(RegExReplace(StrLower(clean), "[^a-z]+", " ")), " ")
        if w != ""
            words.Push(w)
    if !words.Length
        return ""
    toks := []
    for i, w in words {
        glued := ""
        loop 3 {
            k := i + A_Index - 1
            if k > words.Length
                break
            glued .= words[k]
            toks.Push({txt: FoldOcr(glued), first: i, last: k})
        }
    }
    bestName := "", best := 9, second := 9
    for name in names {
        nws := folded[name], whole := ""
        for nw in nws
            whole .= nw
        total := 0, pos := 0, ok := true
        for nw in nws {
            low := 9, lowEnd := 0, slack := Max(1, StrLen(nw) // 3)
            for tk in toks {
                if tk.first <= pos || Abs(StrLen(tk.txt) - StrLen(nw)) > slack
                    continue
                cost := Levenshtein(tk.txt, nw) / StrLen(nw)
                if cost < low
                    low := cost, lowEnd := tk.last
            }
            if low > 0.34 {
                ok := false
                break
            }
            total += low * StrLen(nw), pos := lowEnd
        }
        slack := Max(1, StrLen(whole) // 3)
        for tk in toks {
            if Abs(StrLen(tk.txt) - StrLen(whole)) > slack
                continue
            cost := Levenshtein(tk.txt, whole) / StrLen(whole)
            if cost <= 0.25 && (!ok || cost * StrLen(whole) < total)
                ok := true, total := cost * StrLen(whole)
        }
        if !ok
            continue
        score := total / StrLen(whole)
        if score < best
            second := best, best := score, bestName := name
        else if score < second
            second := score
    }
    if bestName != "" && best > 0 && second - best < 0.08
        return ""
    return bestName
}

MatchMapLoose(txt) {
    static names := 0
    if !IsObject(names) {
        names := []
        for name in LoadingScreens()
            names.Push(name)
    }
    t := RegExReplace(txt, "\s+", " ")
    t := RegExReplace(t, "i)dungeon\W*d\s*e\s*p\s*t\s*h\b\W*(\d+\s*/\s*\d+)?", " ")
    segs := [], pos := 1
    while pos := RegExMatch(t, "i)dungeon\W{0,2}r\S{0,5}\s+(.{2,40}?)\s*(?=\bd\s*e\s*p|\bde\b|\(|\bdiff|$)", &m, pos)
        segs.Push({s: m[1], need: 0.6}), pos := m.Pos[0] + Max(1, m.Len[0])
    pos := 1
    while pos := RegExMatch(t, "i)((?:\S+\s+){1,3}?)\s*dungeon\W{0,2}r[o0]", &m, pos)
        segs.Push({s: m[1], need: 0.72}), pos := m.Pos[0] + Max(1, m.Len[0])
    bestName := "", bestScore := 0
    for sg in segs {
        ws := [], letters := 0
        for w in StrSplit(RegExReplace(StrLower(sg.s), "[^a-z0-9]+", " "), " ")
            if RegExMatch(w, "[a-z]")
                ws.Push(FoldLoose(w)), letters += StrLen(w)
        if !ws.Length || letters < 3
            continue
        s1 := -99, s2 := -99, n1 := ""
        for name in names {
            s := ScoreMapName(ws, name)
            if s > s1
                s2 := s1, s1 := s, n1 := name
            else if s > s2
                s2 := s
        }
        if s1 >= sg.need && s1 - s2 >= 0.12 && s1 > bestScore
            bestScore := s1, bestName := n1
    }
    return bestName
}

FoldLoose(w) {
    w := FoldOcr(w)
    for pair in [["0", "o"], ["1", "i"], ["5", "s"], ["8", "b"]]
        w := StrReplace(w, pair[1], pair[2])
    return w
}

ScoreMapName(ws, name) {
    nws := []
    for w in StrSplit(StrLower(name), " ")
        nws.Push(FoldLoose(w))
    n := nws.Length, m := ws.Length
    dp := []
    loop n + 1 {
        row := []
        loop m + 1
            row.Push(-9)
        dp.Push(row)
    }
    loop m + 1
        dp[1][A_Index] := 0
    loop n {
        i := A_Index
        loop m {
            j := A_Index
            best := dp[i + 1][j] - 0.1
            loop 3 {
                k := A_Index
                if j - k < 0
                    break
                before := dp[i][j - k + 1]
                if before <= -9
                    continue
                g := ""
                loop k
                    g .= ws[j - k + A_Index]
                best := Max(best, before + WordSim(g, nws[i]))
            }
            dp[i + 1][j + 1] := best
        }
    }
    best := dp[n + 1][m + 1] / n
    whole := ""
    for w in nws
        whole .= w
    loop m {
        a := A_Index, g := ""
        loop m - a + 1 {
            g .= ws[a + A_Index - 1]
            best := Max(best, WordSim(g, whole) - 0.1 * (m - A_Index))
        }
    }
    return best
}

WordSim(s, w) {
    sim := 2 * LcsLen(s, w) / (StrLen(s) + StrLen(w))
    p := 0
    while p < StrLen(s) && p < StrLen(w) && SubStr(s, p + 1, 1) == SubStr(w, p + 1, 1)
        p++
    return sim + (p >= 2 ? 0.15 : p = 1 ? 0.05 : 0)
}

LcsLen(a, b) {
    lb := StrLen(b), prev := []
    loop lb + 1
        prev.Push(0)
    loop StrLen(a) {
        ca := SubStr(a, A_Index, 1), cur := [0]
        loop lb {
            j := A_Index
            cur.Push(ca == SubStr(b, j, 1) ? prev[j] + 1 : Max(prev[j + 1], cur[j]))
        }
        prev := cur
    }
    return prev[lb + 1]
}

FoldOcr(str) {
    str := StrReplace(StrLower(str), "vv", "w")
    for pair in [["v", "u"], ["w", "u"], ["y", "u"], ["j", "i"], ["l", "i"], ["t", "i"], ["f", "i"], ["q", "g"], ["c", "e"]]
        str := StrReplace(str, pair[1], pair[2])
    return str
}

NormName(s) => RegExReplace(StrLower(s), "[^a-z]")

Levenshtein(a, b) {
    la := StrLen(a), lb := StrLen(b)
    if !la
        return lb
    if !lb
        return la
    prev := []
    loop lb + 1
        prev.Push(A_Index - 1)
    loop la {
        i := A_Index, ca := SubStr(a, i, 1)
        cur := [i]
        loop lb {
            j := A_Index
            cost := ca = SubStr(b, j, 1) ? 0 : 1
            cur.Push(Min(prev[j + 1] + 1, cur[j] + 1, prev[j] + cost))
        }
        prev := cur
    }
    return prev[lb + 1]
}

LoadingScreens() {
    static m := Map(
        "Adventurer Town", ["adventurertown"], "Air Craft", ["aircraft"], "Alien Spaceship", ["alienspaceship"],
        "Ant Kingdom", ["antkingdom", "antkingdom2", "antkingdom3", "antkingdomraid"],
        "Assassin Park", ["assassinpark"], "Cursed Festival", ["cursedfestival"],
        "Dungeon Throne", ["dungeonthrone", "dungeonthrone2"],
        "Fabled Kingdom", ["fabledkingdom", "fabledkingdom1"], "Fiend City", ["fiendcity"],
        "Future City", ["futurecity"], "Haunted Academy", ["hauntedacademy"],
        "Haunted Mansion", ["hauntedmansion"], "Hellish City", ["hellcity"],
        "Magic Hills", ["magichills", "magichills2", "magichill3"], "Magic Town", ["magictown"],
        "Misty Village", [],
        "Heaven's Stadium", [],
        "Lotus Garden", [],
        "Mountain Temple", ["mountaintemple"], "Navy Bay", ["navybay"],
        "Nightmare Train", ["nightmaretrain"], "Otherwordly Plane", ["otherwordlyplane"],
        "Planet Greenie", ["planetgreenie"], "Planet Greenie (Summer)", [], "Alien Spaceship (Underwater)", [], "Haunted Academy (Summer)", [],
        "Puppet Island", ["puppetisland"], "Rain Village", ["rainvillage", "rainvillage2"],
        "Ruined City", ["ruinedcity"], "Sacred Planet", ["sacredplanet"],
        "Sand Village", ["sandvillage"], "Shibuya District", ["shibuyadistrict"], "Sky Island", ["skyisland"],
        "Snowy Kingdom", ["snowykingdom"], "Snowy Town", ["snowytown"],
        "Space Center", ["spacecenter", "spacecenter2"], "Spirit Town", ["spirittown", "spirittown2"],
        "Spirit World", ["spiritworld"], "Storm Hideout", ["stormhideout"],
        "Strange Town", ["strangetown"], "Virtual Dungeon", ["virtualdungeon", "virtualdungeon2"],
        "Walled City", ["walledcity"]
    )
    return m
}

MapNames() {
    names := []
    for name in LoadingScreens()
        names.Push(name)
    names.Push("Infinity Castle")
    names.Push("Unknown")
    return names
}

IsLoaded() => Det("VoteStart") || Det("Yen") || Det("Units") || GreenBarAt(320, 60)

StageBarUp() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        loop 6 {
            y := 47 + A_Index, hits := 0, total := 0
            for from in [180, 470] {
                x := from
                while x < from + 150 {
                    col := scr.GetColor(ox + x, oy + y, 0)
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    hits += g >= 200 && r <= 70 && b <= 70 || r >= 150 && g <= 70 && b <= 70 || r >= 40 && r <= 110 && g <= 20 && b <= 20
                    total++, x += 6
                }
            }
            if hits / total >= 0.7
                return true
        }
    }
    return false
}

PlayStage() {
    global stageActive, stageStart, placedUnits, lastResult, postStage, curMap, allPlaced, slotPrice, mapHow, multiAskLater
    if !stageActive {
        if FoolMode()
            SummerRoundMap()
        NdMapGuess()
        if curMap = "Unknown" {
            Step("reading the map name")
            t0 := A_TickCount
            while !FoolMode() && curMap = "Unknown" && A_TickCount - t0 < 3000 {
                if (name := MapFromBanner()) != "" {
                    curMap := name, mapHow := "map banner"
                    AddLog("Map: " name (curDepth != "" ? ", depth " curDepth : "") "  (from the map banner)")
                    UpdateMapLabel()
                    break
                }
                Wait(250)
            }
        }
        if FoolMode() && curMap = "Unknown" {
            said := Trim(RegExReplace(lastMapRaw, "\s+", " "))
            AddLog("Couldn't read the map's name in the round, using the auto pattern" (said != "" ? ". Last text read: " SubStr(said, 1, 80) : ""))
            SaveDebugShot("map_unknown")
        }
        if cfg.Get("mode", "Dungeon") = "Dungeon" && !multiMapSure
            DungeonTitleCheck()
        if ICMode() && curMap = "Unknown" {
            curMap := "Infinity Castle"
            UpdateMapLabel()
        }
        postStage := 0
        InfRoundReset()
        MultiSoloRound()
        stageActive := true
        stageStart := A_TickCount
        lastResult := ""
        placedUnits := [], allPlaced := false, slotPrice := Map()
        global nmDefSpots := []
        global slotMenuName := Map()
        global placeUnsure := Map(), unseenFound := [], menuTimes := []
        global walkedHere := false
        if ElemTeamsOn()
            PickRoomTeam()
        SetupCamera()
        global nightmareAsked := false
        NightmareCharmStop("a new round started")
        if NightmareMode() {
            NightmareRememberPath()
            NightmareDefenses()
        }
        if MultiSolo()
            return MultiSoloBuild()
        if MultiTeam()
            MultiReady()
        WaitForVote()
        if NightmareMode() && cfg.Get("nmAskStart", 0) && !nightmareAsked {
            if MultiTeam() && Det("VoteStart")
                nightmareAsked := true, multiAskLater := true
            else
                NightmareAskStart()
        }
        ctx := NewPlaceCtx()
        if MultiTeam()
            MultiStage(ctx)
        else if MultiLeech(multiBig)
            AddLog("The main account is set to leech (Custom > MultiAcc): not placing anything")
        else if BuildMode()
            RunBuildOrder(ctx)
        else
            PlaceAll(ctx)
    }
    if MultiSolo()
        return MultiSoloBuild()
    allPlaced := true
    UpgradeAndWatch()
    if MultiTeam()
        MultiRoundEnd()
}

FollowCamera() {
    newest := "", stamp := ""
    try loop files EnvGet("LOCALAPPDATA") "\Roblox\GlobalBasicSettings_*.xml"
        if A_LoopFileTimeModified > stamp
            newest := A_LoopFilePath, stamp := A_LoopFileTimeModified
    if newest = ""
        return false
    try txt := FileRead(newest)
    catch
        return false
    if !RegExMatch(txt, 'name="ComputerCameraMovementMode">\s*(\d+)', &cm) || Integer(cm[1]) != 2
        return false
    AddLog("Your Roblox Camera Mode is Follow, so the walks go the wrong way. In Roblox press Esc > Settings > Camera Mode and pick Classic")
    return true
}

SetupCamera() {
    Step("getting ready")
    if FileExist(MOVE_FLAG) {
        AddLog("Roblox's Movement Mode was left on Click to Move, setting it back")
        SetMoveMode("default")
    }
    Keys("{Tab}")
    Wait(600)
    Clk(569, 72), Wait(300)
    Clk(569, 72), Wait(200)
    CloseChat()
    if NightmareMode()
        NightmareCamFirst()
    SpotMapShow(curMap)
    GoToSpot(curMap)
    SpotShotAuto(curMap)
}

NightmareCamFirst() {
    global camBusy
    if LoadingScreenUp() {
        Step("waiting for the loading screen")
        WaitFor(() => !LoadingScreenUp(), 25000, 1000)
        Wait(1500)
    }
    NightmareWalkOff()
    if !cfg["zoom"]
        return
    Step("lining up the camera")
    camBusy := true
    try {
        TurnCamera(0)
    } finally camBusy := false
}

NmWalkMs() => ClampInt(cfg.Get("nmWalkMs", 0), 0, 10000, 0)

NightmareWalkOff() {
    if !(ms := NmWalkMs())
        return
    Step("walking forward " Round(ms / 1000, 1) " s")
    FocusRoblox()
    SendKeys("{w down}")
    try Wait(ms)
    finally SendKeys("{w up}")
    Wait(300)
}

GoToSpot(mapName, walk := true, force := false) {
    tp := cfg["tpSpawn"] || force
    if NightmareMode() {
        if cfg["zoom"]
            CamLineUp(-1)
        if tp
            TeleportToSpawn()
        if tp && walk
            WalkRoute(mapName)
        return
    }
    if tp
        TeleportToSpawn()
    if cfg["zoom"]
        CamLineUp(NightmareMode() || MistyTowerNoStraight() || FoolNoStraight() || NdNoStraight() ? -1 : 0)
    if tp && walk
        WalkRoute(mapName)
}

CamLineUp(want := 0) {
    f := -1
    loop 3 {
        ClearVote()
        votes := foolVotes
        ZoomCamera(want)
        if (foolVotes != votes || VoteOnScreen()) && !MistyTowerNoStraight()
            continue
        f := want >= 0 ? MiniFacingRead() : -1
        if f < 0 || f = want || A_Index = 3
            break
        AddLog("The camera still faces " FaceName(f) " (the walk: " FaceName(want) "), lining it up again")
    }
    if f >= 0 && f != want {
        AddLog("The camera still faces " FaceName(f) " after 3 tries: the walk's keys are turned to match, your spots may be off. Saved a screenshot: Logs\camera_turn_....bmp (send it in Discord)")
        SaveDebugShot("camera_turn")
    }
    return f
}

WalkLearn() => 0

global camBusy := false
global settingsBusy := false

ZoomCamera(want := -1) {
    global camBusy
    Step("lining up the camera")
    camBusy := true
    try ZoomCameraNow(want)
    finally camBusy := false
}

ZoomCameraNow(want := -1) {
    CamStepFocus()
    CamStepZoomIn()
    CamStepClick()
    if want >= 0 && TurnCamera(want) && CamFineOn() && !MistyTowerNoStraight() && !DungeonNoStraight() && !FoolNoStraight()
        FineCamera(want)
    CamStepTiltDown()
    CamStepZoomOut()
    CamStepCleanup()
}

CamPt() => {x: 400, y: 300, dy: 400}

CamStepFocus() {
    FocusRoblox()
    p := CamPt()
    MouseMove p.x, p.y
    Wait(100)
}

CamStepZoomIn() {
    loop 25 {
        Send "{WheelUp}"
        Sleep 30
    }
    Wait(150)
}

PickerCardFind(&cx, &cy) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        for a in [[700, 60, 792, 520], [200, 60, 698, 112]] {
            reds := Map(), x := a[1]
            while x <= a[3] {
                y := a[2]
                while y <= a[4] {
                    c := scr.GetColor(ox + x, oy + y, 0) & 0xFFFFFF
                    r := (c >> 16) & 0xFF
                    if r > 170 && r > ((c >> 8) & 0xFF) + 90 && r > (c & 0xFF) + 90
                        reds[x * 1000 + y] := true
                    y += 2
                }
                x += 2
            }
            while reds.Count {
                for k in reds {
                    todo := [k]
                    break
                }
                reds.Delete(todo[1])
                n := 0, x1 := 9999, x2 := 0, y1 := 9999, y2 := 0
                while todo.Length {
                    k := todo.Pop(), x := k // 1000, y := Mod(k, 1000), n += 1
                    x1 := Min(x1, x), x2 := Max(x2, x), y1 := Min(y1, y), y2 := Max(y2, y)
                    for d in [-2000, 2000, -2, 2, -2002, -1998, 1998, 2002]
                        if reds.Has(k + d)
                            reds.Delete(k + d), todo.Push(k + d)
                }
                w := x2 - x1, h := y2 - y1
                if w < 23 || w > 42 || h < 18 || h > 36 || n * 4 < w * h * 0.35
                    continue
                mx := (x1 + x2) // 2, my := (y1 + y2) // 2, white := 0, x := mx - 8
                while x <= mx + 8 {
                    y := my - 8
                    while y <= my + 8 {
                        c := scr.GetColor(ox + x, oy + y, 0) & 0xFFFFFF
                        white += Min((c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF) > 140
                        y += 2
                    }
                    x += 2
                }
                if white >= 10 {
                    cx := mx, cy := my
                    return true
                }
            }
        }
    }
    return false
}

ClosePickerCard() {
    closed := 0
    loop 3 {
        Stale()
        if !PickerCardFind(&cx, &cy)
            break
        Step("closing the player menu behind the room picker")
        AddLog("A player menu is open behind the room picker, closing it (X at " cx ", " cy ")")
        Clk(cx, cy)
        Wait(400)
        closed += 1
    }
    if closed = 3 && (Stale(), PickerCardFind(&cx, &cy))
        AddLog("The player menu behind the room picker didn't close")
    return closed
}

CamStepClick() {
    Click
    closed := 0
    loop 2 {
        if !PlayerCardUp()
            break
        Clk(717, 129)
        Wait(400)
        closed += 1
        if A_Index = 1
            AddLog("Closed a player's profile that the camera's click opened")
    }
    return closed
}

CamStepTiltDown() {
    p := CamPt()
    MouseMove p.x, p.dy
    Wait(100)
}

CamStepZoomOut() {
    FocusRoblox()
    loop 40 {
        Send "{WheelDown}"
        Sleep 45
    }
    Wait(150)
    p := CamPt()
    MouseMove p.x, p.y
}

CamStepCleanup() {
    Stale()
    unitMenu := NewMenu()
    if unitMenu
        Clk(277, 226)
    ClosePlayerCard()
    return unitMenu
}

PlayerCardUp() => ColorShare(530, 206, 645, 218, (r, g, b) => g > 150 && g > r + 60 && g > b + 60) >= 0.35 && ColorShare(711, 119, 727, 139, (r, g, b) => r > 170 && r > g + 90 && r > b + 90) >= 0.35

PlayerCardFind(&cx, &cy) {
    if PlayerCardUp()
        return (cx := 717, cy := 129, true)
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        y := 150
        while y <= 520 {
            runs := [], x := 4, start := 0, last := 0, greens := 0, miss := 0
            while x <= 720 {
                c := scr.GetColor(ox + x, oy + y, 0) & 0xFFFFFF
                g := (c >> 8) & 0xFF
                if g > 150 && g > ((c >> 16) & 0xFF) + 60 && g > (c & 0xFF) + 60 {
                    if !start
                        start := x
                    greens += 1, last := x, miss := 0
                } else if start && ++miss > 2 {
                    runs.Push([start, last, greens]), start := 0, greens := 0, miss := 0
                }
                x += 4
            }
            if start
                runs.Push([start, last, greens])
            for i, r in runs {
                one := r[2] - r[1] >= 100 && r[2] - r[1] <= 150 && r[3] >= 12
                two := i < runs.Length && r[2] - r[1] >= 40 && r[2] - r[1] <= 76 && r[3] >= 6
                    && runs[i + 1][2] - runs[i + 1][1] >= 40 && runs[i + 1][2] - runs[i + 1][1] <= 76
                    && runs[i + 1][3] >= 6 && runs[i + 1][1] - r[2] <= 20
                if (one || two) && PlayerCardX(scr, ox, oy, r[1], y, &cx, &cy)
                    return true
            }
            y += 3
        }
    }
    return false
}

PlayerCardX(scr, ox, oy, left, y, &cx, &cy) {
    hits := [], n := 0, x := left + 178
    while x <= left + 210 {
        yy := y - 100
        while yy <= y - 64 {
            c := scr.GetColor(ox + x, oy + yy, 0) & 0xFFFFFF
            r := (c >> 16) & 0xFF
            n += 1
            if r > 170 && r > ((c >> 8) & 0xFF) + 90 && r > (c & 0xFF) + 90
                hits.Push([x, yy])
            yy += 3
        }
        x += 3
    }
    if !n || hits.Length / n < 0.2
        return false
    best := 0, peak := hits[1]
    for h in hits {
        k := 0
        for o in hits
            k += Abs(h[1] - o[1]) <= 9 && Abs(h[2] - o[2]) <= 9
        if k > best
            best := k, peak := h
    }
    x1 := 9999, x2 := 0, y1 := 9999, y2 := 0
    for o in hits
        if Abs(peak[1] - o[1]) <= 14 && Abs(peak[2] - o[2]) <= 14
            x1 := Min(x1, o[1]), x2 := Max(x2, o[1]), y1 := Min(y1, o[2]), y2 := Max(y2, o[2])
    cx := (x1 + x2) // 2, cy := (y1 + y2) // 2
    white := 0, x := cx - 6
    while x <= cx + 6 {
        yy := cy - 6
        while yy <= cy + 6 {
            c := scr.GetColor(ox + x, oy + yy, 0) & 0xFFFFFF
            white += Min((c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF) > 190
            yy += 2
        }
        x += 2
    }
    return white >= 5
}

ClosePlayerCard() {
    static told := false
    loop 2 {
        if !PlayerCardFind(&cx, &cy)
            return true
        Clk(cx, cy)
        Wait(400)
        if !told {
            told := true
            AddLog("Closed a player's profile (AA's View Player) that a click on their character opened")
        }
    }
    return !PlayerCardFind(&cx, &cy)
}

TeleportToSpawn() {
    Step("teleporting to spawn")
    if LoadingScreenUp() {
        Step("waiting for the loading screen")
        WaitFor(() => !LoadingScreenUp(), 25000, 1000)
        Wait(1500)
    }
    global settingsBusy
    found := false
    settingsBusy := true
    try {
    loop 2 {
        Clk(26, 570)
        Wait(350)
        Clk(400, 215)
        Wait(200)
        found := SpawnFound(&fx, &fy) || (Wait(300), SpawnFound(&fx, &fy))
        if !found {
            loop 30 {
                Keys("{WheelUp 1}")
                Sleep 40
            }
            Wait(500)
            same := 0, sig := MenuSig()
            loop 45 {
                if found := SpawnFound(&fx, &fy)
                    break
                Keys("{WheelDown 1}")
                Wait(350)
                now := MenuSig()
                same := now = sig ? same + 1 : 0, sig := now
                if same >= 3
                    break
            }
            if !found
                loop 8 {
                    MouseMove 400, 215
                    Keys("{WheelUp 1}")
                    MouseMove 700, 560
                    Wait(350)
                    if found := SpawnFound(&fx, &fy, true)
                        break
                }
            if !found
                found := SpawnFound(&fx, &fy, true) || (Wait(300), SpawnFound(&fx, &fy, true))
        }
        if found {
            Clk(fx + 100, fy - 30)
            AddLog("Teleported to spawn")
            Wait(2000)
        } else if A_Index = 2
            SaveDebugShot("no_spawn")
        CloseSettings()
        if found
            break
    }
    } finally settingsBusy := false
    if !found
        AddLog("Couldn't find Teleport to Spawn in the game's settings. Send Logs\no_spawn_....bmp in Discord so it can be fixed. (Settings tab: 'Teleport to spawn' can be turned off meanwhile)")
    return found
}

LoadingScreenUp() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        return RegExMatch(OCR.FromRect(ox + 10, oy + 30, 280, 45, OcrLang(), {scale: 2, grayscale: true}).Text, "i)trav+el")
    }
    return false
}

SpawnFound(&fx, &fy, words := false) {
    if !Det("Spawn", &fx, &fy) {
        if words && OcrFindWord(225, 140, 370, 335, "i)sp[a@]wn", &wx, &wy) {
            fx := wx + 5, fy := wy + 31
            return true
        }
        return false
    }
    cx := fx - 5, cy := fy - 31
    if OcrFindWord(Max(0, cx - 180), Max(0, cy - 23), 360, 46, "i)sp[a@]wn|tele", &wx, &wy)
        return true
    o := DetDefs()["Spawn"], a := o.area
    return FT(&fx, &fy, a[1], a[2], a[3], a[4], 0.06, 0.06, o.pats) ? true : false
}

MenuSig() {
    sig := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        y := 170
        while y <= 470 {
            x := 230
            while x <= 590 {
                sig := Mod(sig * 31 + (scr.GetColor(ox + x, oy + y, 0) & 0xF0F0F0), 1000000007)
                x += 24
            }
            y += 12
        }
    }
    return sig
}

CloseSettings() {
    loop 4 {
        Wait(250)
        Clk(A_Index <= 2 ? 583 : 26, A_Index <= 2 ? 147 : 570)
        if WaitFor(() => !Det("Spawn"), 500) && !GameSettingsOpen()
            return true
    }
    AddLog("The game's Settings window wouldn't close. Close it yourself (its X) if it's still open")
    SaveDebugShot("game_settings")
    return false
}

GameSettingsOpen() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        return IsSettingsText(OCR.FromRect(ox + 180, oy + 120, 440, 380, OcrLang(), {scale: 2, grayscale: true}).Text)
    }
    return false
}
IsSettingsText(t) => RegExMatch(t, "i)settings") && RegExMatch(t, "i)quick\s*summon|graphics|smooth\s*lighting|textures|depth.of.field|teleport|spawn")

SettingsInTheWay() {
    static lastAt := 0
    if lastAt && A_TickCount - lastAt < 10000
        return false
    lastAt := A_TickCount
    if !GameSettingsOpen()
        return false
    global settingsBusy
    AddLog("The game's Settings window was open over the map, closing it")
    SaveDebugShot("game_settings")
    settingsBusy := true
    try CloseSettings()
    finally settingsBusy := false
    return true
}

WaitForVote() {
    global stageStart
    if MultiSolo() {
        stageStart := A_TickCount
        return
    }
    Step("waiting for the game to start")
    t0 := A_TickCount
    while Det("VoteStart") {
        Clk(350, 103), Clk(350, 100), Clk(350, 97)
        WaitFor(() => !Det("VoteStart"), 1000)
        if A_TickCount - t0 > 60000
            break
    }
    stageStart := A_TickCount
}

WalkRoute(mapName) {
    key := PlaceKey(mapName)
    route := cfg["walks"].Has(key) ? cfg["walks"][key] : key = mapName ? BuiltInWalk(mapName) : ""
    if route = "" {
        static told := Map()
        if mapName != "Unknown" && !told.Has(key)
            told[key] := 1, AddLog("No walk for " key " yet, placing from spawn (record one on the Spots page)")
        return
    }
    Step("walking to the spot")
    if RegExMatch(route, "^click:(\d+),(\d+)", &cm)
        ClickWalk(Integer(cm[1]), Integer(cm[2]))
    else {
        face := MiniFacing(), want := RouteFace(route)
        if want < 0
            want := 0
        if want >= 0 && face >= 0 && face != want {
            AddLog("The camera faces " FaceName(face) ", the walk was made facing " FaceName(want) ": its keys turned to match")
            route := TurnRoute(route, Mod(face - want + 360, 360))
        }
        PlayRoute(route)
    }
    global walkedHere := true
    AddLog("Walked to the " key " spot")
}

MiniScan(&scr := "", &ox := 0, &oy := 0) {
    white := Map()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        y := 448
        while y < 592 {
            x := 650
            while x < 790 {
                c := scr.GetColor(ox + x, oy + y, 0)
                if Min((c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF) >= 190
                    white[x * 1000 + y] := 1
                x++
            }
            y++
        }
    } catch
        return ""
    return white
}

MiniFacing() {
    if !IsObject(white := MiniScan(&scr, &ox, &oy))
        return -1
    if (a := ArrowAngleOf(white, scr, ox, oy)) != ""
        return Mod(Round(a / 90) * 90, 360)
    return FacingOf(white)
}

global miniHeart := ""
FacingOf(white) {
    global miniHeart
    seen := Map(), comps := []
    for k in white {
        if seen.Has(k)
            continue
        comp := [], stack := [k], seen[k] := 1
        while stack.Length {
            p := stack.Pop(), comp.Push(p)
            px := p // 1000, py := Mod(p, 1000)
            for dx in [-1, 0, 1]
                for dy in [-1, 0, 1] {
                    q := (px + dx) * 1000 + py + dy
                    if white.Has(q) && !seen.Has(q)
                        seen[q] := 1, stack.Push(q)
                }
        }
        x0 := 99999, x1 := 0, y0 := 99999, y1 := 0, sx := 0, sy := 0
        for p in comp {
            px := p // 1000, py := Mod(p, 1000)
            x0 := Min(x0, px), x1 := Max(x1, px), y0 := Min(y0, py), y1 := Max(y1, py), sx += px, sy += py
        }
        c := {pix: comp, x0: x0, y0: y0, x1: x1, y1: y1, cx: sx / comp.Length, cy: sy / comp.Length}
        c.fill := comp.Length / ((x1 - x0 + 1) * (y1 - y0 + 1))
        comps.Push(c)
        if comp.Length >= 40 && comp.Length <= 70 && c.fill >= 0.6
            miniHeart := [x0, y0, x1, y1]
    }
    found := -1, n := 0
    for c in comps {
        if c.pix.Length < 6 || c.pix.Length > 16 || c.x1 - c.x0 > 6 || c.y1 - c.y0 > 6
            continue
        if c.fill >= 0.65
            continue
        if miniHeart && c.x0 >= miniHeart[1] - 1 && c.x1 <= miniHeart[3] + 1
            && c.y0 >= miniHeart[2] - 1 && c.y1 <= miniHeart[4] + 1
            continue
        cx := c.cx, cy := c.cy
        above := [0, 0], below := [0, 0], lft := [0, 0], rgt := [0, 0]
        for p in c.pix {
            px := p // 1000, py := Mod(p, 1000)
            if py < cy
                above[1] += Abs(px - cx), above[2]++
            else if py > cy
                below[1] += Abs(px - cx), below[2]++
            if px < cx
                lft[1] += Abs(py - cy), lft[2]++
            else if px > cx
                rgt[1] += Abs(py - cy), rgt[2]++
        }
        up := (below[2] ? below[1] / below[2] : 0) - (above[2] ? above[1] / above[2] : 0)
        left := (rgt[2] ? rgt[1] / rgt[2] : 0) - (lft[2] ? lft[1] / lft[2] : 0)
        if Max(Abs(up), Abs(left)) < 0.2
            continue
        found := Abs(up) >= Abs(left) ? (up > 0 ? 0 : 180) : (left > 0 ? 270 : 90), n++
    }
    return n = 1 ? found : -1
}

MiniFacingRead(tries := 6) {
    loop tries {
        if (f := MiniFacing()) >= 0
            return f
        if A_Index < tries {
            Sleep 150
            Stale()
        }
    }
    return -1
}

CamUnseen() {
    static at := -1
    if at = stageStart
        return
    at := stageStart
    AddLog("Couldn't see your arrow on the minimap, so the camera wasn't lined up. Saved a screenshot: Logs\camera_....bmp (send it in Discord)")
    SaveDebugShot("camera")
}

RouteFace(route) => RegExMatch(route, "(?:^|,)face:(\d+)", &m) ? Integer(m[1]) : -1
FaceName(d) => d = 0 ? "up" : d = 90 ? "right" : d = 180 ? "down" : d = 270 ? "left" : "?"

TurnRoute(route, turn) {
    static off := Map("w", 0, "d", 90, "s", 180, "a", 270), keyAt := Map(0, "w", 90, "d", 180, "s", 270, "a")
    out := ""
    for ev in StrSplit(route, ",") {
        if RegExMatch(ev, "^([wasd])([+-]\d+)$", &m)
            ev := keyAt[Mod(off[m[1]] - turn + 720, 360)] m[2]
        out .= (out = "" ? "" : ",") ev
    }
    return out
}

TurnCamera(want) {
    if want < 0
        return false
    face := MiniFacingRead()
    if face < 0 {
        CamUnseen()
        return false
    }
    if face = want
        return true
    global camKeysWork
    r := ""
    if camKeysWork != 0 {
        r := KeyTurn(want, face)
        if r = "nokeys" {
            camKeysWork := 0, r := ""
            AddLog("The arrow keys don't turn the camera here: it's turned with the mouse from now on")
        } else if r != ""
            camKeysWork := 1
    }
    if r = "" && (f := MiniFacing()) >= 0 && f != want
        r := CamTurn(want, f, CamNudge, 15, 240), r := r = "" ? "" : r " with the mouse"
    if r = "" && MiniFacing() != want {
        AddLog("The camera faced " FaceName(face) " (it should face " FaceName(want) "), but it couldn't turn the camera. "
            . "The walk's keys are turned instead; your spots may be off on this map")
        return false
    }
    if r != ""
        AddLog(r)
    return true
}
global camKeySign := 1
global camKeysWork := -1

KeyTurn(want, face, again := true) {
    global camKeySign
    turn := Mod(want - face + 360, 360)
    dir := turn = 270 ? -1 : 1
    wrong := Mod(face - dir * 90 + 360, 360)
    key := camKeySign * dir > 0 ? "Right" : "Left"
    tIn := 0, tOut := 0, f := face, flipped := false, outAt := -1
    Chk()
    SendKeys("{" key " down}")
    try {
        t0 := A_TickCount
        while A_TickCount - t0 < 4000 {
            Stale()
            f := MiniFacing(), now := A_TickCount
            if !tIn && f = wrong && turn != 180 {
                flipped := true
                break
            }
            if !tIn && f = want
                tIn := now
            else if tIn && f >= 0 && f != want {
                tOut := now, outAt := f
                break
            }
            Sleep 10
        }
    } finally SendKeys("{" key " up}")
    rel := A_TickCount
    if flipped {
        if !again
            return ""
        camKeySign := -camKeySign
        return KeyTurn(want, f, false)
    }
    if !tIn
        return f = face ? "nokeys" : ""
    if !tOut
        return ""
    if turn = 180 && outAt != Mod(want + dir * 90 + 360, 360)
        camKeySign := -camKeySign
    quarter := tOut - tIn, back := key = "Right" ? "Left" : "Right", seen := 0
    SendKeys("{" back " down}")
    try {
        p := A_TickCount
        while A_TickCount - p < quarter + 1500 {
            Stale()
            if MiniFacing() = want {
                seen := A_TickCount
                break
            }
            Sleep 10
        }
        late := seen ? Min(Max((seen - p - (rel - tOut)) / 2, 0), quarter / 2) : quarter / 2
        Sleep Max(Round(quarter / 2 - late), 0)
    } finally SendKeys("{" back " up}")
    return "The camera faced " FaceName(face) ", it should face " FaceName(want) ": turned it "
        . (turn = 180 ? "round" : dir > 0 ? "a quarter right" : "a quarter left") " (arrow keys)"
}

CamFineOn() => cfg.Has("camFine") && cfg["camFine"]
DungeonNoStraight() => cfg.Get("dgNoStraight", 0) && cfg.Get("mode", "Dungeon") = "Dungeon" && !challengeOn
FoolNoStraight() => cfg.Get("foolNoStraight", 0) && FoolMode()
NdNoStraight() => cfg.Get("mode", "Dungeon") = "NewDungeons" && !challengeOn
CamFineTol() => cfg.Has("camQuick") && cfg["camQuick"] ? 2 : cfg.Has("camFineTol") ? ClampInt(cfg["camFineTol"], 0, 30, 5) : 5
global camFineSign := 1
global camFineBusy := false

AngDiff(a, b) => Mod(a - b + 540, 360) - 180
Ang2(y, x) => x > 0 ? ATan(y / x) : x < 0 ? ATan(y / x) + (y >= 0 ? 3.141592653589793 : -3.141592653589793) : y > 0 ? 1.5707963267948966 : y < 0 ? -1.5707963267948966 : 0

ArrowBox(white) {
    global miniHeart
    seen := Map(), comps := [], found := "", n := 0
    for k in white {
        if seen.Has(k)
            continue
        comp := [], stack := [k], seen[k] := 1
        while stack.Length {
            p := stack.Pop(), comp.Push(p)
            px := p // 1000, py := Mod(p, 1000)
            for dx in [-1, 0, 1]
                for dy in [-1, 0, 1] {
                    q := (px + dx) * 1000 + py + dy
                    if white.Has(q) && !seen.Has(q)
                        seen[q] := 1, stack.Push(q)
                }
        }
        x0 := 99999, x1 := 0, y0 := 99999, y1 := 0
        for p in comp {
            px := p // 1000, py := Mod(p, 1000)
            x0 := Min(x0, px), x1 := Max(x1, px), y0 := Min(y0, py), y1 := Max(y1, py)
        }
        fill := comp.Length / ((x1 - x0 + 1) * (y1 - y0 + 1))
        if comp.Length >= 40 && comp.Length <= 70 && fill >= 0.6
            miniHeart := [x0, y0, x1, y1]
        comps.Push([comp.Length, x0, y0, x1, y1, fill, comp])
    }
    for c in comps {
        if c[1] < 6 || c[1] > 16 || c[4] - c[2] > 6 || c[5] - c[3] > 6 || c[6] >= 0.65
            continue
        if miniHeart && c[2] >= miniHeart[1] - 1 && c[4] <= miniHeart[3] + 1 && c[3] >= miniHeart[2] - 1 && c[5] <= miniHeart[4] + 1
            continue
        own := Map()
        for p in c[7]
            own[p] := 1
        found := [c[2], c[3], c[4], c[5], own], n++
    }
    return n = 1 ? found : ""
}

ArrowAngleOf(white, scr, ox, oy) {
    lum(x, y) {
        col := scr.GetColor(ox + x, oy + y, 0)
        return Min((col >> 16) & 0xFF, (col >> 8) & 0xFF, col & 0xFF)
    }
    if !(b := ArrowBox(white))
        return ""
    own := b[5]
    foreign(x, y) {
        if own.Has(x * 1000 + y)
            return false
        dx := -3
        while dx <= 3 {
            dy := -3
            while dy <= 3 {
                if white.Has((x + dx) * 1000 + y + dy) && !own.Has((x + dx) * 1000 + y + dy)
                    return true
                dy++
            }
            dx++
        }
        return false
    }
    try {
        ring := []
        x := b[1] - 3
        while x <= b[3] + 3
            ring.Push(lum(x, b[2] - 3), lum(x, b[4] + 3)), x++
        y := b[2] - 2
        while y <= b[4] + 2
            ring.Push(lum(b[1] - 3, y), lum(b[3] + 3, y)), y++
        SortNums(ring)
        bg := Max(60, ring[ring.Length // 2 + 1] + 25)
        if bg >= 170
            return ""
        W := 0, sx := 0, sy := 0, pts := []
        y := b[2] - 2
        while y <= b[4] + 2 {
            x := b[1] - 2
            while x <= b[3] + 2 {
                if !foreign(x, y) && (v := lum(x, y) - bg) > 0
                    pts.Push([x, y, v]), W += v, sx += v * x, sy += v * y
                x++
            }
            y++
        }
    } catch
        return ""
    if W <= 0
        return ""
    cx := sx / W, cy := sy / W, cxx := 0, cyy := 0, cxy := 0
    for p in pts {
        dx := p[1] - cx, dy := p[2] - cy
        cxx += p[3] * dx * dx, cyy += p[3] * dy * dy, cxy += p[3] * dx * dy
    }
    major := Ang2(2 * cxy, cxx - cyy) / 2
    ux := -Sin(major), uy := Cos(major)
    ms := 0, md := 0
    for p in pts {
        dx := p[1] - cx, dy := p[2] - cy
        p.Push(dx * ux + dy * uy, Abs(dx * uy - dy * ux))
        ms += p[3] * p[4], md += p[3] * p[5]
    }
    ms /= W, md /= W, c := 0
    for p in pts
        c += p[3] * (p[4] - ms) * (p[5] - md)
    if c > 0
        ux := -ux, uy := -uy
    return Mod(Ang2(ux, -uy) * 57.29577951308232 + 360, 360)
}

ArrowAngle() {
    if !IsObject(white := MiniScan(&scr, &ox, &oy))
        return ""
    return ArrowAngleOf(white, scr, ox, oy)
}

SortNums(a) {
    i := 2
    while i <= a.Length {
        v := a[i], j := i - 1
        while j >= 1 && a[j] > v
            a[j + 1] := a[j], j--
        a[j + 1] := v, i++
    }
}

ArrowOffRead(want) {
    sum := 0, n := 0
    loop 3 {
        Stale()
        if (a := ArrowAngle()) != ""
            sum += AngDiff(a, want), n++
        if A_Index < 3
            Sleep 60
    }
    return n ? sum / n : ""
}

FineCamera(want) {
    global camFineBusy
    camFineBusy := true
    try FineCameraRun(want)
    finally camFineBusy := false
}

FineCameraRun(want) {
    global camFineSign
    if camKeysWork = 0
        return
    if (t := ArrowOffRead(want)) = "" {
        AddLog("Straighten the camera: couldn't read the minimap arrow's angle, the camera is left as it is")
        return
    }
    start := t, taps := 0, t0 := A_TickCount, still := 0, scale := 1.0, sure := false, redo := 0, why := ""
    tol := CamFineTol()
    tap(key, ms) {
        SendKeys("{" key " down}")
        try Sleep(ms)
        finally SendKeys("{" key " up}")
    }
    while Abs(t) > tol {
        if taps >= 16 || A_TickCount - t0 > 10000 {
            why := "time"
            break
        }
        Chk()
        ms := Round(Min(Max(Abs(t) * 1000 / 144 * 0.8 * scale, 17), sure ? 160 : 50))
        dir := (t > 0 ? -1 : 1) * camFineSign
        key := camKeySign * dir > 0 ? "Right" : "Left"
        tap(key, ms), taps++
        Wait(300)
        if (f := MiniFacing()) >= 0 && f != want {
            if ++redo > 1 || !TurnCamera(want) {
                why := "past"
                break
            }
            sure := false, scale := 1.0
            if (t := ArrowOffRead(want)) = "" {
                why := "lost"
                break
            }
            continue
        }
        if (n := ArrowOffRead(want)) = "" {
            why := "lost"
            break
        }
        if Abs(n - t) < 0.5 {
            scale *= 1.6
            if ++still >= 3 {
                why := "stuck"
                break
            }
        } else if (n > 0) = (t > 0) && Abs(n) > Abs(t)
            camFineSign := -camFineSign
        else {
            sure := true
            if (n > 0) != (t > 0) {
                scale *= 0.6
                if ms <= 17 && Abs(n) > Abs(t) {
                    tap(key = "Right" ? "Left" : "Right", ms), taps++
                    Wait(300)
                    t := (b := ArrowOffRead(want)) = "" ? t : b
                    break
                }
            }
        }
        t := n
    }
    if !taps
        return
    deg(v) => Format("{:.1f}", Abs(v))
    if Abs(t) <= tol
        AddLog("Straightened the camera: the minimap arrow was " deg(start) "° off, now " deg(t) "° (close enough: " tol "°, " taps " tap" (taps = 1 ? "" : "s") ")")
    else
        AddLog("Straightened the camera as far as it would go: " deg(t) "° off (was " deg(start) "°, " taps " taps)"
            . (why = "past" ? ", it kept turning into the next direction" : why = "lost" ? ", the arrow couldn't be read any more" : why = "stuck" ? ", the taps didn't turn it" : ""))
}

CamTurn(want, face, nudge, size, maxSize, sign := 1, again := true) {
    turn := Mod(want - face + 360, 360)
    dir := turn = 270 ? -1 : 1
    first := Mod(face + dir * 90 + 360, 360), second := Mod(face + dir * 180 + 360, 360)
    wrong := Mod(face - dir * 90 + 360, 360)
    n := 0, n1 := 0, n2 := 0, sz := size, since := 0
    while n < 150 {
        nudge(sign * dir, sz), n++, since++
        f := MiniFacing()
        if !n1 && f = wrong && turn != 180 && again
            return CamTurn(want, f, nudge, size, maxSize, -sign, false)
        if !n1 && f = first
            n1 := n
        else if n1 && f = second {
            n2 := n
            break
        }
        if !n1 && since >= 25 {
            if sz >= maxSize
                break
            sz *= 4, since := 0
        }
    }
    if !n2
        return ""
    loop Round((n2 - n1) / 2 + (turn = 180 ? -0.5 : 0.5))
        nudge(sign * (turn = 180 ? dir : -dir), sz)
    return "The camera faced " FaceName(face) ", it should face " FaceName(want) ": turned it "
        . (turn = 180 ? "round" : dir > 0 ? "a quarter right" : "a quarter left")
        . (sz > size ? " (it turned slowly, so bigger steps were used)" : "")
}

CamNudge(dir, px := 15) {
    Chk()
    DllCall("mouse_event", "UInt", 0x0001, "Int", dir * px, "Int", 0, "UInt", 0, "UPtr", 0)
    Sleep 90
}

ClickWalk(x, y) {
    if FileExist(MOVE_FLAG) && !SetMoveMode("default") {
        AddLog("Roblox's Movement Mode is still on Click to Move and couldn't be set back, so no Click to Move walk. "
            . "Set it to Default (Keyboard) yourself: Esc > Settings > Movement Mode")
        return false
    }
    if !SetMoveMode("click") {
        AddLog("Couldn't switch Roblox's Movement Mode to Click to Move (Esc > Settings), so no walk this time")
        return false
    }
    Step("walking there (Click to Move)")
    moved := false
    for btn in ["Left", "Right"] {
        sig0 := SceneSig()
        MouseMove x, y
        Sleep 120
        Clk(x, y, btn)
        Wait(1200)
        if SigDiff(SceneSig(), sig0) >= 8 {
            moved := true
            break
        }
    }
    if moved {
        t0 := A_TickCount, still := 0, sig := SceneSig()
        while A_TickCount - t0 < 25000 && still < 4 {
            Wait(300)
            now := SceneSig()
            still := SigDiff(now, sig) < 6 ? still + 1 : 0, sig := now
        }
    } else
        AddLog("Click to Move: the character didn't move from the click")
    if !SetMoveMode("default") && !SetMoveMode("default") {
        AddLog("Couldn't set Roblox's Movement Mode back to Default. Set it yourself: Esc > Settings > Movement Mode > Default (Keyboard). "
            . "Until then every click walks your character. It tries again at the next stage")
        Notify("Set Roblox's Movement Mode back to Default (Keyboard)")
        SendWebhook("Movement Mode stuck on Click to Move", "Esc > Settings > Movement Mode > Default (Keyboard). The macro tries again each stage.", 0xF59E0B)
    }
    return moved
}

SetMoveMode(want) {
    ok := false
    try {
        if !MoveModeRow(&rowY, &val)
            return false
        loop 4 {
            if InStr(val, want) {
                ok := true
                break
            }
            if !RegExMatch(val, "i)default|keyboard|click") {
                SaveDebugShot("move_mode")
                AddLog("Couldn't read Roblox's Movement Mode option (read: '" val "'), leaving it as it is")
                break
            }
            MouseMove 762, rowY
            Sleep 120
            Clk(768, rowY)
            Wait(500)
            val := MoveModeValue(rowY)
        }
        if want != "default" && ok {
            try FileOpen(MOVE_FLAG, "w").Close()
        } else if want = "default" && ok {
            try FileDelete(MOVE_FLAG)
        }
    } finally
        CloseEscMenu()
    return ok
}

MoveModeRow(&rowY, &val) {
    WinGetClientPos &ox, &oy, &cw, &ch, RBX
    if !EscMenuUp() {
        Keys("{Esc}")
        Wait(900)
    }
    settingsClicked := false, scrolled := 0
    loop 12 {
        r := 0
        try r := OCR.FromRect(ox, oy, cw, ch, OcrLang(), {scale: 1.5, grayscale: true})
        if !IsObject(r)
            return false
        for line in r.Lines
            if RegExMatch(line.Text, "i)m[o0]vement\s*m[o0]de") && line.y > 100 {
                rowY := line.y + line.h // 2
                val := MoveModeValue(rowY)
                return val != ""
            }
        if !settingsClicked {
            for w in r.Words
                if w.Text = "Settings" && w.y < 140 {
                    MouseMove w.x + w.w // 2, w.y + w.h // 2
                    Sleep 150
                    Clk(w.x + w.w // 2, w.y + w.h // 2)
                    Wait(900)
                    settingsClicked := true
                    continue 2
                }
        }
        if scrolled >= 40
            break
        MouseMove cw // 2, ch // 2
        loop 5 {
            Send "{WheelDown}"
            Sleep 40
        }
        scrolled += 5
        Wait(500)
    }
    SaveDebugShot("move_mode")
    AddLog("Couldn't find Movement Mode in Roblox's settings menu. Send Logs\move_mode_....bmp in Discord")
    return false
}

MoveModeValue(rowY) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + 360, oy + rowY - 15, 370, 30, OcrLang(), {scale: 2, grayscale: true}).Text
        return StrLower(Trim(RegExReplace(t, "\s+", " ")))
    }
    return ""
}

EscMenuUp() {
    try {
        WinGetClientPos &ox, &oy, &cw, &ch, RBX
        t := OCR.FromRect(ox, oy + ch - 90, cw, 90, OcrLang(), {scale: 1.5, grayscale: true}).Text
        return RegExMatch(t, "i)resume") && RegExMatch(t, "i)leave")
    }
    return false
}

CloseEscMenu() {
    loop 3 {
        if !EscMenuUp()
            return
        Keys("{Esc}")
        Wait(700)
    }
}

PlayRoute(route) {
    FocusRoblox()
    t0 := A_TickCount, p0 := pauseTotal
    try {
        for ev in StrSplit(route, ",") {
            if RegExMatch(ev, "^(\w+)([+-])(\d+)$", &m)
                at := Integer(m[3]), kind := "key"
            else if RegExMatch(ev, "^rc(\d+);(\d+)@(\d+)$", &m)
                at := Integer(m[3]), kind := "rclick"
            else if RegExMatch(ev, "^end@(\d+)$", &m)
                at := Integer(m[1]), kind := "end"
            else
                continue
            while A_TickCount - t0 - (pauseTotal - p0) < at {
                Chk()
                Sleep 5
            }
            if kind = "key"
                SendKeys("{" m[1] (m[2] = "+" ? " down}" : " up}"))
            else if kind = "rclick"
                Clk(Integer(m[1]), Integer(m[2]), "Right")
        }
    } finally
        ReleaseKeys()
    Wait(300)
    Stale()
}

BuiltInWalk(mapName) {
    w := BuiltInWalks()
    if !w.Has(mapName)
        return ""
    for v in w[mapName] {
        ok := true
        for c in v.checks {
            hit := false
            for f in c[2]
                if Seen(f[2], f[3], f[4], f[5], f[1], f[6]) {
                    hit := true
                    break
                }
            if hit != c[1] {
                ok := false
                break
            }
        }
        if ok
            return v.route
    }
    return ""
}

HasBuiltInWalk(mapName) => BuiltInWalks().Has(mapName)

ReleaseKeys() {
    for k in ["w", "a", "s", "d", "z", "q"]
        if GetKeyState("vk" Format("{:02X}", Ord(StrUpper(k))))
            SendKeys("{" k " up}")
    if GetKeyState("Space")
        SendInput "{Space up}"
}

SendKeys(ks) {
    if KbMode() = "AZERTY"
        ks := RegExReplace(RegExReplace(ks, "i)\{w( down| up)?\}", "{z$1}"), "i)\{a( down| up)?\}", "{q$1}")
    if NonLatinLayout() {
        ks := RegExReplace(ks, "^([A-Za-z])$", "{$1}")
        while RegExMatch(ks, "\{([A-Za-z])( down| up)?\}", &m)
            ks := StrReplace(ks, m[0], "{vk" Format("{:02X}", Ord(StrUpper(m[1]))) m[2] "}")
    }
    SendInput ks
}

KbMode() => cfg.Has("keyboard") ? cfg["keyboard"] : "Auto"

NonLatinLayout() {
    static lastAt := 0, res := false, told := false
    if KbMode() != "Auto"
        return KbMode() = "Non-Latin"
    if A_TickCount - lastAt < 3000
        return res
    lastAt := A_TickCount, res := false
    try {
        hwnd := WinExist(RBX)
        if !hwnd
            return res
        tid := DllCall("GetWindowThreadProcessId", "Ptr", hwnd, "Ptr", 0, "UInt")
        hkl := DllCall("GetKeyboardLayout", "UInt", tid, "Ptr")
        res := hkl && DllCall("VkKeyScanExW", "UShort", Ord("a"), "Ptr", hkl, "Short") = -1
    }
    if res && !told {
        told := true
        AddLog("Your keyboard is on a layout without English letters: keys are sent by key code")
    }
    return res
}

NewPlaceCtx() {
    static levels := [[6, 2, 5], [10, 4, 8], [15, 6, 12], [25, 10, 20]]
    ctx := {pts: PlacementPoints(), used: Map(), fails: Map(), cursor: 1, over: false, build: false,
        lv: levels[Max(1, Min(levels.Length, cfg["retries"]))]}
    for u in placedUnits
        if !UnitGone(u)
            ctx.used[u.x "," u.y] := true
    return ctx
}

CountPlaced(n) {
    c := 0
    for u in placedUnits
        if u.slot = n && !UnitGone(u)
            c++
    return c
}
UnitGone(u) => u.HasOwnProp("gone") && u.gone
SlotGone(n) {
    for u in placedUnits
        if u.slot = n && UnitGone(u)
            return true
    return false
}
FreeGoneSpots(ctx) {
    for u in placedUnits
        if UnitGone(u) && !u.freed {
            u.freed := true
            if ctx.used.Has(u.x "," u.y)
                ctx.used.Delete(u.x "," u.y)
        }
}

PlaceAll(ctx := "") {
    if !IsObject(ctx)
        ctx := NewPlaceCtx()
    any := false
    for i, sl in cfg["slots"] {
        if !sl.on || sl.count < 1
            continue
        any := true
        if (why := NdSlotSkip(i)) != "" {
            AddLog("Slot " i ": skipped (" why ")")
            continue
        }
        need := NdCap(sl.count) - CountPlaced(i)
        if need <= 0
            continue
        PlaceSlot(ctx, i, need)
        if ctx.over
            return
    }
    if !any
        AddLog("No unit slots are turned on")
    else
        AddLog("Placement done (" placedUnits.Length " units)")
}

PlaceSlot(ctx, n, need, hill := false, farm := false) {
    hill := hill || HillSlot(n), farm := farm || FarmSlot(n)
    ctx.farm := farm
    if !hill && !farm
        return PlaceSlotAt(ctx, n, need)
    if !hill {
        keep := [ctx.pts, ctx.cursor], ctx.pts := FarmPoints(ctx.pts, n), ctx.cursor := 1
        try return PlaceSlotAt(ctx, n, need)
        finally ctx.pts := keep[1], ctx.cursor := keep[2]
    }
    hp := HillPoints(n)
    if !hp.Length
        return []
    if farm
        hp := OutsideIn(hp, n)
    keep := [ctx.pts, ctx.cursor], ctx.pts := hp, ctx.cursor := 1, ctx.hill := true
    try return PlaceSlotAt(ctx, n, need)
    finally ctx.pts := keep[1], ctx.cursor := keep[2], ctx.DeleteProp("hill")
}
TickNow() => A_TickCount

PlaceNear(ctx, i, st) {
    which := st.HasOwnProp("nearUnit") && st.nearUnit ? st.nearUnit : 1, k := 0, t := ""
    for u in placedUnits
        if u.slot = st.near && ++k = which {
            t := u
            break
        }
    if !IsObject(t) {
        AddLog("Step " i ": slot " st.near "'s unit " which " isn't placed, placing slot " st.slot " as usual")
        return PlaceSlot(ctx, st.slot, st.count, st.HasOwnProp("hill") && st.hill, st.HasOwnProp("farm") && st.farm)
    }
    AddLog("Step " i ": placing slot " st.slot " near slot " st.near "'s unit " which " (" t.x "," t.y ")")
    ctx.farm := (st.HasOwnProp("farm") && st.farm) || FarmSlot(st.slot)
    keep := [ctx.pts, ctx.cursor], ctx.pts := NearPoints(t.x, t.y, ctx.pts), ctx.cursor := 1, ctx.near := true
    try return PlaceSlotAt(ctx, st.slot, st.count)
    finally ctx.pts := keep[1], ctx.cursor := keep[2], ctx.DeleteProp("near")
}
NearPoints(cx, cy, usual) {
    out := [], have := Map()
    for r in [28, 36, 46, 58, 72, 90, 110] {
        n := Max(8, Round(6.2832 * r / 20))
        loop n {
            a := 6.2832 * (A_Index - 1) / n
            x := Round(cx + r * Cos(a)), y := Round(cy + r * Sin(a))
            if x < 10 || x > 790 || y < 30 || y > 590 || have.Has(x "," y)
                continue
            have[x "," y] := 1, out.Push({x: x, y: y})
        }
    }
    rest := []
    for p in usual
        if !have.Has(p.x "," p.y)
            rest.Push({x: p.x, y: p.y})
    SortByDistance(rest, cx, cy)
    for p in rest
        out.Push(p)
    return out
}

HillSlot(n) => n >= 1 && n <= cfg["slots"].Length && cfg["slots"][n].HasOwnProp("hill") && cfg["slots"][n].hill
FarmSlot(n) => n >= 1 && n <= cfg["slots"].Length && cfg["slots"][n].HasOwnProp("farm") && cfg["slots"][n].farm

OutsideIn(pts, slot) {
    static told := Map()
    SortByDistance(pts, 390, 300)
    out := []
    loop pts.Length
        out.Push(pts[pts.Length - A_Index + 1])
    key := slot "|" stageStart
    if !told.Has(key) {
        told[key] := 1
        AddLog("Slot " slot " (hill + farm unit): the hill spots, taken from the outside in")
    }
    return out
}

FarmSpotText(v) {
    f := StrSplit(String(v), ",", " ")
    if f.Length != 2 || !IsNumber(f[1]) || !IsNumber(f[2])
        return ""
    return Max(30, Min(770, Round(Number(f[1])))) "," Max(90, Min(540, Round(Number(f[2]))))
}
FarmBoxText(v) {
    f := StrSplit(String(v), ",", " ")
    if f.Length != 4
        return ""
    for x in f
        if !IsNumber(x)
            return ""
    a := Number(f[1]), b := Number(f[2]), c := Number(f[3]), d := Number(f[4])
    x1 := Max(30, Min(730, Round(Min(a, c)))), y1 := Max(90, Min(500, Round(Min(b, d))))
    x2 := Min(770, Max(x1 + 40, Round(Max(a, c)))), y2 := Min(540, Max(y1 + 40, Round(Max(b, d))))
    return x1 "," y1 "," x2 "," y2
}
FarmBox() {
    static last := "", box := ""
    v := cfg.Get("farmBox", "")
    if v != last
        last := v, f := StrSplit(v, ",", " "), box := f.Length = 4 && IsInteger(f[1]) && IsInteger(f[2]) && IsInteger(f[3]) && IsInteger(f[4]) ? [Integer(f[1]), Integer(f[2]), Integer(f[3]), Integer(f[4])] : ""
    return box
}
InFarmBox(x, y) => IsObject(fb := FarmBox()) && x >= fb[1] && x <= fb[3] && y >= fb[2] && y <= fb[4]
FarmBoxPoints() {
    pts := []
    if !IsObject(fb := FarmBox())
        return pts
    y := fb[2] + 15
    while y <= fb[4] - 5 {
        x := fb[1] + 15
        while x <= fb[3] - 5 {
            pts.Push({x: Round(x), y: Round(y)})
            x += 30
        }
        y += 30
    }
    SortByDistance(pts, (fb[1] + fb[3]) / 2, (fb[2] + fb[4]) / 2)
    return pts
}
FarmSpot() {
    f := StrSplit(cfg.Get("farmSpot", ""), ",", " ")
    return f.Length = 2 && IsInteger(f[1]) && IsInteger(f[2]) ? {x: Integer(f[1]), y: Integer(f[2])} : ""
}

FarmPoints(usual, slot) {
    static told := Map()
    out := [], have := Map(), top := cfg["pattern"] = "Line"
    if IsObject(fs := FarmSpot())
        out.Push(fs), have[fs.x "," fs.y] := 1
    boxN := 0
    for p in FarmBoxPoints()
        if !have.Has(p.x "," p.y)
            out.Push(p), have[p.x "," p.y] := 1, boxN++
    if top {
        for p in PatternPoints("LineTop")
            out.Push(p), have[p.x "," p.y] := 1
    } else {
        near := PatternPoints("Grid")
        loop near.Length {
            p := near[near.Length - A_Index + 1]
            out.Push(p), have[p.x "," p.y] := 1
        }
    }
    n := out.Length
    for p in usual
        if !have.Has(p.x "," p.y)
            out.Push(p)
    key := slot "|" stageStart
    if !told.Has(key) {
        told[key] := 1
        AddLog("Slot " slot " (farm unit): " (IsObject(fs) ? "your Farm spot " fs.x ", " fs.y " first, then " : "") (boxN ? "your farm area (" boxN " spots, middle out), then " : "") (top ? "placing from the top row down (" n " spots, Line)" : "placing from the outside in (" n " spots, edges first)"))
    }
    return out
}

HillGreen(c) => c[2] >= 150 && c[1] <= 90 && c[1] <= c[2] - 110 && c[3] <= c[2] - 60
HillPoints(slot) {
    static told := Map()
    step := 12
    CardsPause()
    ClearVote()
    Keys(String(slot))
    t0 := A_TickCount
    loop {
        Sleep 450
        Stale()
        b := HillGrid(step)
        on := Map()
        for k, cb in b
            if HillGreen(cb) && !NoPlace(k // 10000, Mod(k, 10000))
                on[k] := 1
        comps := HillComps(on, step)
        if comps.Length || A_TickCount - t0 >= 3000
            break
    }
    key := slot "|" stageStart
    if !comps.Length && !told.Has(key)
        SaveDebugShot("hill")
    Keys("q")
    loop comps.Length - 1 {
        i := A_Index
        loop comps.Length - i
            if comps[A_Index].Length < comps[A_Index + 1].Length
                t := comps[A_Index], comps[A_Index] := comps[A_Index + 1], comps[A_Index + 1] := t
    }
    pts := []
    for list in comps {
        sx := 0, sy := 0
        for c in list
            sx += c // 10000, sy += Mod(c, 10000)
        mx := sx / list.Length, my := sy / list.Length
        cells := []
        for c in list
            cells.Push({x: c // 10000, y: Mod(c, 10000)})
        SortByDistance(cells, mx, my)
        mine := [], apart := Max(30, NdGap()) ** 2
        for c in cells {
            far := true
            for p in mine
                far := far && (c.x - p.x) ** 2 + (c.y - p.y) ** 2 >= apart
            if far
                mine.Push(c)
        }
        for c in cells
            if mine.Length < 8 && !IndexOf(mine, c)
                mine.Push(c)
        loop Min(mine.Length, 8)
            pts.Push(mine[A_Index])
    }
    if !told.Has(key) {
        told[key] := 1
        AddLog("Slot " slot " (hill unit): " (comps.Length ? comps.Length " hill" (comps.Length = 1 ? "" : "s") " seen, placing there"
            : "no hills seen in green while holding it, skipping it (a hill unit only goes on a hill; a picture of it: Logs\hill_….bmp)"))
    }
    return pts
}

HillComps(on, step) {
    comps := [], seen := Map()
    for k in on {
        if seen.Has(k)
            continue
        list := [], todo := [k], seen[k] := 1
        while todo.Length {
            c := todo.Pop(), list.Push(c)
            cx := c // 10000, cy := Mod(c, 10000)
            for d in [[step, 0], [-step, 0], [0, step], [0, -step]] {
                nk := (cx + d[1]) * 10000 + cy + d[2]
                if on.Has(nk) && !seen.Has(nk)
                    seen[nk] := 1, todo.Push(nk)
            }
        }
        if list.Length >= 3
            comps.Push(list)
    }
    return comps
}

HillGrid(step) {
    g := Map()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Snap()
        scr := FindText()
        y := 96
        while y <= 500 {
            x := 30
            while x <= 760 {
                if !(x >= 630 && y >= 160 && y < 440) && !(x >= 640 && y >= 440) {
                    col := scr.GetColor(ox + x, oy + y, 0)
                    g[x * 10000 + y] := [(col >> 16) & 0xFF, (col >> 8) & 0xFF, col & 0xFF]
                }
                x += step
            }
            y += step
        }
    }
    return g
}

PlaceSlotAt(ctx, n, need) {
    global placedUnits
    hillFail := 0
    need := SlotRoom(n, need)
    lv := ctx.lv, pts := ctx.pts
    newUnits := []
    got := 0, stuck := 0, greySince := 0, poorRounds := 0, blind := 0, toldBlind := false, rich := 0, toldRich := false
    while got < need {
        if StageOver() {
            ctx.over := true
            return newUnits
        }
        if ctx.HasOwnProp("till") && A_TickCount >= ctx.till {
            ctx.why := "time"
            return newUnits
        }
        ready := SlotReady(n)
        if ready && poorRounds < 120 && !EnoughYen(n)
            ready := false, poorRounds++
        if !ready {
            yen := ReadYen(), cost := SlotCost(n)
            room := slotCap.Has(CapKey(n)) && CountPlaced(n) < slotCap[CapKey(n)]
            if yen >= 0 && cost > 0 && yen >= cost && !greySince && CountPlaced(n) >= 1 && !room && ReadYen() >= cost {
                AddLog("Slot " n ": the game won't allow more (" CountPlaced(n) " placed), moving on")
                break
            }
            if !greySince
                greySince := A_TickCount
            blind := (yen < 0 || cost <= 0) ? blind + 1 : 0
            rich := yen >= 0 && cost > 0 && yen >= cost && (!CountPlaced(n) || room) && ReadYen() >= cost ? rich + 1 : 0
            if blind >= 20 || rich >= 3 {
                if rich >= 3 && !toldRich
                    AddLog("Slot " n ": its card looks greyed out, but the yen is plenty (" yen " for " cost "). Trying to place it anyway"), toldRich := true
                else if blind >= 20 && !toldBlind
                    AddLog("Slot " n ": its card looks greyed out, but the yen or its price can't be read. Trying to place it anyway"), toldBlind := true
                blind := 0, rich := 0
            } else if ctx.HasOwnProp("till") {
                if rich || blind {
                    Wait(300)
                    continue
                }
                ctx.why := "yen"
                return newUnits
            } else if ctx.build && A_TickCount - greySince < 360000 {
                NightmareCharmTick()
                Step("build order: waiting for yen to place slot " n (yen >= 0 && cost > 0 ? "  (" yen " / " cost ")" : ""))
                Wait(1000)
                continue
            } else if !ctx.build {
                stuck++
                if stuck >= (got ? lv[2] : lv[3]) {
                    AddLog("Slot " n " stopped at " got "/" need " (not enough yen), moving on")
                    break
                }
                Step("upgrading while waiting to place slot " n)
                UpgradePass(true)
                Wait(1000)
                continue
            }
        }
        greySince := 0
        before := got, misses := 0, tried := 0, attempts := 0, poor := false
        for p in (ctx.HasOwnProp("near") ? [] : goodSpots.Get(CapKey(n), []).Clone()) {
            if got >= need
                break
            key := p.x "," p.y
            if ctx.used.Has(key) || ctx.fails.Get(key "|" n, 0) || NextToUnit(p.x, p.y, CtxFarm(ctx)) || NoPlace(p.x, p.y) || PlaceCut(p.x, p.y) || !CtxFarm(ctx) && InFarmBox(p.x, p.y)
                continue
            if StageOver() {
                ctx.over := true
                return newUnits
            }
            Step("placing slot " n "  (" got "/" need ", where it went last time)")
            if TryPlace(p.x, p.y, n) {
                ctx.used[key] := true
                got++
                u := {x: p.x, y: p.y, slot: n, maxed: false, capped: false, dx: 0, dy: -3, misses: 0, lost: false, farm: CtxFarm(ctx)}
                placedUnits.Push(u), newUnits.Push(u)
                AddLog("Placed slot " n "  (" got "/" need ")")
                if got < need && poorRounds < 120 && !EnoughYen(n) {
                    poor := true
                    break
                }
            } else {
                took := 0
                for u in TakeUnseen(n)
                    newUnits.Push(u), got++, took++, AddLog("Placed slot " n "  (" got "/" need ", found on the map)")
                if !took && poorRounds < 120 && (!EnoughYen(n) || !SlotReady(n)) {
                    poor := true
                    break
                }
                ctx.fails[key "|" n] := 1
                if !SlotRoom(n, 1)
                    return newUnits
            }
        }
        while !poor && got < need && misses < lv[1] && tried < pts.Length {
            here := ctx.cursor, p := pts[here], key := p.x "," p.y
            ctx.cursor := Mod(ctx.cursor, pts.Length) + 1
            tried++
            if ctx.used.Has(key) || ctx.fails.Get(key, 0) >= 2 || NextToUnit(p.x, p.y, CtxFarm(ctx)) || NoPlace(p.x, p.y) || PlaceCut(p.x, p.y) || !CtxFarm(ctx) && InFarmBox(p.x, p.y)
                continue
            if StageOver() {
                ctx.over := true
                return newUnits
            }
            attempts++
            Step("placing slot " n "  (" got "/" need ")")
            if TryPlace(p.x, p.y, n) {
                ctx.used[key] := true
                misses := 0
                got++
                if !ctx.HasOwnProp("near")
                    LearnSpot(n, p)
                u := {x: p.x, y: p.y, slot: n, maxed: false, capped: false, dx: 0, dy: -3, misses: 0, lost: false, farm: CtxFarm(ctx)}
                placedUnits.Push(u), newUnits.Push(u)
                AddLog("Placed slot " n "  (" got "/" need ")")
                if got < need && poorRounds < 120 && !EnoughYen(n) {
                    poor := true
                    break
                }
            } else {
                took := 0
                for u in TakeUnseen(n)
                    newUnits.Push(u), got++, took++, AddLog("Placed slot " n "  (" got "/" need ", found on the map)")
                if !took && poorRounds < 120 && (!EnoughYen(n) || !SlotReady(n)) {
                    poor := true
                    ctx.cursor := here
                    break
                }
                ctx.fails[key] := ctx.fails.Get(key, 0) + 1
                misses++
                if !SlotRoom(n, 1)
                    return newUnits
            }
        }
        if poor && got < need && ctx.HasOwnProp("till") {
            ctx.why := "yen"
            return newUnits
        }
        if poor && got < need {
            poorRounds++, hillFail := 0
            NightmareCharmTick()
            Step("waiting for yen to place slot " n "  (" got "/" need ")")
            Wait(1000)
            continue
        }
        if !attempts && got < need
            ctx.fails := Map(), NdTighter()
        if got < need && !placedUnits.Length && walkedHere && attempts >= lv[1] && !ctx.HasOwnProp("respawned") && !ctx.HasOwnProp("hill") && !ctx.HasOwnProp("near") {
            ctx.respawned := true
            AddLog("Nothing could be placed after walking to the " curMap " spot (wrong map, or the walk went off). Back to spawn, placing from there")
            GoToSpot(curMap, false, true)
            ctx.fails := Map(), ctx.used := Map(), ctx.cursor := 1
            continue
        }
        if got < need && ctx.HasOwnProp("hill") {
            hillFail := got > before ? 0 : hillFail ? hillFail : TickNow()
            if hillFail && TickNow() - hillFail >= 60000 {
                AddLog("Slot " n " (hill unit): no more fit on the hills for a minute, moving on (" got "/" need ")")
                break
            }
        }
        if got < need {
            stuck := got = before ? stuck + 1 : 0
            if stuck >= (got ? lv[2] : lv[3]) {
                total := CountPlaced(n)
                if got && !SlotGone(n) && slotStops.Has(CapKey(n)) && slotStops[CapKey(n)] = total {
                    slotCap[CapKey(n)] := total
                    AddLog("Slot " n " only fits " total " on " curMap ". Placing " total " there from now on")
                } else
                    AddLog("Slot " n " stopped at " got "/" need " (unit limit, no space or not enough yen), moving on")
                if !placedUnits.Length
                    AddLog("Nothing placed. In the game's settings: 'Show Upgrade UI on left' ON, and the upgrade menu must pop up when you place a unit ('Disable Auto-Open Upgrade UI').")
                if !SlotGone(n)
                    slotStops[CapKey(n)] := total
                break
            }
            if ctx.build {
                Step("build order: waiting to place slot " n)
            } else {
                Step("upgrading while waiting to place slot " n)
                UpgradePass(true)
            }
            Wait(1000)
        }
    }
    return newUnits
}

SceneSig() {
    sig := []
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        y := 110
        while y <= 450 {
            x := 160
            while x <= 640 {
                c := scr.GetColor(ox + x, oy + y, 0)
                sig.Push(((c >> 16) & 0xFF) + ((c >> 8) & 0xFF) + (c & 0xFF))
                x += 40
            }
            y += 40
        }
    }
    return sig
}

SigDiff(a, b) {
    if !a.Length || a.Length != b.Length
        return 999
    d := 0
    for i, v in a
        d += Abs(v - b[i])
    return d / a.Length / 3
}

LearnSpot(n, p) {
    list := goodSpots.Has(CapKey(n)) ? goodSpots[CapKey(n)] : (goodSpots[CapKey(n)] := [])
    for q in list
        if q.x = p.x && q.y = p.y
            return
    list.Push({x: p.x, y: p.y})
    if list.Length > 20
        list.RemoveAt(1)
}

global roomBoosts := [], teamLoaded := 0
ElemTeamsOn() => false

ReadRoomBoosts() {
    global roomBoosts
    static shots := 0
    roomBoosts := []
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        x0 := 314, x1 := 462, y0 := 350, y1 := 364
        if Det("Enter", &ex, &ey)
            x0 := Max(0, ex - 3 - 74), x1 := Min(800, ex - 3 + 74)
        cols := []
        x := x0
        while x < x1 {
            hs := [], y := y0
            while y < y1 {
                if (h := ElemHue(scr.GetColor(ox + x, oy + y, 0) & 0xFFFFFF)) >= 0
                    hs.Push(h)
                y++
            }
            cols.Push(hs), x++
        }
        chips := [], c0 := 0, last := 0
        for i, hs in cols {
            if hs.Length >= 2 {
                c0 := c0 ? c0 : i, last := i
            } else if c0 && i - last >= 4
                chips.Push([c0, last]), c0 := 0
        }
        if c0
            chips.Push([c0, last])
        for n, ch in chips {
            w := ch[2] - ch[1] + 1
            if w < 12 || w > 44
                continue
            pale := 0, bright := 0, xx := ch[1]
            while xx <= ch[2] {
                y := y0
                while y < y1 {
                    c := scr.GetColor(ox + x0 + xx - 1, oy + y, 0) & 0xFFFFFF
                    r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
                    if Max(r, g, b) >= 120
                        bright++, pale += Min(r, g, b) >= 150
                    y++
                }
                xx++
            }
            votes := Map(), isPale := bright && pale / bright > 0.25
            loop w
                for h in cols[ch[1] + A_Index - 1] {
                    k := HueElement(h, isPale)
                    votes[k] := (votes.Has(k) ? votes[k] : 0) + 1
                }
            el := "", most := 0
            for k, v in votes
                if v > most
                    el := k, most := v
            pct := -n
            try {
                txt := OCR.FromRect(ox + x0 + ch[1] - 4, oy + y0 - 3, w + 8, y1 - y0 + 6, OcrLang(), {scale: 3, grayscale: true}).Text
                if RegExMatch(StrReplace(StrReplace(txt, "O", "0"), "o", "0"), "\d{2,4}", &m)
                    pct := Integer(m[0])
            }
            roomBoosts.Push({el: el, pct: pct})
        }
        miss := false
        for b in roomBoosts
            miss := miss || b.pct < 0
        if miss && roomBoosts.Length {
            row := ""
            try row := OCR.FromRect(ox + x0 - 4, oy + y0 - 4, x1 - x0 + 8, y1 - y0 + 8, OcrLang(), {scale: 3, grayscale: true}).Text
            nums := [], pos := 1
            row := StrReplace(StrReplace(row, "O", "0"), "o", "0")
            while pos := RegExMatch(row, "(\d{2,4})\s*%", &m, pos)
                nums.Push(Integer(m[1])), pos += m.Len
            if nums.Length = roomBoosts.Length
                for i, b in roomBoosts
                    b.pct := b.pct < 0 ? nums[i] : b.pct
        }
    }
    txt := ""
    for b in roomBoosts
        txt .= (txt = "" ? "" : ", ") b.el (b.pct >= 0 ? " +" b.pct "%" : "")
    AddLog("Room boosts: " (txt != "" ? txt : "none read"))
    if shots < 4 {
        shots++
        SaveDebugShot("room_boosts")
    }
    return roomBoosts
}

ElemHue(c) {
    r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
    mx := Max(r, g, b), mn := Min(r, g, b)
    if mx >= 115 && mx - mn >= mx * 0.5 {
        d := mx - mn
        h := mx = r ? Mod(60 * (g - b) / d + 360, 360) : mx = g ? 60 * (b - r) / d + 120 : 60 * (r - g) / d + 240
        return h
    }
    if Abs(r - g) < 14 && b - r >= 35 && b >= 128
        return 245
    return -1
}

HueElement(h, pale) {
    if h < 45 || h >= 345
        return h >= 300 ? "Rose" : "Fire"
    if h < 75
        return "Light"
    if h < 170
        return "Air"
    if h < 228
        return pale ? "Storm" : "Aqua"
    if h < 300
        return "Dark"
    return "Rose"
}

PickRoomTeam() {
    global teamLoaded, roomBoosts
    if !roomBoosts.Length
        return
    boosts := roomBoosts, roomBoosts := []
    best := 0, bestPct := -999, why := ""
    for b in boosts
        for k, t in cfg["teams"]
            if t.element != "" && t.element = b.el && b.pct > bestPct
                best := k, bestPct := b.pct, why := b.el (b.pct >= 0 ? " +" b.pct "%" : "")
    k := best ? best : cfg["teamDefault"]
    if k = teamLoaded && k = cfg["team"]
        return
    t := cfg["teams"][k]
    Step("loading " t.name " (Units > Teams)")
    if LoadGameTeam(t.game) {
        global slotOne, slotFull
        if k != teamLoaded
            slotOne := Map(), slotFull := Map()
        teamLoaded := k
        UseTeam(k, true)
        AddLog("Loaded " t.name " (" (why != "" ? why : "your default team: the room boosts none of your teams' elements") ")")
    } else {
        teamLoaded := 0
        AddLog("Couldn't load " t.name " in the game (Units > Teams), playing with the team that's on")
        SaveDebugShot("team_load")
    }
}

LoadGameTeam(n) {
    static isGreen := (r, g, b) => g > 150 && r < 130 && b < 130 && g > r + 50
    ReleaseKeys()
    tx := 397, ty := 222, open := false
    loop 2 {
        Keys("k")
        t0 := A_TickCount
        while !open && A_TickCount - t0 < 4000 {
            if ColorShare(372, 215, 422, 229, isGreen) >= 0.3
                open := true
            else if OcrFindWord(100, 70, 600, 380, "i)^teams?$", &tx, &ty)
                open := true
            else
                Wait(300)
        }
        if open
            break
    }
    if !open {
        AddLog("Teams: the Units window didn't open with K")
        return false
    }
    Clk(tx, ty)
    if !WaitFor(() => ColorShare(548, 224, 584, 238, isGreen) >= 0.3 || OcrFindWord(100, 60, 600, 440, "i)switch|^load$", &lx, &ly), 3500, 200) {
        AddLog("Teams: the Switch Team list didn't open")
        CloseTeamWindows()
        return false
    }
    MouseMove 400, 330
    loop 12 {
        SendInput "{WheelUp}"
        Sleep 15
    }
    Wait(600)
    yAt := 231 + (n - 1) * 86, notches := Max(0, Ceil((yAt - 410) / 99))
    loop notches {
        SendInput "{WheelDown}"
        Sleep 60
    }
    if notches
        Wait(900)
    yAt -= notches * 99
    Stale()
    best := -1
    loop 87 {
        y := yAt - 43 + A_Index - 1
        if y < 175 || y > 485
            continue
        if ColorShare(552, y - 2, 580, y + 2, isGreen) >= 0.6 && (best < 0 || Abs(y - yAt) < Abs(best - yAt))
            best := y
    }
    if best < 0 {
        AddLog("Teams: no LOAD button where team " n " should be")
        CloseTeamWindows()
        return false
    }
    Clk(566, best)
    ok := WaitFor(() => ColorShare(280, 440, 525, 474, isGreen) >= 0.04, 2500, 120)
    CloseTeamWindows()
    return ok
}

CloseTeamWindows() {
    Clk(608, 124)
    Wait(500)
    Clk(663, 204)
    Wait(600)
}

BuildMode() => cfg["useBuild"] && cfg["build"].Length
RunBuildOrder(ctx) {
    ctx.build := true
    for i, st in cfg["build"] {
        if StageOver() {
            ctx.over := true
            return
        }
        NightmareCharmTick()
        MultiLeechTick()
        if (why := NdStepSkip(st)) = ""
            st := NdOneStep(st, st.kind = "place" ? CountPlaced(st.slot) : 0, &why)
        if why != "" {
            AddLog("Step " i ": skipped, " why)
            continue
        }
        AddLog("Step " i ": " StepText(st))
        if st.kind = "place" {
            FreeGoneSpots(ctx)
            if st.HasOwnProp("near") && st.near
                newOnes := PlaceNear(ctx, i, st)
            else
                newOnes := PlaceSlot(ctx, st.slot, st.count, st.HasOwnProp("hill") && st.hill, st.HasOwnProp("farm") && st.farm)
            if ctx.over
                return
            if newOnes.Length < st.count
                AddLog("Step " i ": only " newOnes.Length " of " st.count " placed")
            if st.up != 0 && newOnes.Length && !UpgradeGroup(newOnes, st.up) {
                ctx.over := true
                return
            }
        } else if st.kind = "auto" {
            if st.HasOwnProp("manual") && st.manual {
                ManualAbilityStep(i, st)
                if st.HasOwnProp("rep") && st.rep
                    AbilityRepeatAdd(i, st)
            } else
                AutoAbilityStep(i, st)
        } else if st.kind = "prio" {
            PrioStep(i, st)
        } else if st.kind = "hordes" {
            NightmareHordesStep(i, st)
        } else if st.kind = "charm" {
            NightmareCharmStep(i, st)
        } else if st.kind = "walls" {
            NightmareWallsStep(i, st)
        } else if st.kind = "wait" {
            if !WaitStep(st.count) {
                ctx.over := true
                return
            }
        } else {
            list := [], most := st.HasOwnProp("units") && st.units ? st.units : 99
            for u in placedUnits
                if u.slot = st.slot && !UnitGone(u) && list.Length < most
                    list.Push(u)
            if !list.Length
                AddLog("Step " i ": no slot " st.slot " units placed yet, skipping")
            else if !UpgradeGroup(list, st.up) {
                ctx.over := true
                return
            }
        }
    }
    ctx.build := false
    AddLog("Build order done")
    ups := 0
    for st in cfg["build"]
        ups += st.up != 0
    if !ups
        AddLog("Your build order doesn't upgrade anything, so your units stay at level 1. To upgrade units you "
            . "already placed, add an Upgrade step (Build order: switch Place to Upgrade)")
}

StepText(st) {
    if st.kind = "prio"
        return "Set slot " st.slot "'s targeting to " PrioName(st.prio) ", " (st.HasOwnProp("units") && st.units ? "unit " st.units " only" : "all units")
    if st.kind = "auto" && st.HasOwnProp("onSlot") && st.onSlot
        return "Chrollo ability: slot " st.slot " (" (st.HasOwnProp("units") && st.units ? "unit " st.units " only" : "all units") "), then click " (ChrolloMate(st) ? "Account " st.onAcc "'s " : "") "slot " st.onSlot "'s unit " st.onUnit
            . (st.HasOwnProp("rep") && st.rep ? (ChrolloMate(st) ? ", again every " st.repSecs " s until the round ends" : ", tries again every " st.repSecs " s until it works") : "")
    if st.kind = "auto" && st.HasOwnProp("manual") && st.manual
        return "Press E for slot " st.slot "'s ability " st.count " time" (st.count = 1 ? "" : "s") " (Manual), " (st.HasOwnProp("units") && st.units ? "unit " st.units " only" : "all units")
            . (st.HasOwnProp("rep") && st.rep ? ", again every " st.repSecs " s until the round ends" : "")
    if st.kind = "auto"
        return "Turn on slot " st.slot "'s ability (Auto), " (st.HasOwnProp("units") && st.units ? "unit " st.units " only" : "all units")
    if st.kind = "wait"
        return "Wait " st.count " second" (st.count = 1 ? "" : "s")
    if st.kind = "hordes"
        return "Press " (st.count = 3 ? "Yes" : "No") " next to Auto Hordes (Nightmare)"
    if st.kind = "walls"
        return "Walls on your Wall spots: " (st.HasOwnProp("rep") && st.rep ? "again every " st.count " s until VICTORY / DEFEAT" : "once") " (Nightmare)"
    if st.kind = "charm"
        return "Charm " st.slot ": " (st.HasOwnProp("rep") && st.rep ? "click every " st.count " s until VICTORY / DEFEAT" : "click once") " (Nightmare)"
    up := st.up = -2 ? "auto upgrade (the game's)" : st.up < 0 ? "to max" : st.up " time" (st.up = 1 ? "" : "s")
    if st.kind = "place"
        return "Place slot " st.slot " x" st.count (st.HasOwnProp("hill") && st.hill ? (st.HasOwnProp("farm") && st.farm ? " on a hill, outside in" : " on a hill")
            : st.HasOwnProp("farm") && st.farm ? (cfg["pattern"] = "Line" ? " on the farm spots (top row down)" : " on the farm spots (outside in)") : "")
            (st.HasOwnProp("near") && st.near ? " near slot " st.near "'s unit " (st.HasOwnProp("nearUnit") && st.nearUnit ? st.nearUnit : 1) : "") (st.up = 0 ? "" : st.up = -2 ? ", " up : ", upgrade each " up)
    n := st.HasOwnProp("units") ? st.units : 0
    if st.up = -2
        return (n ? "Upgrade " n " unit" (n = 1 ? "" : "s") " of slot " st.slot : "Upgrade slot " st.slot) ": " up
    return n ? "Upgrade " n " unit" (n = 1 ? "" : "s") " of slot " st.slot " " up : "Upgrade slot " st.slot " " up
}

GroupResult(units, done, times) {
    ok := 0, lost := 0, short := 0
    for u in units {
        if u.lost
            lost++
        else if times < 0 ? u.maxed : (done[u] >= times || u.maxed)
            ok++
        else
            short++
    }
    txt := ok " of " units.Length " unit" (units.Length = 1 ? "" : "s") " reached " (times < 0 ? "max" : times " upgrade" (times = 1 ? "" : "s"))
    extra := []
    if short
        extra.Push(short " not there yet")
    if lost
        extra.Push(lost " couldn't be found on the map")
    for i, e in extra
        txt .= (i = 1 ? " (" : ", ") e (i = extra.Length ? ")" : "")
    return txt
}

OverviewUp() => ColorShare(562, 57, 754, 81, OverviewOrange) >= 0.12 && ColorShare(562, 84, 754, 104, OverviewOrange) < 0.05
    && ColorShare(562, 36, 754, 52, OverviewOrange) < 0.05
OverviewOrange(r, g, b) => r >= 220 && g >= 140 && b <= 70
OverviewOpen() {
    if OverviewUp()
        return true
    Keys("f")
    WaitFor(OverviewUp, 1500, 150)
    return OverviewUp()
}
OverviewClose() {
    static offStage := -1
    if offStage = stageStart
        return
    if !OverviewUp() || ColorShare(520, 120, 780, 420, (r, g, b) => r <= 60 && g <= 60 && b <= 80) < 0.5
        return
    Wait(200)
    Stale()
    if !OverviewUp()
        return
    Keys("f")
    if WaitFor(() => !OverviewUp(), 1200, 150)
        return
    Keys("f")
    Wait(400)
    Stale()
    offStage := stageStart
    AddLog("The Unit Overview check doesn't work on this map, it's left alone for this stage")
}
ChromaHist(x1, y1, x2, y2) {
    h := [], n := 0
    loop 36
        h.Push(0)
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        x := x1
        while x < x2 {
            y := y1
            while y < y2 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF, s := r + g + b
                if s >= 60 {
                    h[Min(5, r * 6 // s) * 6 + Min(5, g * 6 // s) + 1] += 1
                    n++
                }
                y += 2
            }
            x += 2
        }
    }
    if n
        for i, v in h
            h[i] := v / n
    return h
}
HistDist(a, b) {
    d := 0
    for i, v in a
        d += Abs(v - b[i])
    return d
}
SlotHists() {
    static hs := [], mark := -1
    if mark != stageStart || !hs.Length {
        mark := stageStart, hs := []
        loop 6 {
            xr := SlotPriceRight(A_Index)
            hs.Push(ChromaHist(xr - 50, 522, xr - 8, 552))
        }
    }
    return hs
}
OverviewCards() {
    cards := [], hs := SlotHists()
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        tops := []
        for i, cx in [546, 676] {
            from := 0, last := -9, y := 88
            while y <= 452 {
                c := scr.GetColor(ox + cx - 12, oy + y, 0)
                if ((c >> 16) & 0xFF) >= 170 && ((c >> 8) & 0xFF) <= 70 && (c & 0xFF) <= 80 {
                    if y - last > 3
                        from := y
                    last := y
                } else if last = y - 1 && last - from >= 3 {
                    yy := Round((from + last) / 2) + 8
                    if yy >= 100 && yy <= 405
                        tops.Push([i, cx, yy])
                }
                y++
            }
        }
        for tp in tops {
            i := tp[1], cx := tp[2], y := tp[3]
            {
                bx := i = 1 ? 597 : 726, by := y + 7
                sr := 0, sg := 0, sb := 0, n := 0, x := bx
                while x < bx + 52 {
                    yy := by
                    while yy < by + 15 {
                        col := scr.GetColor(ox + x, oy + yy, 0)
                        sr += (col >> 16) & 0xFF, sg += (col >> 8) & 0xFF, sb += col & 0xFF, n++
                        yy += 3
                    }
                    x += 3
                }
                r := sr // n, g := sg // n, b := sb // n
                state := Abs(r - g) <= 12 && Abs(g - b) <= 12 ? "max"
                    : (g >= 140 && r <= 120) || (r >= 145 && g >= 125 && b <= 95) ? "ok" : "dim"
                h := ChromaHist(cx + 4, y + 10, cx + 40, y + 36)
                best := 0, bd := 99, second := 99
                for s, sh in hs {
                    d := HistDist(h, sh)
                    if d < bd
                        second := bd, bd := d, best := s
                    else if d < second
                        second := d
                }
                if bd > 0.6 || second - bd < 0.1
                    best := 0
                cards.Push({slot: best, bx: bx + 26, by: by + 7, state: state, lv: OverviewBars(cx, y), cx: cx, cy: y})
            }
        }
    }
    return cards
}
OverviewBars(cx, y) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        best := -1
        for dy in [57, 58, 59, 60, 61] {
            runs := 0, len := 0, seen := 0, x := cx - 8
            while x <= cx + 114 {
                col := scr.GetColor(ox + x, oy + y + dy, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                lit := (g >= 150 && r <= 140) || (r >= 180 && g >= 150 && b <= 90)
                seen += r + g + b >= 60
                if lit
                    len++
                else
                    runs += len >= 4, len := 0
                x++
            }
            runs += len >= 4
            if seen >= 30
                best := Max(best, Min(runs, 12))
        }
        return best
    }
    return -1
}
OverviewTimesSlot(slot, units, times) {
    if !OverviewOpen()
        return OverviewWhy(slot, "it didn't open with F")
    starts := [], lastGain := A_TickCount, presses := 0
    loop {
        if StageOver() {
            OverviewClose()
            return "stage"
        }
        if VoteOnScreen() {
            OverviewClose()
            ClearVote()
            continue
        }
        if !OverviewOpen() {
            Wait(500)
            continue
        }
        ScrollAt(660, 280, -10)
        Wait(300)
        k := 0, open := 0, prevSig := ""
        loop 6 {
            cards := OverviewCards()
            sig := ""
            for c in cards
                sig .= c.slot c.state c.lv ","
            if A_Index > 1 && sig = prevSig
                break
            prevSig := sig
            for c in cards {
                if c.slot != slot
                    continue
                k++
                if starts.Length < k
                    starts.Push(c.lv)
                if c.lv < 0 || starts[k] < 0
                    continue
                goal := starts[k] + times
                n := 0
                while c.state = "ok" && c.lv < goal && n < times + 2 {
                    Clk(c.bx, c.by), presses++, n++, lastGain := A_TickCount
                    was := c.lv, t1 := A_TickCount
                    loop {
                        Wait(250)
                        c.state := OverviewStateAt(c.bx, c.by)
                        c.lv := OverviewBars(c.cx, c.cy)
                        if c.lv > was || c.state != "ok" || A_TickCount - t1 > 1500
                            break
                    }
                }
                open += c.state != "max" && c.lv < goal
            }
            ScrollAt(660, 280, 2)
            Wait(350)
        }
        if !k {
            r := OverviewWhy(slot, "none of its cards looked like slot " slot "'s hotbar picture")
            OverviewClose()
            return r
        }
        if !open {
            for u in units
                u.lvlEst := (u.HasOwnProp("lvlEst") ? u.lvlEst : 0) + times
            OverviewClose()
            AddLog("Slot " slot ": upgraded " times " time" (times = 1 ? "" : "s") " (Unit Overview, " k " unit" (k = 1 ? "" : "s") ")")
            return "done"
        }
        if A_TickCount - lastGain > 150000 {
            OverviewClose()
            AddLog("Slot " slot ": no upgrade went through for 2.5 min (not enough yen?), moving to the next step")
            return "done"
        }
        Step("build order: waiting for yen to upgrade slot " slot " (Unit Overview)")
        Wait(1500)
    }
}

OverviewWhy(slot, why) {
    static told := Map()
    if told.Get(slot, -1) != stageStart {
        told[slot] := stageStart
        AddLog("Slot " slot ": Unit Overview not used (" why "), clicking the units instead")
        SaveDebugShot("overview_" slot)
    }
    return "fail"
}
OverviewMaxSlot(slot, units) {
    if !OverviewOpen()
        return OverviewWhy(slot, "it didn't open with F")
    t0 := A_TickCount, lastGain := A_TickCount, seenAny := false, presses := 0
    loop {
        if StageOver() {
            OverviewClose()
            return "stage"
        }
        if VoteOnScreen() {
            OverviewClose()
            ClearVote()
            continue
        }
        if !OverviewOpen() {
            Wait(500)
            continue
        }
        ScrollAt(660, 280, -10)
        Wait(300)
        open := 0, waiting := 0, prevSig := ""
        loop 6 {
            cards := OverviewCards()
            sig := ""
            for c in cards
                sig .= c.slot c.state ","
            if A_Index > 1 && sig = prevSig
                break
            prevSig := sig
            for c in cards {
                if c.slot != slot
                    continue
                seenAny := true
                k := 0
                while c.state = "ok" && k < 12 {
                    Clk(c.bx, c.by), presses++, k++, lastGain := A_TickCount
                    was := OverviewBars(c.cx, c.cy), t1 := A_TickCount
                    loop {
                        Wait(250)
                        c.state := OverviewStateAt(c.bx, c.by)
                        if c.state != "ok" || OverviewBars(c.cx, c.cy) > was || A_TickCount - t1 > 1500
                            break
                    }
                }
                if c.state = "dim"
                    waiting++
                open += c.state != "max"
            }
            ScrollAt(660, 280, 2)
            Wait(350)
        }
        if !seenAny {
            r := OverviewWhy(slot, "none of its cards looked like slot " slot "'s hotbar picture")
            OverviewClose()
            return r
        }
        if !open {
            for u in units
                u.maxed := true
            OverviewClose()
            AddLog("Slot " slot ": all fully upgraded (Unit Overview, " presses " upgrade" (presses = 1 ? "" : "s") ")")
            return "done"
        }
        if A_TickCount - lastGain > 300000 {
            OverviewClose()
            AddLog("Slot " slot ": no upgrade went through for 5 min (not enough yen?), moving to the next step")
            return "done"
        }
        Step("build order: waiting for yen to upgrade slot " slot " to max (Unit Overview)")
        Wait(1500)
    }
}
OverviewStateAt(cx, cy) {
    sr := 0, sg := 0, sb := 0, n := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        x := cx - 26
        while x < cx + 26 {
            y := cy - 7
            while y < cy + 8 {
                col := scr.GetColor(ox + x, oy + y, 0)
                sr += (col >> 16) & 0xFF, sg += (col >> 8) & 0xFF, sb += col & 0xFF, n++
                y += 3
            }
            x += 3
        }
    }
    if !n
        return "dim"
    r := sr // n, g := sg // n, b := sb // n
    return Abs(r - g) <= 12 && Abs(g - b) <= 12 ? "max" : (g >= 140 && r <= 120) || (r >= 145 && g >= 125 && b <= 95) ? "ok" : "dim"
}

AutoUpgradeState() {
    if ColorShare(150, 341, 198, 345, (r, g, b) => r >= 170 && b >= 200 && g >= 110 && g <= 190) >= 0.5
        return "on"
    if ColorShare(150, 341, 198, 345, (r, g, b) => r >= 55 && r <= 100 && Abs(g - r) <= 15 && Abs(b - r) <= 20) >= 0.5
        return "off"
    return ""
}

AutoUpgradeOn(units) {
    n := 0
    for u in units {
        if StageOver()
            break
        if u.HasOwnProp("lost") && u.lost
            continue
        if !OpenUnit(u) {
            AddLog("Slot " u.slot ": its upgrade panel didn't open, Auto Upgrade not switched on for that unit")
            continue
        }
        s := AutoUpgradeState()
        loop 2 {
            if s = "on"
                break
            Clk(175, 348)
            Wait(400)
            s := AutoUpgradeState()
        }
        if s = "on"
            n++
        else
            AddLog("Slot " u.slot ": Auto Upgrade didn't switch on (its button wasn't seen in the panel)"), SaveDebugShot("auto_upgrade")
        CloseMenuClick()
        Wait(250)
    }
    if units.Length
        AddLog("Slot " units[1].slot ": the game's Auto Upgrade on for " n " of " units.Length " unit" (units.Length = 1 ? "" : "s"))
    return n
}

UpgradeGroup(units, times) {
    if times = -2
        return (AutoUpgradeOn(units), !StageOver())
    if false && units.Length {
        r := times < 0 ? OverviewMaxSlot(units[1].slot, units) : OverviewTimesSlot(units[1].slot, units, times)
        if r = "stage"
            return false
        if r = "done"
            return true
    }
    done := Map(), start := Map(), checked := false
    for u in units
        done[u] := 0, start[u] := u.HasOwnProp("lvlEst") ? u.lvlEst : 0
    lastGainAt := A_TickCount, t0 := A_TickCount
    waitMs := times < 0 ? 300000 : 150000
    limitMs := times < 0 ? 0 : (150000 + times * 20000) * units.Length
    loop {
        left := 0, roundGain := 0
        for u in units {
            if u.maxed || u.lost || (times >= 0 && done[u] >= times)
                continue
            left++
            loop {
                if StageOver()
                    return false
                g := UpgradeUnit(u, times < 0 ? 3 : Min(3, times - done[u]), false, times < 0 ? -1 : start[u] + times)
                done[u] := Max(0, (u.HasOwnProp("lvlEst") ? u.lvlEst : 0) - start[u])
                if !g
                    break
                roundGain += g, lastGainAt := A_TickCount
                if u.maxed || u.lost || (times >= 0 && done[u] >= times)
                    break
            }
        }
        if !left && times >= 0 && !checked {
            checked := true, short := false
            for u in units {
                if u.maxed || u.lost || !start.Has(u)
                    continue
                if !OpenUnit(u)
                    continue
                now := ReadLevel()
                CloseMenuClick()
                Wait(250)
                if now >= 0 && now - start[u] < times {
                    done[u] := Max(0, now - start[u])
                    short := true
                    AddLog("Slot " u.slot ": a unit is at level " now ", not " start[u] + times " yet, upgrading it more")
                }
            }
            if short {
                lastGainAt := A_TickCount
                continue
            }
        }
        if !left {
            ok := 0
            for u in units
                ok += !u.lost && (times < 0 ? u.maxed : done[u] >= times || u.maxed)
            if ok = units.Length
                AddLog("Slot " units[1].slot ": " (times < 0 ? "all fully upgraded" : "upgraded " times " time" (times = 1 ? "" : "s")) (units.Length > 1 ? " (all " units.Length " units)" : ""))
            else
                AddLog("Slot " units[1].slot ": step done. " GroupResult(units, done, times))
            return true
        }
        if limitMs && A_TickCount - t0 > limitMs {
            AddLog("Slot " units[1].slot ": upgrade step took too long, moving to the next step. " GroupResult(units, done, times))
            return true
        }
        if !roundGain {
            if A_TickCount - lastGainAt > waitMs {
                AddLog("Slot " units[1].slot ": no upgrade went through for " Round(waitMs / 60000, 1) " min (not enough yen?), moving to the next step. " GroupResult(units, done, times))
                return true
            }
            NightmareCharmTick()
            Step("build order: waiting for yen to upgrade slot " units[1].slot (times < 0 ? " to max" : ""))
            Wait(800)
        }
    }
}

PlacementPoints() {
    pts := []
    if NightmareMode() && cfg.Get("nmUnitsPath", 0)
        for p in NightmareUnitPathPoints()
            pts.Push(p)
    if cfg["useSpots"] && cfg["spots"].Has(PlaceKey(curMap))
        for p in cfg["spots"][PlaceKey(curMap)] {
            if !SpotIsBox(p)
                pts.Push(p)
            else
                for q in SpotBoxPoints(p)
                    pts.Push(q)
        }
    for p in PatternPoints(cfg["pattern"])
        pts.Push(p)
    extra := []
    yy := 100
    while yy <= 530 {
        xx := 40
        while xx <= 760 {
            if !(xx < 295 && yy < 120) {
                near := false
                for q in pts
                    if (q.x - xx) ** 2 + (q.y - yy) ** 2 < 400 {
                        near := true
                        break
                    }
                if !near
                    extra.Push({x: xx, y: yy})
            }
            xx += 45
        }
        yy += 45
    }
    SortByDistance(extra, 390, 300)
    for p in extra
        pts.Push(p)
    out := []
    for p in pts
        if !(p.x >= 735 && p.y >= 260 && p.y <= 340) && !NoPlace(p.x, p.y)
            && !(NightmareMode() && NightmareNoUnit(p.x, p.y))
            && !PlaceCut(p.x, p.y)
            out.Push(p)
    return out
}

NoPlaceZones() {
    static z := [
        [13, 9, 205, 59],
        [621, 11, 783, 55],
        [642, 56, 794, 136],
        [204, 509, 595, 575],
        [77, 533, 137, 593],
        [6, 553, 49, 595],
        [755, 278, 792, 325]
    ]
    static nd := 0
    if !NewDungeonsMode()
        return z
    if !nd
        nd := z.Clone(), nd.Push(ND_PANEL())
    return nd
}

NoPlace(x, y, pad := 6) {
    for b in NoPlaceZones()
        if x >= b[1] - pad && x <= b[3] + pad && y >= b[2] - pad && y <= b[4] + pad
            return true
    return false
}

PlaceBox() {
    f := StrSplit(MultiVal("placeBox"), ",", " ")
    if f.Length = 4 && IsInteger(f[1]) && IsInteger(f[2]) && IsInteger(f[3]) && IsInteger(f[4])
        return [Integer(f[1]), Integer(f[2]), Integer(f[3]), Integer(f[4])]
    return [180, 150, 600, 450]
}
PlaceBoxSaves(v) {
    out := "", n := 0
    for e in StrSplit(String(v), "|") {
        if !(p := InStr(e, "=")) || n >= 30
            continue
        name := SubStr(Trim(RegExReplace(SubStr(e, 1, p - 1), "[|=,]", " ")), 1, 24)
        box := PlaceBoxText(SubStr(e, p + 1))
        if name = "" || (box = "" && !RegExMatch(SubStr(e, p + 1), "^\s*\d+\s*,\s*\d+\s*,\s*\d+\s*,\s*\d+\s*$"))
            continue
        out .= (n++ ? "|" : "") name "=" (box = "" ? "180,150,600,450" : box)
    }
    return out
}
PlaceBoxText(v) {
    f := StrSplit(String(v), ",", " ")
    if f.Length != 4
        return ""
    for x in f
        if !IsNumber(x)
            return ""
    a := Number(f[1]), b := Number(f[2]), c := Number(f[3]), d := Number(f[4])
    x1 := Max(30, Min(710, Round(Min(a, c)))), y1 := Max(90, Min(480, Round(Min(b, d))))
    x2 := Min(770, Max(x1 + 60, Round(Max(a, c)))), y2 := Min(540, Max(y1 + 60, Round(Max(b, d))))
    return x1 = 180 && y1 = 150 && x2 = 600 && y2 = 450 ? "" : x1 "," y1 "," x2 "," y2
}

PlaceCutText(v) {
    f := StrSplit(String(v), ",", " ")
    if f.Length != 4
        return ""
    for x in f
        if !IsNumber(x)
            return ""
    a := Number(f[1]), b := Number(f[2]), c := Number(f[3]), d := Number(f[4])
    x1 := Max(30, Min(750, Round(Min(a, c)))), y1 := Max(90, Min(520, Round(Min(b, d))))
    x2 := Min(770, Max(x1 + 20, Round(Max(a, c)))), y2 := Min(540, Max(y1 + 20, Round(Max(b, d))))
    return x1 "," y1 "," x2 "," y2
}
PlaceCut(x, y) {
    static last := "", box := ""
    v := cfg.Get("placeCut", "")
    if v != last
        last := v, f := StrSplit(v, ",", " "), box := f.Length = 4 ? [Number(f[1]), Number(f[2]), Number(f[3]), Number(f[4])] : ""
    return IsObject(box) && x >= box[1] && x <= box[3] && y >= box[2] && y <= box[4]
}

PatternPoints(name) {
    cx := 390, cy := 300
    bx := PlaceBox()
    pts := []
    switch name {
        case "Circle":
            for r in [45, 90, 135, 180] {
                n := r = 45 ? 8 : 16
                loop n {
                    ang := (A_Index - 1) * 6.283185 / n
                    pts.Push({x: Round(cx + r * Cos(ang)), y: Round(cy + r * Sin(ang))})
                }
            }
        case "Grid":
            yy := bx[2]
            while yy <= bx[4] {
                xx := bx[1]
                while xx <= bx[3] {
                    pts.Push({x: xx, y: yy})
                    xx += 30
                }
                yy += 30
            }
            SortByDistance(pts, (bx[1] + bx[3]) // 2, (bx[2] + bx[4]) // 2)
        case "Line", "LineTop":
            rows := [], yy := bx[2]
            while yy <= bx[4]
                rows.Push(yy), yy += 30
            order := []
            if name = "LineTop" {
                for y in rows
                    order.Push(y)
            } else {
                m := (rows.Length + 1) // 2
                loop rows.Length - m + 1
                    order.Push(rows[m + A_Index - 1])
                loop m - 1
                    order.Push(rows[m - A_Index])
            }
            for y in order {
                xx := bx[1]
                while xx <= bx[3] {
                    pts.Push({x: xx, y: y})
                    xx += 30
                }
            }
        case "Random":
            loop 300 {
                if pts.Length >= 45
                    break
                p := {x: Random(cx - 200, cx + 200), y: Random(cy - 150, cy + 150)}
                ok := true
                for q in pts
                    if (p.x - q.x) ** 2 + (p.y - q.y) ** 2 < 1600 {
                        ok := false
                        break
                    }
                if ok
                    pts.Push(p)
            }
        default:
            dirs := [[1, 0], [0, 1], [-1, 0], [0, -1]]
            xx := cx, yy := cy, len := 1, dir := 0
            pts.Push({x: xx, y: yy})
            while pts.Length < 81 {
                loop 2 {
                    loop len {
                        xx += dirs[dir + 1][1] * 40, yy += dirs[dir + 1][2] * 40
                        pts.Push({x: xx, y: yy})
                    }
                    dir := Mod(dir + 1, 4)
                }
                len++
            }
    }
    if name != "Grid" && name != "Line" && name != "LineTop" {
        sx := (bx[3] - bx[1]) / 420, sy := (bx[4] - bx[2]) / 300, mx := (bx[1] + bx[3]) / 2, my := (bx[2] + bx[4]) / 2
        if sx != 1 || sy != 1 || mx != cx || my != cy
            for p in pts
                p.x := Round(mx + (p.x - cx) * sx), p.y := Round(my + (p.y - cy) * sy)
    }
    out := []
    for p in pts {
        if p.x < 30 || p.x > 770 || p.y < 90 || p.y > 540
            continue
        if p.x < 295 && p.y < 120
            continue
        if NoPlace(p.x, p.y)
            continue
        if PlaceCut(p.x, p.y)
            continue
        if p.x >= 655 && p.y >= 135 && p.y <= 260
            continue
        out.Push(p)
    }
    return out
}

SortByDistance(arr, cx, cy) {
    loop arr.Length - 1 {
        i := A_Index + 1
        item := arr[i]
        dc := (item.x - cx) ** 2 + (item.y - cy) ** 2
        j := i - 1
        while j >= 1 && (arr[j].x - cx) ** 2 + (arr[j].y - cy) ** 2 > dc {
            arr[j + 1] := arr[j]
            j--
        }
        arr[j + 1] := item
    }
}

SlotReady(n) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        barShown := false, mine := 0
        loop 6 {
            bright := 0, dim := 0, x0 := SlotPriceRight(A_Index) - 40, y := 546
            while y <= 558 {
                x := x0
                while x <= x0 + 42 {
                    col := scr.GetColor(ox + x, oy + y, 0)
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    if r >= 215 && g >= 170 && b <= 110
                        bright++
                    else if r >= 90 && g >= r * 0.6 && b <= r * 0.5
                        dim++
                    x++
                }
                y++
            }
            if bright + dim >= 32
                barShown := true
            if A_Index = n
                mine := bright
        }
        return barShown ? mine >= 8 : EnoughYen(n)
    }
    return true
}

EnoughYen(n) {
    cost := SlotCost(n)
    if cost <= 0
        return true
    y := ReadYen()
    return y < 0 || y >= cost
}

SlotCost(n) {
    global slotPrice
    if slotPrice.Has(n)
        return slotPrice[n]
    v := ReadYellowNumber(SlotPriceRight(n) - 42, 543, 46, 18)
    if v >= 0 {
        v := String(v)
        if SubStr(v, -1) != "0" && SubStr(v, -2, 1) = "0"
            v := SubStr(v, 1, -1)
        if StrLen(v) >= 2 && StrLen(v) <= 7 {
            slotPrice[n] := Integer(v)
            return slotPrice[n]
        }
    }
    return -1
}

ReadYen() => ReadYellowNumber(300, 484, 220, 26)

ReadYellowNumber(x, y, w, h) {
    txt := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        yel := [], rowCnt := []
        loop h {
            j := A_Index - 1, row := [], n := 0
            loop w {
                col := scr.GetColor(ox + x + A_Index - 1, oy + y + j, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                isY := (r >= 200 && g >= 140 && b <= 110 && r - b >= 120) ? 1 : 0
                row.Push(isY), n += isY
            }
            yel.Push(row), rowCnt.Push(n)
        }
        b1 := 0, b2 := -1, s := 0
        loop h + 1 {
            i := A_Index
            if i <= h && rowCnt[i] >= 2 {
                if !s
                    s := i
            } else if s {
                if (i - 1) - s > b2 - b1
                    b1 := s, b2 := i - 1
                s := 0
            }
        }
        if !b1 || b2 - b1 < 4
            return -1
        bh := b2 - b1 + 1
        occ := []
        loop w {
            c := A_Index, hit := 0
            loop bh
                if yel[b1 + A_Index - 1][c] {
                    hit := 1
                    break
                }
            occ.Push(hit)
        }
        blobs := [], c := 1
        while c <= w {
            if !occ[c] {
                c++
                continue
            }
            st := c
            while c <= w && (occ[c] || (c + 1 <= w && occ[c + 1]))
                c++
            top := 0, bot := 0
            loop bh {
                rr := A_Index
                loop c - st {
                    if yel[b1 + rr - 1][st + A_Index - 1] {
                        if !top
                            top := rr
                        bot := rr
                        break
                    }
                }
            }
            blobs.Push({a: st, z: c - 1, ht: bot - top + 1})
        }
        if !blobs.Length
            return -1
        tall := 0
        for bl in blobs
            tall := Max(tall, bl.ht)
        c1 := 0, c2 := 0
        for bl in blobs
            if bl.ht >= tall * 0.7 {
                if !c1
                    c1 := bl.a
                c2 := bl.z
            }
        topRows := Max(2, Floor(bh * 0.35))
        while c2 > c1 {
            hitTop := false
            loop topRows
                if yel[b1 + A_Index - 1][c2] {
                    hitTop := true
                    break
                }
            if hitTop
                break
            c2--
        }
        k := 4, pad := 6
        pw := (c2 - c1 + 1 + 2 * pad) * k, ph := (bh + 2 * pad) * k
        pix := Buffer(pw * ph * 4, 0xFF)
        loop bh {
            yy := A_Index - 1, row := yel[b1 + yy]
            loop c2 - c1 + 1 {
                xx := A_Index - 1
                if row[c1 + xx] {
                    loop k {
                        base := (((yy + pad) * k + A_Index - 1) * pw + (xx + pad) * k) * 4
                        loop k
                            NumPut("uint", 0xFF000000, pix, base + (A_Index - 1) * 4)
                    }
                }
            }
        }
        bi := Buffer(40, 0)
        NumPut("uint", 40, bi, 0), NumPut("int", pw, bi, 4), NumPut("int", -ph, bi, 8)
        NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
        hbm := DllCall("CreateDIBSection", "ptr", 0, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
        if !hbm
            return -1
        DllCall("RtlMoveMemory", "ptr", bits, "ptr", pix, "uptr", pw * ph * 4)
        try txt := OCR.FromBitmap(hbm, OcrLang()).Text
        DllCall("DeleteObject", "ptr", hbm)
    }
    for pair in [["O", "0"], ["o", "0"], ["D", "0"], ["l", "1"], ["I", "1"], ["|", "1"], ["S", "5"], ["B", "8"]]
        txt := StrReplace(txt, pair[1], pair[2])
    txt := RegExReplace(txt, "\s+")
    if RegExMatch(txt, "\d[\d,.]{0,9}", &m) {
        v := RegExReplace(m[0], "[^\d]")
        if StrLen(v) >= 1 && StrLen(v) <= 9
            return Integer(v)
    }
    return -1
}

NextToUnit(x, y, farm := false) {
    room := MoreRoomOn(), big := room && farm, gap := NdGap()
    for u in placedUnits {
        if UnitGone(u)
            continue
        r := big || room && (u.HasOwnProp("farm") && u.farm || u.HasOwnProp("slot") && FarmSlot(u.slot)) ? 40 : 22
        r := Max(r, gap)
        if (u.x - x) ** 2 + (u.y - y) ** 2 < r ** 2
            return true
    }
    return false
}
MoreRoomOn() => true

global nmDefSpots := []
NearDefense(x, y, r := 10) {
    for p in nmDefSpots
        if (p[1] - x) ** 2 + (p[2] - y) ** 2 < r ** 2
            return true
    return false
}
CtxFarm(ctx) => ctx.HasOwnProp("farm") && ctx.farm ? 1 : 0

NearUnit(x, y, r) {
    for u in placedUnits
        if !UnitGone(u) && (u.x - x) ** 2 + (u.y - y) ** 2 < r ** 2
            return true
    return false
}

TryPlace(x, y, slot) {
    global autoOpenSeen, autoOpenOff, clickOpened
    static told := Map()
    if NoPlace(x, y) {
        if !told.Has(x "," y)
            told[x "," y] := 1, AddLog("Not placing at " x "," y ": that's on a button or the unit bar")
        return false
    }
    if NearDefense(x, y)
        return false
    if y < 180 && x > 290 && x < 560 && MultiFarming() && Det("VoteStart")
        return false
    CardsPause()
    ClearVote()
    votes0 := foolVotes
    yen0 := ReadYen()
    if VoteOnScreen() {
        Wait(500)
        return false
    }
    ClosePanel()
    OverviewClose()
    if PlayerCardUp()
        ClosePlayerCard()
    loop 2 {
        if !UnitMenuOpen()
            break
        CloseMenuClick()
        Wait(250)
        Stale()
    }
    Keys(String(slot))
    Sleep PlaceLightning() ? 100 : 200
    Stale()
    if (n0 := HeldCount(slot, &most)) >= 0 && n0 >= most {
        Keys("q")
        HeldAtLimit(slot, most)
        return false
    }
    if VoteOnScreen() {
        Keys("q")
        ClearVote()
        return false
    }
    Clk(x, y)
    turbo := PlaceTurbo(), zap := PlaceLightning()
    dryRead := CountPlaced(slot) < 1 && Mod(placeUnsure.Has(slot) ? placeUnsure[slot].Length : 0, 3) = 2
    quick := false, t1 := A_TickCount, lookMs := zap ? LightningLookMs() : autoOpenOff || turbo ? 1000 : MenuWaitMs(Max(2000, PlaceTimeout()))
    redNext := turbo || zap ? 999999 : 900
    while A_TickCount - t1 < lookMs {
        Sleep 60
        Stale()
        if A_TickCount - t1 >= redNext && (FoolMode() || CountPlaced(slot) >= 1 || dryRead) && !NewMenu() {
            redNext += 1000
            if PlaceRefused(slot) {
                Keys("q")
                return false
            }
        }
        if Mod(A_Index, 4) = 0 && VoteOnScreen() {
            Keys("q")
            ClearVote()
            return false
        }
        if NewMenu() {
            MenuSeen(A_TickCount - t1)
            quick := !IsSummonMenu()
            if quick {
                Sleep zap ? 120 : 250
                Stale()
            }
            break
        }
    }
    if !quick
        Keys("q")
    refusals := false
    if refusals {
        Sleep 120
        if PlaceRefused(slot)
            return false
    }
    how := ""
    if quick || WaitUnitMenu(zap ? 150 : autoOpenOff || turbo ? 300 : Max(300, PlaceTimeout() - lookMs)) {
        how := "auto"
        if !quick
            MenuSeen(A_TickCount - t1)
    } else if (refusals || CountPlaced(slot) >= 1 || dryRead || (turbo || zap) && FoolMode()) && PlaceRefused(slot)
        return false
    else if (!autoOpenSeen || autoOpenOff) && !NearUnit(x, y, 22) {
        Clk(x, y)
        if WaitUnitMenu(700)
            how := "click"
    }
    if how = "" && (foolVotes != votes0 || VoteOnScreen()) {
        ClearVote()
        Wait(400)
        Stale()
        if !VoteOnScreen() && !NearUnit(x, y, 12) {
            Clk(x, y)
            if WaitUnitMenu(900)
                how := "click"
        }
    }
    if how = "" && yen0 > 0 && (cost := SlotCost(slot)) > 0 {
        yen1 := ReadYen()
        if yen1 >= 0 && yen0 - yen1 >= cost * 0.7 && !NearUnit(x, y, 12) {
            Clk(x, y)
            if WaitUnitMenu(900)
                how := "click"
            else {
                static toldYen := false
                if !toldYen
                    toldYen := true, AddLog("Slot " slot ": its menu didn't show, but the yen went down by its price (" yen0 " to " yen1 "): counted as placed")
                return true
            }
        }
    }
    if how != "" {
        nm := NewMenu()
        lvl := nm ? 0 : ReadLevel()
        if nm && (mName := MenuUnitName()) != "" && !(slotMenuName.Has(slot) && NameAlike(mName, slotMenuName[slot])) {
            for s, sn in slotMenuName
                if s != slot && NameSame(mName, sn) {
                    static toldOther := Map()
                    if A_TickCount - toldOther.Get(slot, -60000) > 60000 {
                        toldOther[slot] := A_TickCount
                        AddLog("Slot " slot ": the menu that opened says '" mName "', which looks like slot " s "'s unit ('" sn "'), so it wasn't counted")
                    }
                    CloseMenuClick()
                    Wait(200)
                    return false
                }
        }
        if IsDefenseMenu() {
            nmDefSpots.Push([x, y])
            CloseMenuClick()
            Wait(200)
            return false
        }
        if nm ? NearUnit(x, y, 12) : (lvl > 0 || MaxShown()) {
            if !NearUnit(x, y, 45) {
                AddLog("Slot " slot ": a menu opened (" (lvl > 0 ? "level " lvl : "MAX") ") but no counted unit is near, treated as not placed")
                SaveDebugShot("odd_menu")
            }
            CloseMenuClick()
            Wait(200)
            return false
        }
        if how = "auto"
            autoOpenSeen := true, autoOpenOff := false
        else if !autoOpenSeen && ++clickOpened = 2 && !autoOpenOff {
            autoOpenOff := true
            AddLog("The unit menu doesn't open by itself after placing, so the macro clicks each new unit. Faster: in the game's settings, set 'Disable Auto-Open Upgrade UI' so the menu pops up when you place a unit")
        }
        if nm && !slotMenuName.Has(slot) && StrLen(name := (IsSet(mName) && mName != "" ? mName : MenuUnitName())) >= 3
            slotMenuName[slot] := name
        CheckAbility()
        CloseMenuClick()
        return true
    }
    if SettingsInTheWay()
        return false
    if n0 >= 0 {
        Keys(String(slot))
        Sleep 200
        Stale()
        n := HeldCount(slot, &most)
        Keys("q")
        if n > n0 {
            static toldCount := false
            if !toldCount
                toldCount := true, AddLog("Slot " slot ": its menu didn't show, but the game's count over its card went from " n0 " to " n " (of " most "): counted as placed")
            return true
        }
    }
    if !placeUnsure.Has(slot)
        placeUnsure[slot] := []
    placeUnsure[slot].Push({x: x, y: y, at: A_TickCount})
    return false
}

FindUnseen(slot, k, maxLook := 8) {
    found := 0, list := placeUnsure.Get(slot, []), i := list.Length, looked := 0
    while k > 0 && i >= 1 && looked < maxLook {
        p := list[i], i--
        if NearUnit(p.x, p.y, 15)
            continue
        looked++
        if !UnitHereIs(slot, p.x, p.y)
            continue
        list.RemoveAt(i + 1)
        u := {x: p.x, y: p.y, slot: slot, maxed: false, capped: false, dx: 0, dy: -3, misses: 0, lost: false}
        placedUnits.Push(u), unseenFound.Push(u), k--, found++
    }
    return found
}

UnitHereIs(slot, x, y) {
    ClearVote()
    if UnitMenuOpen()
        CloseMenuClick(), Wait(200)
    Clk(x, y)
    ok := false
    if WaitUnitMenu(Max(700, PlaceTimeout())) && NewMenu() && !IsSummonMenu() {
        nm := MenuUnitName()
        ok := nm = "" || (slotMenuName.Has(slot) ? NameAlike(nm, slotMenuName[slot]) : !OtherSlotName(nm, slot))
    }
    if UnitMenuOpen()
        CloseMenuClick(), Wait(200)
    return ok
}

TakeUnseen(slot) {
    global unseenFound
    out := [], keep := []
    for u in unseenFound {
        if u.slot = slot
            out.Push(u)
        else
            keep.Push(u)
    }
    unseenFound := keep
    return out
}

PlaceRefused(slot) {
    global mapFull
    static toldMsg := false, toldFull := -1, lastAt := 0, lastSlot := 0
    msg := LimitMessage(&said)
    if msg = ""
        return false
    if RegExMatch(said, "i)\bh[e3]r[e3]\b") && !RegExMatch(said, "i)m[o0]re\s*th|th[ae]n\s*\d|un[il1]que|[il1]ts\s*k[il1]nd|m[a@]x\W{0,2}\s*p[l1I]|p[l1I]acement\s*(l[il1]m|reach|max)")
        return false
    if slot != lastSlot && A_TickCount - lastAt < 4000
        return false
    lastAt := A_TickCount, lastSlot := slot
    if msg = "unique" {
        have := CountPlaced(slot)
        if have < 1 {
            found := FindUnseen(slot, 1)
            have := 1
            AddLog("Slot " slot ": unique unit, already placed (its menu didn't show in time)" (found ? ", found where it is" : ""))
        }
        slotCap[CapKey(slot)] := have, slotFull[slot] := stageStart
        static toldUnique := Map()
        if !toldUnique.Has(slot)
            toldUnique[slot] := true, AddLog("Slot " slot " is a unique unit: the game allows " have " of it, placing no more")
        return true
    }
    if msg = "limit" && !toldMsg {
        toldMsg := true
        AddLog("The game said: " RegExReplace(Trim(said), "\s+", " "))
    }
    msgTxt := RegExMatch(said, "i)c[a@]nn[o0]t|nn[o0]t\s*pl|can.t\s*pl|m[o0]re\s*th", &mp) ? SubStr(said, mp.Pos) : said
    most := RegExMatch(msgTxt, "i)(?:t{1,3}h?|\Wh)[ae]n\s*(\d[\dOo]?)", &mm) ? Integer(RegExReplace(mm[1], "[Oo]", "0")) : 0
    mapWords := RegExMatch(msgTxt, "i)sell|weaker|make\s*r|r[o0][o0]m\b|un[il1]ts")
    if most >= 10 && !mapWords
        most := Integer(SubStr(most, 1, 1))
    thisUnit := !mapWords && (RegExMatch(msgTxt, "i)th[il1]s\s*un[il1]t|of\s*th[il1]s|of\s*the\s*un|un[il1]t(?![s5])") || most && most < 10
        || RegExMatch(msgTxt, "i)m[o0]re\s*th|nn[o0]t\s*pl|place\s*m[o0]re|m[a@]x\W{0,2}\s*p[l1I]\w*c|p[l1I]acement\s*(l[il1]m|reach|max)"))
    if msg = "limit" && !thisUnit {
        if true {
            static toldEarly := -1
            if toldEarly != stageStart {
                toldEarly := stageStart
                AddLog("Red text read (" SubStr(RegExReplace(Trim(said), "\s+", " "), 1, 70) ") with " placedUnits.Length " units down: not taken as the map being full")
            }
            return false
        }
        mapFull := A_TickCount
        if toldFull != stageStart {
            toldFull := stageStart
            most := RegExMatch(said, "(\d+)\s*un", &mm) ? mm[1] : ""
            AddLog("The map is full" (most != "" ? " (the game allows " most " units, summons count too)" : "")
                . ". Upgrading instead; trying to place again every minute in case room opens up")
        }
        return true
    }
    if msg = "limit" {
        have := CountPlaced(slot)
        if most > have {
            slotCap[CapKey(slot)] := most
            found := FindUnseen(slot, most - have)
            if !have && !found
                AddLog("Slot " slot ": the game says " most " of this unit are down already, but none of this slot's were seen or found. "
                    . "Is the same unit in another slot too? Its copies count for the limit. Placing no more of it this stage")
            else
                AddLog("Slot " slot ": the game allows " most " of this unit. " most - have " of them got placed without the macro seeing it"
                    . " (the unit's menu didn't show in time)" (found ? ": found where " (found = 1 ? "it is" : "they are") ", upgrading " (found = 1 ? "it" : "them") " too" : "")
                    . (found < most - have ? ". Set Placement speed slower in Settings" : ""))
        } else if have {
            list := placeUnsure.Get(slot, []), found := 0
            if list.Length && A_TickCount - list[list.Length].at < 15000
                found := FindUnseen(slot, 1, 3)
            AddLog("Slot " slot ": the game says no more of this unit (" have + found " placed"
                . (found ? ", 1 of them without its menu showing: found where it is, upgrading it too" : "") "), placing no more this stage")
        } else
            AddLog("Slot " slot ": the game says no more of this unit, but none were seen being placed. "
                . "Placing it again next stage (if this keeps happening: Placement speed slower in Settings)")
        slotFull[slot] := stageStart
        return true
    }
    return false
}

LimitMessage(&txt := "") {
    if FT(&ux, &uy, 60, 400, 600, 570, 0.15, 0.10, UniquePopup) {
        txt := "Unique units may not be placed with others of its kind"
        return "unique"
    }
    red := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        scr := FindText()
        yy := 60
        while yy <= 500 {
            xx := 150
            while xx <= 650 {
                col := scr.GetColor(ox + xx, oy + yy, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if r >= 200 && g <= 90 && b <= 100
                    red++
                xx += 3
            }
            yy += 3
        }
    }
    txt := ""
    if red < 40
        return ""
    static limitWords := "i)un[il1]que|[il1]ts\s*k[il1]nd|c[a@]nn[o0]t|can.t\s*pl|m[o0]re\s*th|rn[o0]re\s*th|th[ae]n\s*\d+\s*un|sell\s*s|make\s*r[o0]|weaker|m[a@]x\W{0,2}\s*p[l1I]\w*c|p[l1I]acement\s*(l[il1]m|reach|max)"
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 100, oy + 60, 600, 450, OcrLang(), {scale: 2, grayscale: true}).Text
        if !RegExMatch(txt, limitWords)
            txt .= " " OCR.FromRect(ox + 100, oy + 70, 600, 110, OcrLang(), {scale: 3, grayscale: true}).Text
        if !RegExMatch(txt, limitWords)
            txt .= " " OCR.FromRect(ox + 100, oy + 440, 600, 50, OcrLang(), {scale: 3, grayscale: true}).Text
    }
    if RegExMatch(txt, "i)un[il1]que|[il1]ts\s*k[il1]nd|w[il1]th\s*[o0]thers")
        return "unique"
    if RegExMatch(txt, limitWords)
        return "limit"
    return ""
}

PlaceTurbo() => cfg.Has("placeTurbo") && cfg["placeTurbo"]
PlaceLightning() => cfg.Get("placeSpeed", 1) = 8
LightningLookMs() {
    slow := 0
    for t in menuTimes
        slow := Max(slow, t)
    return Min(1000, Max(500, slow + 250))
}
FastPlaceOn() => !cfg.Has("fastPlace") || cfg["fastPlace"]

MenuSeen(ms) {
    global menuTimes
    menuTimes.Push(ms)
    while menuTimes.Length > 5
        menuTimes.RemoveAt(1)
}
MenuWaitMs(oldMs) {
    if !FastPlaceOn() || menuTimes.Length < 2
        return oldMs
    slow := 0
    for t in menuTimes
        slow := Max(slow, t)
    return Min(oldMs, Max(800, slow + 500))
}

PlaceTimeout() {
    static speeds := [1000, 1500, 2000, 2500, 3000, 4000, 5000, 500]
    i := cfg["placeSpeed"]
    return (i >= 1 && i <= speeds.Length) ? speeds[i] : 2000
}

global menuLoose := false
MenuParts() => MenuButtons() || Det("UnitExit") || ReadLevel() >= 0 || MaxShown() || FT(&fx, &fy, 171, 348, 337, 447, 0, 0, UnitExistence)

MenuButtons() {
    if NewMenu()
        return true
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        cn := 0, cx := 0, cy := 0, rn := 0, rx := 0, ry := 0, gn := 0, gx := 0, gy := 0
        y := 330
        while y <= 400 {
            x := 15
            while x <= 320 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if r <= 70 && g >= 170 && b >= 200
                    cn++, cx += x, cy += y
                else if r >= 150 && g <= 50 && b <= 50
                    rn++, rx += x, ry += y
                else if r <= 90 && g >= 170 && b <= 60
                    gn++, gx += x, gy += y
                x += 3
            }
            y += 3
        }
        if cn < 40 || rn < 30 || gn < 60
            return false
        cx /= cn, cy /= cn, rx /= rn, ry /= rn, gx /= gn, gy /= gn
        return cx < 120 && cx < rx && rx < gx && gx > 160 && Abs(cy - ry) <= 12 && Abs(gy - ry) <= 14
    }
    return false
}

WaitUnitMenu(timeout) {
    global menuLoose
    static partsSeen := false, colourOnly := 0, newMenuSeen := false
    Wait(300)
    t0 := A_TickCount, n := 0, colourHit := false
    while A_TickCount - t0 < timeout {
        Chk()
        FocusRoblox()
        if Mod(n, 2) = 0 {
            Stale()
            if NewMenu() {
                partsSeen := true, colourOnly := 0, newMenuSeen := true
                return !IsSummonMenu()
            }
        }
        if newMenuSeen {
            Sleep 25
            n++
            continue
        }
        if PixelSearch(&px, &py, 178, 309, 305, 336, 0x000000, 12)
            && (PixelSearch(&px, &py, 192, 244, 237, 400, 0xFFFFFF, 12) || PixelSearch(&px, &py, 192, 244, 237, 400, 0xFFC806, 20)) {
            Stale()
            colourHit := true
            if MenuParts() {
                partsSeen := true, colourOnly := 0
                return !IsSummonMenu()
            }
            if menuLoose
                return !IsSummonMenu()
        }
        if Mod(++n, 4) = 0 {
            Stale()
            if MenuButtons() || ReadLevel() >= 0 || MaxShown() {
                partsSeen := true, colourOnly := 0
                return !IsSummonMenu()
            }
        }
        Sleep 25
    }
    if colourHit && !partsSeen && !menuLoose && !newMenuSeen && ++colourOnly >= 6 {
        menuLoose := true
        AddLog("The unit menu's buttons aren't recognised on this PC, going by its colours instead")
        SaveDebugShot("unit_menu")
    }
    return false
}

UnitMenuOpen() {
    try {
        FocusRoblox()
        if NewMenu()
            return !IsSummonMenu()
        if PixelSearch(&px, &py, 178, 309, 305, 336, 0x000000, 12)
            && (PixelSearch(&px, &py, 192, 244, 237, 400, 0xFFFFFF, 12) || PixelSearch(&px, &py, 192, 244, 237, 400, 0xFFC806, 20))
            return !IsSummonMenu()
        Stale()
        return (ReadLevel() >= 0 || MaxShown()) && !IsSummonMenu()
    }
    return false
}

global slotMenuName := Map()
MenuUnitName() {
    t := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + 10, oy + 226, 150, 22, OcrLang(), {scale: 3, grayscale: true}).Text
    }
    return Trim(RegExReplace(StrLower(t), "[^a-z ]+", " "))
}
NameAlike(a, b) {
    wa := StrSplit(Trim(a), " ")[1], wb := StrSplit(Trim(b), " ")[1]
    if StrLen(wa) < 3 || StrLen(wb) < 3
        return true
    return InStr(wa, wb) || InStr(wb, wa) || Levenshtein(wa, wb) <= Max(1, StrLen(wb) // 4)
}
NameSame(a, b) {
    a := RegExReplace(a, "[^a-z]"), b := RegExReplace(b, "[^a-z]")
    short := Min(StrLen(a), StrLen(b))
    if short < 4
        return false
    if InStr(a, b) || InStr(b, a)
        return short >= 5
    return Levenshtein(a, b) <= Max(1, short // 4)
}
MaxIsThisUnit(slot) {
    if !NewMenu()
        return true
    nm := MenuUnitName()
    if nm = ""
        Sleep(200), nm := MenuUnitName()
    if RegExMatch(nm, "^abys|\b(eel|eels|jel+y)\b") && !RegExMatch(nm, "elys|lyss")
        return false
    if nm = ""
        return !RegExMatch(NewMenuLabel(), "[\[\(]\s*[0oO]\s*[\]\)]")
    if !slotMenuName.Has(slot)
        return true
    return !OtherSlotName(nm, slot)
}
OtherSlotName(nm, slot) {
    for s, sn in slotMenuName
        if s != slot && NameSame(nm, sn) && !(slotMenuName.Has(slot) && NameAlike(nm, slotMenuName[slot]))
            return s
    return 0
}
WrongUnitMenu(slot) {
    if !NewMenu() || !slotMenuName.Has(slot)
        return false
    nm := MenuUnitName()
    if nm = "" || NameAlike(nm, slotMenuName[slot]) || !OtherSlotName(nm, slot)
        return false
    static toldAt := Map()
    if A_TickCount - toldAt.Get(slot, -60000) > 60000 {
        toldAt[slot] := A_TickCount
        AddLog("Slot " slot ": a click opened another unit's menu (" nm ", not " slotMenuName[slot] "), trying again")
    }
    return true
}
OpenUnit(u) {
    static around := [[0, -3], [0, -11], [0, -19], [-8, -8], [8, -8], [0, 5], [-8, -16], [8, -16], [0, -27]]
    ClearVote()
    if UnitMenuOpen() {
        CloseMenuClick()
        WaitFor(() => !UnitMenuOpen(), 1200, 100)
    }
    if PlayerCardUp()
        ClosePlayerCard()
    tries := [[u.dx, u.dy]]
    for o in around
        if o[1] != u.dx || o[2] != u.dy
            tries.Push(o)
    covered := false
    for o in tries {
        if covered && MaxShown() && IsSummonMenu() {
            CloseMenuClick()
            Sleep(250)
        }
        Clk(u.x + o[1], u.y + o[2])
        if WaitUnitMenu(A_Index = 1 ? 1300 : 1000) || (Sleep(250), UnitMenuOpen()) || (Stale(), (MaxHere()) && !IsSummonMenu()) {
            if WrongUnitMenu(u.slot) {
                CloseMenuClick()
                Sleep(250)
                continue
            }
            if A_Index > 1 {
                u.offMiss := (u.HasOwnProp("offMiss") ? u.offMiss : 0) + 1
                if u.offMiss >= 2 {
                    if !u.HasOwnProp("told")
                        AddLog("Slot " u.slot ": the unit sits a bit off its spot, clicking " (o[2] < 0 ? -o[2] "px higher" : o[2] "px lower") (o[1] ? " and " Abs(o[1]) "px " (o[1] < 0 ? "left" : "right") : "") " from now on"), u.told := true
                    u.dx := o[1], u.dy := o[2], u.offMiss := 0
                }
            } else
                u.offMiss := 0
            u.misses := 0, u.hit := o
            return true
        }
        if !covered && MaxShown() && IsSummonMenu()
            covered := true
    }
    if covered {
        CloseMenuClick()
        if !u.HasOwnProp("eelTold")
            u.eelTold := true, AddLog("Slot " u.slot ": a summon (Abyssal Eel) or a defense (Decoy...) is over this unit, trying it again later")
        return false
    }
    Stale()
    if (MaxHere()) && !IsSummonMenu() && !WrongUnitMenu(u.slot)
        return true
    static toldAt := -60000
    if A_TickCount - toldAt > 60000 {
        toldAt := A_TickCount
        AddLog("Slot " u.slot ": its menu didn't open at " u.x "," u.y " (menu " (NewMenu() ? "seen" : "not seen") ", summon " (IsSummonMenu() ? "yes" : "no") ")")
        SaveDebugShot("open_miss")
    }
    u.misses++
    if u.misses >= 3 {
        u.lost := true
        AddLog("Slot " u.slot ": can't find this unit at " u.x "," u.y " any more, leaving it")
        SaveDebugShot("unit_missing")
    }
    ClickAway()
    return false
}

PanelOpen() => ColorShare(615, 524, 705, 548, IsReddish) >= 0.5 && ColorShare(560, 80, 770, 96, IsTitleOrange) >= 0.1

IsTitleOrange(r, g, b) => r >= 200 && g >= 120 && g <= 200 && b <= 60

ClosePanel() {
    if !PanelOpen()
        return
    Clk(660, 536)
    WaitFor(() => !PanelOpen(), 1000, 100)
}

UpgradeAndWatch(stopAt := 0) {
    lastAfk := A_TickCount
    hudMiss := 0, hudSeen := false
    loop {
        if NightmareMode() && NightmareCloseInventory()
            Stale()
        if StageOver()
            return
        ClosePlayerMenu()
        if Det("Yen") || Det("Units")
            hudSeen := true, hudMiss := 0
        else
            hudMiss++
        if hudSeen && hudMiss >= 4 {
            AddLog("The stage looks over but the end screen wasn't recognised")
            return
        }
        MultiLeechTick()
        if BuildMode() || MultiLeech(multiBig) {
            busy := false
            AbilityPass()
            WantAutoPass()
            Step("build order done, watching the stage")
        } else {
            TopUpUnits()
            busy := UpgradePass()
            if !busy {
                Step("units done, watching the stage")
                UpgradesDoneHint()
            }
        }
        if A_TickCount - lastAfk > 60000 {
            ClickAway()
            lastAfk := A_TickCount
        }
        CloseChat()
        if Det("UnitExit", &fx, &fy)
            Clk(fx - 4, fy - 35)
        else if NewMenu()
            Clk(277, 226)
        NightmareCharmTick()
        if CheckConnection()
            return
        if stopAt && A_TickCount >= stopAt
            return
        Wait(!busy ? 700 : lastGain ? 200 : 1500)
    }
}

TopUpUnits() {
    static mem := Map()
    if FoolRandom()
        return false
    if !mem.Has(RBX) || mem[RBX].mark != stageStart
        mem[RBX] := {mark: stageStart, last: Map(), tries: Map()}
    lastTry := mem[RBX].last, tries := mem[RBX].tries
    topPrio := 99
    for u in placedUnits
        if !u.maxed && !u.capped && !u.lost && cfg["slots"][u.slot].up
            topPrio := Min(topPrio, cfg["slots"][u.slot].prio)
    for i, sl in cfg["slots"] {
        if !sl.on || sl.count < 1 || NdSlotSkip(i) != ""
            continue
        need := SlotRoom(i, NdCap(sl.count) - CountPlaced(i))
        if need <= 0 || tries.Get(i, 0) >= 4 || A_TickCount - lastTry.Get(i, 0) < 20000
            continue
        if cfg["saveForTop"] && sl.prio > topPrio
            continue
        if !SlotReady(i)
            continue
        yen := ReadYen(), cost := SlotCost(i)
        if yen >= 0 && cost > 0 && yen < cost
            continue
        lastTry[i] := A_TickCount, tries[i] := tries.Get(i, 0) + 1
        AddLog("Slot " i ": enough yen now, placing the " need " still missing")
        PlaceSlot(NewPlaceCtx(), i, need)
        if mapFull >= lastTry[i]
            tries[i] -= 1
        return true
    }
    return false
}

UpgradesDoneHint() {
    static told := Map()
    if told.Get(RBX, -1) = stageStart
        return
    told[RBX] := stageStart
    off := ""
    for i, sl in cfg["slots"]
        if sl.on && sl.count > 0 && !sl.up && CountPlaced(i)
            off .= (off = "" ? "" : ", ") i
    if off != ""
        AddLog("All upgrades done. Slot" (InStr(off, ",") ? "s " : " ") off " aren't set to upgrade: add Upgrade steps on the Units page"
            . (!cfg["useBuild"] && cfg["build"].Length ? " (and switch the build order on there)" : ""))
}

UpgradePass(ignoreSave := false) {
    global lastGain
    lastGain := 0
    todo := []
    loop 6 {
        p := A_Index
        for u in placedUnits
            if !u.maxed && !u.capped && !u.lost && (cfg["slots"][u.slot].up || FoolRandom()) && cfg["slots"][u.slot].prio = p
                todo.Push(u)
    }
    if !todo.Length
        return false
    i := 1
    while i <= todo.Length {
        p := cfg["slots"][todo[i].slot].prio, groupDone := true
        while i <= todo.Length && cfg["slots"][todo[i].slot].prio = p {
            u := todo[i], i++
            if StageOver()
                return true
            lastGain += UpgradeUnit(u)
            if !u.maxed && !u.capped && !u.lost
                groupDone := false
        }
        if cfg["saveForTop"] && !ignoreSave && !groupDone
            return true
    }
    return true
}

UpgradeUnit(u, presses := 3, useLimit := true, toLvl := -1) {
    lim := useLimit && !FoolRandom() ? cfg["slots"][u.slot].limit : 0
    Step("upgrading slot " u.slot)
    u.lvlOpen := -1
    if !OpenUnit(u) {
        static missAt := -30000
        if NewMenu() && A_TickCount - missAt > 30000
            missAt := A_TickCount, AddLog("Slot " u.slot ": its menu showed but wasn't taken (Max " (NewMax() ? "seen" : "not seen") ", summon " (IsSummonMenu() ? "yes" : "no") ")")
        if (MaxHere()) && !IsSummonMenu() && !WrongUnitMenu(u.slot) && MaxIsThisUnit(u.slot) {
            u.maxed := true
            AddLog("Slot " u.slot " is fully upgraded")
            CloseMenuClick()
            return 1
        }
        return 0
    }
    lvl := ReadLevel()
    u.lvlOpen := lvl
    if lvl >= 0
        Step("upgrading slot " u.slot ": it's at UPG " lvl (toLvl >= 0 ? ", going to " toLvl : ""))
    if lvl >= 0
        u.lvl := lvl, u.lvlEst := lvl
    if toLvl >= 0 && lvl >= 0 {
        presses := Min(presses, toLvl - lvl)
        if presses <= 0 {
            CloseMenuClick()
            ClickAway()
            return 0
        }
    }
    Stale()
    if !NewMax() && !MaxHere()
        Wait(300), Stale()
    if (MaxHere()) && !IsSummonMenu() && MaxIsThisUnit(u.slot) {
        u.maxed := true
        AddLog("Slot " u.slot " is fully upgraded")
        CloseMenuClick()
        ClickAway()
        return 1
    }
    gained := 0
    loop presses {
        if lim && (lvl >= 0 ? lvl >= lim : AtUpgradeLevel(lim)) {
            u.capped := true
            AddLog("Slot " u.slot " reached upgrade " lim " (the limit of its old unit slot)")
            break
        }
        bright := !NewMenu() || UpgradeBright()
        if !bright
            break
        priceBefore := UpgradeButtonBits()
        Keys("r")
        if MaxReached(u.slot) {
            u.maxed := true, gained++
            AddLog("Slot " u.slot " is fully upgraded")
            break
        }
        now := ReadLevel()
        if lvl >= 0 && now >= 0 && now <= lvl {
            Wait(350)
            Stale()
            now := ReadLevel()
        }
        if lvl >= 0 && now >= 0 {
            if now <= lvl {
                if MaxByText() && MaxIsThisUnit(u.slot) {
                    u.maxed := true
                    AddLog("Slot " u.slot " is fully upgraded")
                }
                break
            }
            gained += now - lvl, lvl := now
            if toLvl >= 0 && lvl >= toLvl
                break
        } else if MaxHere() && !IsSummonMenu() && MaxIsThisUnit(u.slot) {
            u.maxed := true, gained++
            AddLog("Slot " u.slot " is fully upgraded")
            break
        } else if NewMenu() && now >= 0 && lvl < 0 {
            gained += Max(0, now - (u.HasOwnProp("lvlEst") ? u.lvlEst : 0)), lvl := now
            if toLvl >= 0 && lvl >= toLvl
                break
        } else if NewMenu() && now < 0 {
            if !UpgradeBright() {
                gained++
                if lvl >= 0
                    lvl++
            } else if BitDiff(priceBefore, UpgradeButtonBits()) >= 6 {
                gained++
                if lvl >= 0
                    lvl++
            } else
                break
        } else if !NewMenu() && (BitDiff(priceBefore, UpgradeButtonBits()) >= 6 || (Wait(350), BitDiff(priceBefore, UpgradeButtonBits()) >= 6))
            gained++
        else
            break
    }
    if lvl >= 0
        u.lvl := lvl, u.lvlEst := lvl
    else if gained
        u.lvlEst := (u.HasOwnProp("lvlEst") ? u.lvlEst : 0) + gained
    if gained && !u.maxed
        Step("slot " u.slot " upgraded" (lvl >= 0 ? " to level " lvl : ""))
    CheckAbility(u)
    CloseMenuClick()
    ClickAway()
    return gained
}

MaxReached(slot := 0) {
    Wait(400)
    Stale()
    return (MaxHere() || MaxShown() || (NewMenu() && InStr(NewMenuLabel(), "MAX"))) && !IsSummonMenu()
        && (!slot || MaxIsThisUnit(slot))
}

IsSummonMenu() {
    static toldAt := -60000
    if IsDefenseMenu()
        return true
    if NewMenu()
        hit := (nm := MenuUnitName()) != "" && !RegExMatch(nm, "elys|lyss") && RegExMatch(nm, "^abys|\b(eel|eels|jel+y)\b")
            || MaxHere() && RegExMatch(NewMenuLabel(), "[\[\(]\s*[0oO]\s*[\]\)]")
    else
        hit := Det("Elyssia") || (MaxShown() && (ReadLevel() = 0 || (OcrFindWord(4, 188, 160, 30, "i)^(abyssal|eel|eels)$", &wx, &wy) || OcrFindWord(10, 226, 150, 22, "i)^(abyssal|eel|eels)$", &wx, &wy))))
    if hit && A_TickCount - toldAt > 60000 {
        toldAt := A_TickCount
        AddLog("A summon (like Elyssia's Abyssal Eel) was in the way of a unit. Its menu is skipped, the macro clicks around it")
    }
    return hit
}


IsDefenseMenu() {
    static toldAt := -60000
    if !NightmareMode() || !NewMenu()
        return false
    hit := RegExMatch(NewMenuLabel(), "i)d[e3]f[e3]n[cs]")
        || RegExMatch(MenuUnitName(), "\b(decoy|land ?mine|sniper|cannon|gummy)\b")
    if hit && A_TickCount - toldAt > 60000 {
        toldAt := A_TickCount
        AddLog("A defense (Decoy, Wall...) was clicked instead of a unit. Its menu is skipped, the macro clicks around it")
    }
    return hit
}

NewMenu() {
    body := ColorShare(150, 262, 275, 355, (r, g, b) => r <= 45 && g <= 30 && b <= 35)
    if body < 0.45
        return false
    gold := ColorShare(150, 234, 262, 250, (r, g, b) => r >= 55 && r <= 130 && g >= 35 && g <= 95 && b <= 25) >= 0.2
    if body >= 0.6 && gold
        return true
    redX := ColorShare(268, 217, 286, 235, (r, g, b) => r >= 170 && g <= 90 && b <= 90) >= 0.3 && MenuXWhite() >= 0.15
    return body >= 0.6 ? redX : gold && redX
}
MenuXWhite() {
    hits := 0, total := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        y := 219
        while y <= 233 {
            x := 270
            while x <= 284 {
                col := scr.GetColor(ox + x, oy + y, 0) & 0xFFFFFF
                hits += ((col >> 16) & 0xFF) >= 200 && ((col >> 8) & 0xFF) >= 200 && (col & 0xFF) >= 200
                total++
                x += 2
            }
            y += 2
        }
    }
    return total ? hits / total : 0
}
NewMax() => NewMenu() && MaxHere()
MaxHere() => (Stale(), MaxButtonGrey())
    && (ColorShare(170, 278, 272, 326, (r, g, b) => r >= 200 && g >= 140 && b <= 110 && r - b >= 120) >= 0.03
        || InStr(NewMenuLabel(), "MAX"))
MaxButtonGrey() => ColorShare(160, 368, 258, 396, (r, g, b) => r >= 50 && r <= 110 && Abs(r - g) <= 14 && Abs(g - b) <= 14) >= 0.45
NewMenuLabel() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        return Trim(RegExReplace(OCR.FromRect(ox + 146, oy + 232, 126, 20, OcrLang(), {scale: 3, grayscale: true}).Text, "\s+", " "))
    }
    return ""
}
UpgradeBright() => ColorShare(160, 369, 262, 369, (r, g, b) => Max(r, g, b) >= 190 && Max(r, g, b) - Min(r, g, b) >= 120) >= 0.6

PipLevel() {
    if !UpgradeBright()
        return -1
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        best := -1
        for y in [391, 392] {
            runs := 0, len := 0, filled := 0, dark := 0, x := 157
            while x <= 263 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                lit := g >= 180 && r <= 110 && b <= 60
                dark += g >= 50 && g <= 110 && r <= 45 && b <= 20
                if lit
                    len++, filled++
                else {
                    runs += len >= 3, len := 0
                }
                x++
            }
            runs += len >= 3
            if filled + dark >= 50
                best := Max(best, runs)
        }
        return best
    }
    return -1
}

UpgDigit() {
    static tpl := ["07001100011110011110110011110011110011110011011110011110001100", "36001100111110110011000011001110001110000011110011111110011100", "27001100011110111011110011010011000110001100011100111111011111", "14000011011111111111111111000111000111000111000111000111000111", "46010011011011010011110011110011111111111111000011000011000011", "56000001011111011000011000011110011111000011010011111110001100", "07001100011110011110110011110011110011110011011110011110001100", "07001100011110011011110011110011110011110011011011011110001100", "14000011000111011111111111000111000111000111000111000111000111", "14000011011111111111111111000111000111000111000111000111000111", "27001000011100110110110110000110000100001100011000111111011111", "27001100011110011110110011000011000110001100011000111111011111", "36001100011110110011000011001110001110000011110011111110001100", "37000100011110011011000011000110000110000011110011011110001100", "46010011011011010011010011110011111111111111000011000011000011", "46010011011011010011110011110011111111111111000011000011000011", "55011111111111110000110000111110111111000011100011111110011100", "56011110011110011000010000111110111111000011010011111110001100", "66000011001111011000010000111100111110110011110011011110001100", "66000111001111011000110000111100111111110011110011111110001100", "76111111111111000010000110000110001100001100011000011000011000", "76111111111111000011000011000111000110000100001100001100001100", "86001100011110011010011010011110011110110011110011011110001100", "87001100011110011010011010011110011110110011110011011110001100", "96001100011110110011110011011111011111000010000110111100110000", "96001100011111110011110011011111011111000011000110011110011000"]
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        IsOr(x, y) {
            cc := scr.GetColor(ox + x, oy + y, 0)
            cr := (cc >> 16) & 0xFF, cg := (cc >> 8) & 0xFF, cb := cc & 0xFF
            return cr >= 200 && cg >= 110 && cg <= 230 && cb <= 90
        }
        n := 0
        y := 236
        while y <= 249 {
            x := 198
            while x < 240
                n += IsOr(x, y), x += 2
            y++
        }
        if n >= 15
            return -1
        X0 := 174, Y0 := 232, W := 34, H := 20
        g := [], cnt := []
        loop W
            cnt.Push(0)
        loop H {
            j := A_Index - 1, row := []
            loop W {
                v := IsOr(X0 + A_Index - 1, Y0 + j)
                row.Push(v), cnt[A_Index] += v
            }
            g.Push(row)
        }
        runs := [], x := 1
        while x <= W {
            if cnt[x] >= 11 {
                s := x
                while x <= W && cnt[x] >= 11
                    x++
                runs.Push([s, x - 1])
            } else
                x++
        }
        if runs.Length < 2
            return -1
        lb := runs[1], rb := runs[2], top := 0
        loop H
            if g[A_Index][lb[1]] || g[A_Index][lb[2]] {
                top := A_Index
                break
            }
        if !top
            return -1
        for yy in [top, top + 1]
            if yy <= H
                for xx in [lb[2] + 1, lb[2] + 2, rb[1] - 2, rb[1] - 1]
                    if xx >= 1 && xx <= W
                        g[yy][xx] := 0
        xa := 99, xb := 0, ya := 99, yb := 0, pts := 0
        yy := top
        while yy <= Min(H, top + 9) {
            xx := lb[2] + 1
            while xx < rb[1] {
                if g[yy][xx]
                    pts++, xa := Min(xa, xx), xb := Max(xb, xx), ya := Min(ya, yy), yb := Max(yb, yy)
                xx++
            }
            yy++
        }
        w := xb - xa + 1, h := yb - ya + 1
        if pts < 8 || w > 9
            return -1
        bits := ""
        loop 10 {
            j := A_Index - 1
            loop 6
                bits .= g[ya + Floor((j + 0.5) * h / 10)][xa + Floor((A_Index - 0.5) * w / 6)]
        }
        best := Map()
        for t in tpl {
            d := Integer(SubStr(t, 1, 1)), dd := 2 * Abs(Integer(SubStr(t, 2, 1)) - w), tb := SubStr(t, 3)
            loop 60
                dd += SubStr(tb, A_Index, 1) != SubStr(bits, A_Index, 1)
            if !best.Has(d) || dd < best[d]
                best[d] := dd
        }
        b1 := -1, s1 := 999, s2 := 999
        for d, dd in best
            if dd < s1
                s2 := s1, s1 := dd, b1 := d
            else if dd < s2
                s2 := dd
        if s1 <= 14 && s2 - s1 >= 2
            return b1
    }
    return -1
}

NewLevel() {
    if (v := UpgDigit()) >= 0
        return v
    v := ReadYellowNumber(174, 235, 34, 16)
    if v >= 0 && v <= 20
        return v
    if (v := PipLevel()) >= 0
        return v
    t := NewMenuLabel()
    if RegExMatch(t, "[\[\(\{]\s*([0-9lI]{1,2})\s*[\]\)\}]", &m) || RegExMatch(t, "i)UP\w?\W{0,3}([0-9]{1,2})(?!\d)", &m) {
        v := StrReplace(StrReplace(m[1], "l", "1"), "I", "1")
        if IsInteger(v) && Integer(v) <= 20
            return Integer(v)
    }
    return -1
}
CloseMenuClick() {
    if NewMenu()
        Clk(277, 226)
    else
        Clk(325, 185)
}
ClickAway() => Clk(637, 528)
GreenBarAt(x, y) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        col := FindText().GetColor(ox + x, oy + y, 0)
        r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
        return g >= 200 && r <= 60 && b <= 60
    }
    return false
}
SlotPriceRight(n) => 263 + 64 * (n - 1)

HeldCount(slot, &most := 0) {
    most := 0
    got := []
    try {
        WinGetClientPos &ox, &oy, , , RBX
        cx := SlotPriceRight(slot) - 22
        for tf in [{scale: 4, grayscale: true}, {scale: 4, grayscale: true, invertcolors: true}] {
            t := OCR.FromRect(ox + cx - 28, oy + 505, 56, 25, OcrLang(), tf).Text
            t := StrReplace(StrReplace(StrReplace(StrReplace(t, "l", "1"), "I", "1"), "O", "0"), "o", "0")
            if !RegExMatch(t, "(?<!\d)(\d)\s*[/\\|]\s*(\d)(?!\d)", &m) || Integer(m[2]) < 1 || Integer(m[1]) > Integer(m[2])
                return -1
            got.Push(m[1] "/" m[2])
        }
    }
    if got.Length != 2 || got[1] != got[2]
        return -1
    p := StrSplit(got[1], "/"), most := Integer(p[2])
    return Integer(p[1])
}

HeldAtLimit(slot, most) {
    have := CountPlaced(slot)
    slotCap[CapKey(slot)] := most
    found := most > have ? FindUnseen(slot, most - have) : 0
    static told := Map()
    if !told.Has(slot "|" stageStart) {
        told[slot "|" stageStart] := 1
        AddLog("Slot " slot ": the game counts " most "/" most " (its limit), placing no more this stage"
            . (most > have ? ". " most - have " went down without the macro seeing it" (found ? ", found " found : "") : ""))
    }
    slotFull[slot] := stageStart
}

global autoOffDy := 0
AutoOffList() {
    if !NewMenu()
        return Det("AutoOff") ? [0] : []
    list := []
    for dy in [-94, -29, 0]
        if AutoOffAt(dy) || dy = 0 && Det("AutoOff")
            list.Push(dy)
    return list
}
AutoOffAt(dy) => ColorShare(320, 256 + dy, 346, 277 + dy, (r, g, b) => r <= 12 && g >= 18 && g <= 50 && b >= 8 && b <= 28) >= 0.4
    && ColorShare(294, 258 + dy, 315, 275 + dy, (r, g, b) => r >= 18 && r <= 34 && g >= 18 && g <= 34 && b >= 18 && b <= 34) >= 0.25
ClickAuto() {
    if NewMenu()
        Clk(319, 266 + autoOffDy)
    else
        Clk(373, 237)
}

MaxShown() => NewMenu() ? MaxHere() : (Det("Max") || Det("MaxNew"))

UpgradeButtonBits() {
    bits := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Stale(), Fresh()
        nm := NewMenu()
        scr := FindText()
        y := nm ? 371 : 355
        while y <= (nm ? 386 : 376) {
            x := nm ? 162 : 192
            while x <= (nm ? 257 : 302) {
                col := scr.GetColor(ox + x, oy + y, 0)
                bits .= Min((col >> 16) & 0xFF, (col >> 8) & 0xFF, col & 0xFF) >= 200 ? "1" : "0"
                x += 2
            }
            y += 2
        }
    }
    return bits
}

BitDiff(a, b) {
    if a = "" || StrLen(a) != StrLen(b)
        return 0
    n := 0
    loop StrLen(a)
        n += SubStr(a, A_Index, 1) != SubStr(b, A_Index, 1)
    return n
}

MaxByText() {
    if IsSummonMenu()
        return false
    if NewMenu()
        return InStr(NewMenuLabel(), "MAX") > 0
    return OcrFindWord(220, 230, 85, 185, "i)^MAX\W*$", &mx, &my)
}

ReadLevel() {
    static texts := 0
    if NewMenu()
        return NewLevel()
    if !IsObject(texts)
        texts := [Upgrade0, Upgrade1, Upgrade2, Upgrade3, Upgrade4, Upgrade5, Upgrade6, Upgrade7, Upgrade8, Upgrade9, Upgrade10]
    i := texts.Length
    while i >= 1 {
        if Seen(170, 228, 312, 252, texts[i], 0, true)
            return i - 1
        i--
    }
    return -1
}

AtUpgradeLevel(level) {
    static texts := 0
    if !IsObject(texts)
        texts := [Upgrade1, Upgrade2, Upgrade3, Upgrade4, Upgrade5, Upgrade6, Upgrade7, Upgrade8, Upgrade9]
    if NewMenu()
        return NewLevel() = level
    if level < 1 || level > texts.Length
        return false
    return Seen(170, 228, 312, 252, texts[level], 0, true)
}

CheckAbility(u := 0) {
    global autoOffDy
    want := IsObject(u) && u.HasOwnProp("wantAuto") && u.wantAuto
    if !(cfg["autoAbility"] || want)
        return false
    offs := AutoOffList()
    if !offs.Length
        return false
    for dy in offs {
        autoOffDy := dy
        ClickAuto()
        if A_Index < offs.Length {
            Wait(300)
            Stale()
        }
    }
    autoOffDy := 0
    if want {
        u.wantAuto := false
        AddLog("Slot " u.slot ": " (offs.Length > 1 ? "both abilities" : "ability") " switched to Auto (Ability step)")
    }
    return true
}

AutoAbilityStep(i, st) {
    pick := st.HasOwnProp("units") ? st.units : 0, list := [], k := 0
    for u in placedUnits {
        if u.slot != st.slot
            continue
        k++
        if (!pick || k = pick) && !u.lost
            list.Push(u)
    }
    if !list.Length {
        AddLog("Step " i ": " (pick ? "slot " st.slot " has no unit " pick " placed" : "no slot " st.slot " units placed yet") ", skipping")
        return
    }
    for u in list {
        if StageOver()
            return
        u.wantAuto := true, u.autoTries := 0
        Step("build order: switching on slot " st.slot "'s ability")
        TryAutoOn(u)
    }
}

ManualAbilityStep(i, st) {
    if st.HasOwnProp("onSlot") && st.onSlot
        return ChrolloAbilityStep(i, st)
    pick := st.HasOwnProp("units") ? st.units : 0, list := [], k := 0, times := Max(1, st.count)
    for u in placedUnits {
        if u.slot != st.slot
            continue
        k++
        if (!pick || k = pick) && !u.lost
            list.Push(u)
    }
    if !list.Length {
        AddLog("Step " i ": " (pick ? "slot " st.slot " has no unit " pick " placed" : "no slot " st.slot " units placed yet") ", skipping")
        return
    }
    for u in list {
        if StageOver()
            return
        Step("build order: pressing E for slot " st.slot "'s ability (Manual)")
        if !OpenUnit(u) {
            AddLog("Slot " u.slot ": its menu didn't open, ability not clicked")
            continue
        }
        Wait(300)
        done := 0, reopen := 0
        loop times {
            if StageOver()
                break
            if !UnitMenuOpen() {
                if ++reopen > 3 || !OpenUnit(u)
                    break
                Wait(300)
            }
            ClickAbilitySquare()
            done++
            Wait(300)
        }
        AddLog("Slot " u.slot ": ability pressed (E) " done " of " times " time" (times = 1 ? "" : "s") " (Manual)")
        if UnitMenuOpen()
            CloseMenuClick()
        Wait(200)
    }
}

ChrolloMate(st) => st.HasOwnProp("onAcc") && st.onAcc ? true : false

ChrolloAbilityStep(i, st) {
    pick := st.HasOwnProp("units") ? st.units : 0, list := [], k := 0, n := 0, t := 0, mate := ChrolloMate(st)
    for u in placedUnits {
        if !mate && u.slot = st.onSlot && ++n = st.onUnit
            t := u
        if u.slot = st.slot && (++k = pick || !pick) && !u.lost
            list.Push(u)
    }
    if !list.Length {
        AddLog("Step " i ": " (pick ? "slot " st.slot " has no unit " pick " placed" : "no slot " st.slot " units placed yet") ", skipping")
        return
    }
    if mate {
        if !IsObject(t := MultiMateUnit(st, multiBig, &why)) {
            AddLog("Step " i ": " why ", Chrollo has nobody to click, skipping")
            return
        }
        for u in list {
            if StageOver()
                return
            Step("build order: Chrollo's ability on Account " st.onAcc "'s slot " st.onSlot " unit " st.onUnit)
            if ChrolloUseMate(u, t, st)
                return
        }
        return
    }
    if IsObject(t) && UnitGone(t) {
        AddLog("Step " i ": Chrollo already used up slot " st.onSlot "'s unit " st.onUnit ", skipping")
        return
    }
    if !IsObject(t) || t.lost {
        AddLog("Step " i ": slot " st.onSlot "'s unit " st.onUnit " " (IsObject(t) ? "can't be found on the map" : "isn't placed yet") ", Chrollo has nobody to click, skipping")
        return
    }
    for u in list {
        if StageOver()
            return
        if u = t {
            AddLog("Step " i ": Chrollo can't be used on himself, pick another unit")
            continue
        }
        Step("build order: Chrollo's ability on slot " st.onSlot "'s unit " st.onUnit)
        if ChrolloUse(u, t, st)
            return
    }
}

ChrolloDone(st) {
    if ChrolloMate(st)
        return !IsObject(MultiMateUnit(st, multiBig, , &later)) && !later
    n := 0
    if st.HasOwnProp("onSlot") && st.onSlot
        for u in placedUnits
            if u.slot = st.onSlot && ++n = st.onUnit
                return UnitGone(u)
    return false
}

ChrolloTook(t) {
    global mapFull
    t.gone := true, t.lost := true, t.freed := false, t.wantAuto := false
    if slotFull.Has(t.slot)
        slotFull.Delete(t.slot)
    mapFull := 0
}

ChrolloStillThere(u, t, x, y) {
    if UnitMenuOpen() {
        CloseMenuClick()
        Wait(300)
    }
    Clk(x, y)
    up := WaitUnitMenu(1300)
    there := up && !ChrolloMenuOf(u, t)
    if up {
        CloseMenuClick()
        Wait(200)
    }
    return there
}

ChrolloUse(u, t, st) {
    if !OpenUnit(t) {
        AddLog("Slot " u.slot ": slot " st.onSlot "'s unit " st.onUnit " wasn't found where it was placed, Chrollo's ability not used")
        return false
    }
    at := t.HasOwnProp("hit") ? t.hit : [t.dx, t.dy], x := t.x + at[1], y := t.y + at[2]
    loop 3 {
        if StageOver()
            return false
        if !OpenUnit(u) {
            AddLog("Slot " u.slot ": its menu didn't open, Chrollo's ability not used")
            return false
        }
        Wait(300)
        ClickAbilitySquare()
        Wait(600)
        Stale()
        menuUp := UnitMenuOpen()
        if menuUp && x <= 360 && y >= 150 && y <= 410 {
            CloseMenuClick()
            Wait(300)
            menuUp := UnitMenuOpen()
        }
        Clk(x, y)
        Wait(500)
        after := UnitMenuOpen()
        missed := after && (menuUp ? ChrolloMenuOf(t, u) : !ChrolloMenuOf(u, t))
        if after {
            CloseMenuClick()
            Wait(200)
        }
        if !missed {
            Wait(2000)
            Stale()
            if StageOver()
                return false
            if !ChrolloStillThere(u, t, x, y) {
                ChrolloTook(t)
                AddLog("Slot " u.slot ": Chrollo's ability used on slot " st.onSlot "'s unit " st.onUnit ". The game removes that unit, so it's off the list and its spot is free")
                return true
            }
        }
        Wait(500)
    }
    AddLog("Slot " u.slot ": Chrollo's ability didn't work, slot " st.onSlot "'s unit " st.onUnit " is still there. It may be on cooldown")
    return false
}

ChrolloUseMate(u, t, st) {
    at := t.HasOwnProp("hit") ? t.hit : [t.dx, t.dy], x := t.x + at[1], y := t.y + at[2]
    if !OpenUnit(u) {
        AddLog("Slot " u.slot ": its menu didn't open, Chrollo's ability not used")
        return false
    }
    Wait(300)
    ClickAbilitySquare()
    Wait(600)
    Stale()
    if UnitMenuOpen() && x <= 360 && y >= 150 && y <= 410 {
        CloseMenuClick()
        Wait(300)
    }
    Clk(x, y)
    Wait(500)
    Stale()
    if UnitMenuOpen() {
        CloseMenuClick()
        Wait(200)
    }
    AddLog("Slot " u.slot ": Chrollo's ability clicked once on Account " st.onAcc "'s slot " st.onSlot " unit " st.onUnit)
    return true
}

ChrolloMenuOf(u, other) {
    if u.slot = other.slot || !NewMenu() || !slotMenuName.Has(u.slot)
        return false
    nm := MenuUnitName()
    return NameSame(nm, slotMenuName[u.slot]) && !(slotMenuName.Has(other.slot) && NameSame(nm, slotMenuName[other.slot]))
}

global abilityReps := []
AbilityRepeatAdd(i, st) {
    global abilityReps
    if ChrolloDone(st)
        return
    keep := []
    for a in abilityReps
        if a.i != i
            keep.Push(a)
    keep.Push({i: i, st: st, gap: st.repSecs, next: A_TickCount + st.repSecs * 1000, rounds: 1})
    abilityReps := keep
    NightmareTimersShow()
}
AbilityRepeatTick() {
    global abilityReps
    static busy := false
    if busy || !abilityReps.Length || !stageActive
        return
    due := false
    for a in abilityReps
        due := due || A_TickCount >= a.next
    if !due
        return
    busy := true, res := ""
    try {
        if StageOver() || NightmareMode() && (res := NightmareVictoryDefeat()) != "" {
            AbilityRepeatStop(res != "" ? res " showed" : "the round ended")
            return
        }
        for a in abilityReps.Clone() {
            if A_TickCount < a.next
                continue
            a.rounds++
            Step("slot " a.st.slot "'s ability: press " a.rounds " (every " a.gap " s until the round ends)")
            ManualAbilityStep(a.i, a.st)
            a.next := A_TickCount + a.gap * 1000
            if ChrolloDone(a.st)
                AbilityRepeatDrop(a)
        }
        NightmareTimersShow()
    } finally busy := false
}
AbilityRepeatDrop(gone) {
    global abilityReps
    keep := []
    for a in abilityReps
        if a != gone
            keep.Push(a)
    abilityReps := keep
}
AbilityRepeatStop(why := "") {
    global abilityReps
    if why != ""
        for a in abilityReps
            AddLog("Slot " a.st.slot "'s ability: stopped repeating, " why " (pressed " a.rounds " time" (a.rounds = 1 ? "" : "s") ")")
    abilityReps := []
}

ClickAbilitySquare() {
    FocusRoblox()
    SendKeys("e")
}

TryAutoOn(u) {
    u.autoTries := (u.HasOwnProp("autoTries") ? u.autoTries : 0) + 1
    if !OpenUnit(u)
        return false
    Wait(300)
    done := CheckAbility(u)
    if done
        Wait(300)
    CloseMenuClick()
    Wait(200)
    if !done && u.wantAuto && u.autoTries >= 5 {
        u.wantAuto := false
        AddLog("Slot " u.slot ": no ability switch showing Off after 5 looks (already on, or it has no ability), leaving it")
    }
    return done
}

WantAutoPass() {
    static lastAt := Map()
    if A_TickCount - lastAt.Get(RBX, -45000) < 45000
        return
    lastAt[RBX] := A_TickCount
    for u in placedUnits.Clone() {
        if !u.HasOwnProp("wantAuto") || !u.wantAuto || u.lost || StageOver()
            continue
        Step("checking slot " u.slot "'s ability (Ability step)")
        TryAutoOn(u)
    }
}

PRIO_NAMES() => ["First", "Last", "Strongest", "Weakest", "Closest", "Farthest", "Flying", "Wall Breakers", "Bombers", "Spitters", "Shields"]
PrioName(n) => n >= 1 && n <= PRIO_NAMES().Length ? PRIO_NAMES()[n] : "First"

PrioStep(i, st) {
    want := PrioName(st.prio), pick := st.HasOwnProp("units") ? st.units : 0, list := [], k := 0
    if st.prio >= 8 && !NightmareMode() {
        AddLog("Step " i ": " want " targeting is only in Nightmare, skipping")
        return
    }
    for u in placedUnits {
        if u.slot != st.slot
            continue
        k++
        if (!pick || k = pick) && !u.lost
            list.Push(u)
    }
    if !list.Length {
        AddLog("Step " i ": " (pick ? "slot " st.slot " has no unit " pick " placed" : "no slot " st.slot " units placed yet") ", skipping")
        return
    }
    for u in list {
        if StageOver()
            return
        Step("build order: slot " st.slot "'s targeting to " want)
        if !OpenUnit(u) {
            AddLog("Slot " u.slot ": its menu didn't open, targeting not set")
            continue
        }
        Wait(300)
        res := ""
        try res := SetPrio(want)
        AddLog("Slot " u.slot ": " (res = "" ? "couldn't set the targeting to " want : res))
        CloseMenuClick()
        Wait(250)
    }
}

PrioListOrder() => NightmareMode() ? ["Strongest", "Closest", "Weakest", "Shields", "Spitters", "Bombers", "Wall Breakers"]
    : ["Flying", "Strongest", "Closest", "Last", "Farthest", "Weakest"]

SetPrio(want) {
    after := PrioListOrder()
    if !(b := PrioButton()) {
        SaveDebugShot("prio_button")
        return ""
    }
    cur := PrioRead(b.x0, b.y0, b.x1 - b.x0 + 1, b.y1 - b.y0 + 1)
    if cur = want
        return "targeting already " want
    Clk((b.x0 + b.x1) // 2, (b.y0 + b.y1) // 2)
    Wait(450)
    Stale()
    names := [], hit := 0, fits := true
    loop after.Length + 1 {
        cy := Round(b.y0 - 11.5 - 18.9 * (A_Index - 1))
        if !PrioCyanAt(b.x0, b.x1, cy)
            break
        n := PrioRead(b.x0, cy - 8, b.x1 - b.x0 + 1, 17)
        names.Push({cy: cy, name: n})
        if n = want && !hit
            hit := cy
        if n != "" && (A_Index > after.Length || n != after[A_Index])
            fits := false
    }
    if !names.Length {
        SaveDebugShot("prio_list")
        return ""
    }
    if !hit && cur = "First" && fits && names.Length = after.Length && (j := IndexOf(after, want))
        hit := names[j].cy
    if !hit {
        Clk((b.x0 + b.x1) // 2, (b.y0 + b.y1) // 2)
        Wait(300)
        SaveDebugShot("prio_list")
        return ""
    }
    Clk((b.x0 + b.x1) // 2, hit)
    Wait(450)
    Stale()
    now := (b2 := PrioButton()) ? PrioRead(b2.x0, b2.y0, b2.x1 - b2.x0 + 1, b2.y1 - b2.y0 + 1) : ""
    return now = want ? "targeting set to " want (cur != "" ? " (was " cur ")" : "")
        : "picked " want " for its targeting" (now != "" ? ", but its button says " now : " (couldn't read it back)")
}

PrioDebug(what, want := "") {
    if !UnitMenuOpen()
        return [false, "No unit menu open. Click one of your units in Roblox so its menu shows, then run this"]
    if !(b := PrioButton()) {
        pic := PrioDebugPic("prio_nobutton")
        return [false, "Couldn't find the light blue targeting button (looks at x 6-90, y 340-430)" (pic != "" ? ". Picture: Logs\" pic : "")]
    }
    cur := PrioRead(b.x0, b.y0, b.x1 - b.x0 + 1, b.y1 - b.y0 + 1)
    btn := "Button at " b.x0 "," b.y0 " to " b.x1 "," b.y1 ", says " (cur = "" ? "? (couldn't read it)" : cur)
    AddLog("DeBug targeting: " btn)
    if what = "prioset" {
        if !IndexOf(PRIO_NAMES(), want)
            want := "First"
        if IndexOf(PRIO_NAMES(), want) >= 8 && !NightmareMode()
            return [false, btn ". " want " is only in Nightmare (set the mode to Nightmare first)"]
        r := ""
        try r := SetPrio(want)
        ok := r != "" && !InStr(r, "but its button") && !InStr(r, "couldn't read")
        return [ok, btn ". " (r = "" ? "Couldn't set it to " want " (picture in Logs\prio_list_....bmp)" : r)]
    }
    cx := (b.x0 + b.x1) // 2
    Clk(cx, (b.y0 + b.y1) // 2)
    Wait(450)
    Stale()
    rows := [], boxes := []
    loop 12 {
        cy := Round(b.y0 - 11.5 - 18.9 * (A_Index - 1))
        if cy < 10 || !PrioCyanAt(b.x0, b.x1, cy)
            break
        n := PrioRead(b.x0, cy - 8, b.x1 - b.x0 + 1, 17, &raw)
        if n = ""
            AddLog("DeBug targeting: row " (rows.Length + 1) " unread, the text reader saw: " (raw = "" || raw = " | " ? "nothing" : raw))
        rows.Push(n = "" ? "?" : n), boxes.Push([b.x0, cy - 8, b.x1, cy + 8])
    }
    pic := PrioDebugPic("prio_debug")
    try PrioMark(b, boxes, rows, 5000)
    Clk(cx, (b.y0 + b.y1) // 2)
    Wait(300)
    exp := PrioListOrder(), list := "", same := rows.Length = exp.Length, unread := 0
    for i, n in rows {
        unread += n = "?"
        if n != "?" && (i > exp.Length || n != exp[i])
            same := false
    }
    same := same && unread <= 2
    for i, n in rows
        list .= (i > 1 ? ", " : "") i " " (n = "?" && same ? exp[i] " (by its place, unread)" : n)
    expTxt := ""
    for i, n in exp
        expTxt .= (i > 1 ? ", " : "") n
    AddLog("DeBug targeting: list rows: " (list = "" ? "none" : list) ". Expected (" (NightmareMode() ? "Nightmare" : "normal") "): " expTxt (pic != "" ? ". Picture: Logs\" pic : ""))
    if !rows.Length
        return [false, btn ". Clicked it, but no list opened above it" (pic != "" ? ". Picture: Logs\" pic : "")]
    return [same, btn ". List (" rows.Length "): " list (same ? ". Matches the expected order" : ". Expected: " expTxt) (pic != "" ? ". Picture: Logs\" pic : "")]
}
PrioDebugPic(tag) {
    try {
        DirCreate A_ScriptDir "\Logs"
        Snap()
        WinGetClientPos &ox, &oy, &cw, &ch, RBX
        file := tag "_" FormatTime(, "yyyyMMdd_HHmmss") ".bmp"
        FindText().SavePic(A_ScriptDir "\Logs\" file, ox, oy, ox + cw - 1, oy + ch - 1, 0)
        return file
    }
    return ""
}
PrioMark(b, boxes, rows, ms) {
    WinGetClientPos &ox, &oy, &cw, &ch, RBX
    g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
    g.BackColor := "010101", g.MarginX := 0, g.MarginY := 0
    box(x0, y0, x1, y1, col) {
        g.Add("Text", "x" (x0 - 2) " y" (y0 - 2) " w" (x1 - x0 + 5) " h2 Background" col)
        g.Add("Text", "x" (x0 - 2) " y" (y1 + 1) " w" (x1 - x0 + 5) " h2 Background" col)
        g.Add("Text", "x" (x0 - 2) " y" (y0 - 2) " w2 h" (y1 - y0 + 5) " Background" col)
        g.Add("Text", "x" (x1 + 1) " y" (y0 - 2) " w2 h" (y1 - y0 + 5) " Background" col)
    }
    box(b.x0, b.y0, b.x1, b.y1, "FFE000")
    g.SetFont("s8 bold", "Segoe UI")
    for i, r in boxes {
        box(r[1], r[2], r[3], r[4], "FF33CC")
        g.Add("Text", "x" (r[3] + 6) " y" (r[2]) " h16 0x200 BackgroundFF33CC c000000", " " i " " rows[i] " ")
    }
    g.Show("x" ox " y" oy " w" cw " h" ch " NoActivate")
    WinSetTransColor("010101", g)
    try Wait(ms)
    finally g.Destroy()
}

PrioBlue(col) {
    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
    return r <= 110 && g >= 130 && b >= 160 && b - r >= 100
}
PrioRed(col) {
    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
    return r >= 170 && g <= 110 && b <= 120 && r - g >= 90
}

PrioButton() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        runY0 := 0, runX0 := 999, runX1 := 0, full := 0, y := 336
        while y <= 434 {
            n := 0, lo := 999, hi := 0, x := 6
            while x <= 90 {
                if PrioBlue(scr.GetColor(ox + x, oy + y, 0))
                    n++, lo := Min(lo, x), hi := Max(hi, x)
                x++
            }
            if n >= 20 {
                if !runY0
                    runY0 := y, runX0 := 999, runX1 := 0, full := 0
                runX0 := Min(runX0, lo), runX1 := Max(runX1, hi), full += n >= 40
            }
            if (n < 20 || y = 434) && runY0 {
                y1 := n < 20 ? y - 1 : y, h := y1 - runY0 + 1
                if h >= 14 && h <= 30 && full >= 2 && runX0 <= 30 && runX1 - runX0 >= 30 && runX1 - runX0 <= 80
                    return {x0: runX0, y0: runY0, x1: runX1, y1: y1}
                runY0 := 0
            }
            y++
        }
    }
    return ""
}

PrioCyanAt(x0, x1, cy) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        best := 0, y := cy - 7
        while y <= cy + 7 {
            n := 0, x := x0
            while x <= x1 {
                col := scr.GetColor(ox + x, oy + y, 0)
                n += PrioBlue(col) || PrioRed(col)
                x++
            }
            best := Max(best, n), y++
        }
        return best >= (x1 - x0) * 0.6
    }
    return false
}

PrioRead(x, y, w, h, &raw := "") {
    raw := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        for sc in [3, 6] {
            t := OCR.FromRect(ox + x, oy + y, w, h, OcrLang(), {scale: sc, grayscale: true}).Text
            raw .= (raw != "" ? " | " : "") Trim(RegExReplace(t, "\s+", " "))
            if (n := FuzzyPick(t, PRIO_NAMES())) != "" || (n := PrioWordPick(t)) != ""
                return n
        }
    }
    return ""
}
PrioWordPick(t) {
    static keys := [["wall", "Wall Breakers"], ["brea", "Wall Breakers"], ["aker", "Wall Breakers"], ["bomb", "Bombers"], ["spit", "Spitters"],
        ["shiel", "Shields"], ["stron", "Strongest"], ["weak", "Weakest"], ["clos", "Closest"], ["farth", "Farthest"], ["flyi", "Flying"]]
    t := StrLower(RegExReplace(t, "[^A-Za-z]", ""))
    for k in keys
        if InStr(t, k[1])
            return k[2]
    return ""
}

WaitStep(secs) {
    end := A_TickCount + secs * 1000
    while (left := end - A_TickCount) > 0 {
        if StageOver()
            return false
        NightmareCharmTick()
        Step("build order: waiting " Ceil(left / 1000) " s")
        Wait(Min(left, 1000))
    }
    return true
}

AbilityPass() {
    static lastAt := Map()
    if !cfg["autoAbility"] || A_TickCount - lastAt.Get(RBX, -90000) < 90000
        return
    lastAt[RBX] := A_TickCount
    for u in placedUnits.Clone() {
        if u.lost || (u.HasOwnProp("abilityChecks") && u.abilityChecks >= 3) || StageOver()
            continue
        u.abilityChecks := (u.HasOwnProp("abilityChecks") ? u.abilityChecks : 0) + 1
        Step("checking slot " u.slot "'s ability")
        if OpenUnit(u) {
            Wait(300)
            if CheckAbility() {
                u.abilityChecks := 3
                AddLog("Slot " u.slot ": ability switched to Auto")
            }
            CloseMenuClick()
            Wait(200)
        }
    }
}

StageOver() {
    Chk()
    FoolTick()
    InfTick()
    return Det("Xp") || Det("EndScreen") || Det("Next") || Det("Lobby") || EndButtonsSeen()
        || NightmareMode() && NightmareExtraUp()
        || Det("FinishDungeon") || Det("DungeonDeath") || SpecialScreen() || ScanRooms().Length
        || EndByColour()
}

EndByColour() => ColorShare(280, 384, 360, 404, (r, g, b) => g >= 170 && r <= 120 && b <= 90) >= 0.45
    && (XpPanelUp() || PeopleListOver() || NightmareMode() && NightmareExtraPanel()) && !VoteOnScreen() && TitleColour() != ""

PeopleListOver() {
    static last := 0
    if A_TickCount - last < 2000
        return false
    last := A_TickCount
    if !OcrFindWord(555, 68, 245, 36, "i)^(people|damage)$", &px, &py)
        return false
    static told := false
    if !told
        told := true, AddLog("The player list (Tab) was open over the results: closed it")
    Clk(569, 72)
    Wait(300)
    Stale()
    return true
}

ReadResult() {
    global lastResult
    if !stageActive && lastResult != ""
        return
    if Det("Victory")
        lastResult := "win"
    else if Det("Defeat")
        lastResult := "loss"
    else if (k := TitleColour()) != ""
        lastResult := k
    if ICMode() && lastResult = "win"
        IcReadUnlocked()
}

global icUnlocked := 0, icUnlockedTop := 0
IcReadUnlocked() {
    global icUnlocked, icUnlockedTop
    static stageMark := -1
    if stageMark = stageStart && icUnlocked
        return
    stageMark := stageStart
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 150, oy + 330, 500, 200, OcrLang(), {scale: 2, grayscale: true}).Text
        n := 0, top := 0, pos := 1
        while pos := RegExMatch(txt, "i)r[o0]{2}m\W*(\d{1,4})\W*un[l1i]ock", &m, pos)
            n++, top := Max(top, Integer(m[1])), pos += m.Len
        if n
            icUnlocked := n, icUnlockedTop := top
    }
}

OldRoundScreen() {
    if stageActive || !postStage || A_TickCount - postStage >= 90000
        return false
    if FoolMode()
        return foolReplayAt < postStage
    m := cfg.Get("mode", "Dungeon")
    return m = "Dungeon" || m = "Raid" || m = "Legend" || m = "Infinite" || m = "Misty Tower" || m = "Nightmare"
}

FinishStage() {
    global stageActive, postStage
    postStage := A_TickCount
    NightmareCharmStop(lastResult = "win" ? "VICTORY showed" : lastResult = "loss" ? "DEFEAT showed" : "the round ended")
    if stageActive {
        stageActive := false
        UI("result", lastResult)
        RecordRun()
    }
}

HandleEnd() {
    global icFloors, icFloor, defeatStreak
    ReadResult()
    FinishStage()
    if PartyMember() {
        PartyMemberEnd()
        return
    }
    if challengeOn {
        ChallengeEnded()
        return
    }
    if cfg.Get("mode", "Dungeon") = "Dungeon" {
        if lastResult = "win"
            defeatStreak := 0
        else if lastResult = "loss"
            defeatStreak++
        need := Max(1, cfg.Get("stopDefeats", 1))
        if lastResult = "loss" && cfg["stopAfterDefeat"] {
            if defeatStreak >= need && MultiRetire("Defeat " defeatStreak " in a row") {
                ClickDet("EndScreen", 0, -35)
                return
            }
            if defeatStreak >= need {
                AddLog("Defeat " defeatStreak " in a row, stopping (Stop after " need " defeat" (need = 1 ? "" : "s") " in a row)")
                SendWebhook("Stopped after " defeatStreak " defeat" (defeatStreak = 1 ? "" : "s") " in a row", Summary(), 0xDC2626)
                ClickDet("EndScreen", 0, -35)
                StopMacro()
                Chk()
            }
            AddLog("Defeat " defeatStreak " of " need " in a row")
        }
    }
    if FoolMode() {
        SummerReplay()
        return
    }
    if PortalMode() {
        PortalNext()
        return
    }
    if MistyTowerMode() {
        MistyTowerEnd()
        return
    }
    if NightmareMode() {
        NightmareEnd()
        return
    }
    if LegendMode() {
        LegendReplay()
        return
    }
    if InfMode() {
        InfReplay()
        return
    }
    if RaidMode() {
        RaidReplay()
        return
    }
    if ICMode() {
        if lastResult = "win" {
            global icUnlocked, icUnlockedTop
            n := icUnlocked ? icUnlocked : cfg["icHard"] ? 2 : 1
            icFloors += n
            if icUnlockedTop
                icFloor := icUnlockedTop
            else if icFloor
                icFloor += n
            AddLog("Infinity Castle" (cfg["icHard"] ? " (Hard)" : "") ": " (n = 1 ? "floor" : n " floors") " cleared"
                . (icUnlockedTop ? ", room " icUnlockedTop " unlocked" : "") " (" icFloors " this session)")
            icUnlocked := 0, icUnlockedTop := 0
            UpdateMapLabel(), UpdateStats()
            if cfg["icStopFloors"] && icFloors >= cfg["icStopFloors"] {
                AddLog("Cleared " icFloors " floors, stopping (Stop after on the Dungeon tab)")
                SendWebhook("Infinity Castle: " icFloors " floors cleared", Summary(), 0x22C55E)
                StopMacro()
                Chk()
            }
        }
        if ChallengeLeave()
            return
        Step(lastResult = "win" ? "going to the next floor" : "trying the floor again")
        PartyEndGate(lastResult = "win" ? "Next Floor" : "Retry")
        ClickOpenDungeon()
        Wait(800)
        t0 := A_TickCount
        while A_TickCount - t0 < 10000 {
            Stale()
            if !Det("EndScreen")
                break
            Wait(250)
        }
        if !Det("EndScreen")
            LoadStage()
        return
    }
    Step("opening the dungeon for the next room")
    ClickOpenDungeon()
    Wait(800)
}

EndByColourLog() {
    static told := false
    if !told
        told := true, AddLog("Results screen found by its button colours (its text wasn't recognised)")
}

EndButtonsSeen(now := false) {
    static last := 0, was := false, win := ""
    if !now && win = RBX && A_TickCount - last < 1500
        return was
    last := A_TickCount, win := RBX
    was := FindOpenDungeon(&bx, &by) || (NextByColour(&bx, &by) && (XpPanelUp() || PeopleListOver() || NightmareMode() && NightmareExtraPanel()) && !VoteOnScreen())
    return was
}

XpPanelUp() => ColorShare(585, 133, 700, 152, (r, g, b) => r > 190 && g > 170 && b > 130) >= 0.15

NextByColour(&cx, &cy) {
    if Det("Shop") || TitleColour(&tx) = ""
        return false
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        xs := [], ys := []
        py := 370
        while py <= 480 {
            from := 0, last := -99, bestW := 0, bestX := 0
            px := 200
            while px <= 602 {
                isG := false
                if px <= 600 {
                    col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    isG := g > 170 && r < 150 && b < 120
                }
                if isG {
                    if px - last > 14
                        from := px
                    last := px
                } else if last > 0 && px - last > 14 && from {
                    if last - from > bestW
                        bestW := last - from, bestX := (from + last) // 2
                    from := 0
                }
                px += 2
            }
            if bestW >= 60 && bestW <= 240
                xs.Push(bestX), ys.Push(py)
            py += 3
        }
        if xs.Length < 3
            return false
        cx := MiddleOf(xs), cy := MiddleOf(ys)
        return Abs(cx - tx) <= 90
    }
    return false
}

Pct(nums, p) {
    txt := ""
    for n in nums
        txt .= (txt = "" ? "" : ",") n
    parts := StrSplit(Sort(txt, "N D,"), ",")
    return Integer(parts[Max(1, Min(parts.Length, Round(parts.Length * p / 100)))])
}

TitleColour(&tx := 0) {
    gold := 0, red := 0, sx := 0, dark := 0, cnt := 0, gx := [], gy := [], rx := [], ry := []
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        py := 165
        while py <= 290 {
            px := 180
            while px <= 620 {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if r > 220 && g > 150 && g < 235 && b < 90
                    gold++, gx.Push(px), gy.Push(py)
                else if r > 190 && g < 70 && b < 70
                    red++, rx.Push(px), ry.Push(py)
                px += 3
            }
            py += 3
        }
        if gold < 120 && red < 120
            return ""
        xs := gold >= red ? gx : rx, ys := gold >= red ? gy : ry
        x1 := Pct(xs, 10), x2 := Pct(xs, 90), y1 := Pct(ys, 10), y2 := Pct(ys, 90)
        if !(x2 - x1 >= 180 && y2 - y1 <= 60) {
            rows := Map(), best := 0, by := 0
            for y in ys
                rows[y] := rows.Get(y, 0) + 1
            for y, n in rows
                if n > best
                    best := n, by := y
            lo := by, hi := by
            while rows.Get(lo - 3, 0) >= 3
                lo -= 3
            while rows.Get(hi + 3, 0) >= 3
                hi += 3
            bx := [], bys := []
            for i, y in ys
                if y >= lo && y <= hi
                    bx.Push(xs[i]), bys.Push(y)
            if bx.Length < 80 || hi - lo < 30
                return ""
            x1 := Pct(bx, 10), x2 := Pct(bx, 90), y1 := Pct(bys, 10), y2 := Pct(bys, 90)
        }
        if x2 - x1 < 180 || y2 - y1 > 60
            return ""
        tx := (x1 + x2) // 2
        py := 300
        while py <= 360 {
            px := tx - 120
            while px <= tx + 120 {
                col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                cnt++, dark += ((col >> 16) & 0xFF) + ((col >> 8) & 0xFF) + (col & 0xFF) < 270
                px += 6
            }
            py += 6
        }
    }
    if cnt && dark / cnt < 0.45
        return ""
    return gold >= 120 ? "win" : red >= 120 ? "loss" : ""
}

FindOpenDungeon(&cx, &cy) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        hitX := [], hitY := []
        py := 70
        while py <= 180 {
            runs := [], was := "", runFrom := 0
            px := 140
            while px <= 722 {
                kind := ""
                if px <= 720 {
                    col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    kind := g > 170 && r < 150 && b < 120 ? "g" : r > 200 && g > 130 && b < 100 ? "y" : ""
                }
                if kind !== was {
                    if was != "" {
                        if runs.Length && runs[runs.Length][1] == was && runFrom - runs[runs.Length][3] <= 14
                            runs[runs.Length][3] := px - 2
                        else
                            runs.Push([was, runFrom, px - 2])
                    }
                    was := kind, runFrom := px
                }
                px += 2
            }
            for i, gr in runs {
                if gr[1] !== "g" || gr[3] - gr[2] < 70
                    continue
                if gr[2] >= 215 && gr[2] <= 245 && gr[3] - gr[2] >= 300 && gr[3] - gr[2] <= 380 {
                    hitX.Push(gr[3] - (gr[3] - gr[2]) // 4), hitY.Push(py)
                    continue
                }
                j := i + 1
                while j <= runs.Length {
                    yr := runs[j]
                    if yr[2] - gr[3] > 30
                        break
                    if yr[1] == "y" && yr[3] - yr[2] >= 70 {
                        hitX.Push((yr[2] + yr[3]) // 2), hitY.Push(py)
                        break
                    }
                    if yr[1] == "g" && gr[3] - gr[2] >= 120 && yr[3] - yr[2] >= 120 {
                        hitX.Push((yr[2] + yr[3]) // 2), hitY.Push(py)
                        break
                    }
                    j++
                }
            }
            py += 3
        }
        if hitX.Length < 3
            return false
        cx := MiddleOf(hitX), cy := MiddleOf(hitY)
        return true
    }
    return false
}

MiddleOf(nums) {
    txt := ""
    for n in nums
        txt .= (txt = "" ? "" : ",") n
    txt := Sort(txt, "N D,")
    parts := StrSplit(txt, ",")
    return Integer(parts[parts.Length // 2 + 1])
}

ClickOpenDungeon() {
    t0 := A_TickCount
    while !FindOpenDungeon(&bx, &by) {
        if A_TickCount - t0 > 5000 {
            SaveDebugShot("open_dungeon")
            if ColorShare(440, 116, 520, 138, IsYellowish) >= 0.3 {
                AddLog("Open Dungeon: using its usual spot")
                bx := 480, by := 127
                break
            }
            AddLog("Couldn't see the Open Dungeon button, aiming right of the lobby button")
            ClickDet("EndScreen", 210, -35, 6000)
            return
        }
        Wait(250)
        if !Det("EndScreen") && !FindOpenDungeon(&bx, &by)
            if A_TickCount - t0 > 1500
                return
    }
    t1 := A_TickCount
    while A_TickCount - t1 < 8000 {
        Clk(bx, by)
        if WaitFor(() => !FindOpenDungeon(&nx, &ny), 1500)
            return
        FindOpenDungeon(&bx, &by)
    }
}

RecordRun() {
    global lostRooms, lastRoomI
    inf := InfRound()
    if inf
        InfRecord()
    else if lastResult = "loss" && lastRoomI
        lostRooms[lastRoomI] := (lostRooms.Has(lastRoomI) ? lostRooms[lastRoomI] : 0) + 1
    else if lastResult = "win"
        lostRooms := Map()
    stat.runs++
    if !inf && lastResult = "win"
        stat.wins++
    else if !inf && lastResult = "loss"
        stat.losses++
    stat.streak := inf ? stat.streak : lastResult = "win" ? stat.streak + 1 : lastResult = "loss" ? 0 : stat.streak
    CountPearls()
    CountNmLoot()
    WalkLearn()
    took := FmtTime(A_TickCount - stageStart)
    word := inf ? "Infinite over" (infWave ? " at wave " infWave : "") : (challengeOn ? "Challenge: " : "") (lastResult = "win" ? "Victory" : lastResult = "loss" ? "Defeat" : "Run finished")
    AddLog(word " on " curMap " in " took)
    MultiCount()
    UpdateStats()
    if cfg["hookRuns"] {
        total := stat.wins + stat.losses
        where := "**" curMap "**" (IsInteger(curDepth) ? "   Room " curDepth " of " dungeonTotal : "") "   " took
        shot := A_ScriptDir "\Logs\last_result.png"
        SendWebhook(inf ? word : (challengeOn ? "Challenge: " : "") (lastResult = "win" ? "Victory" : lastResult = "loss" ? "Defeat" : "Stage finished"), where,
            inf ? 0x7DD3FC : lastResult = "loss" ? 0xF43F5E : lastResult = "win" ? 0x4ADE80 : 0x7DD3FC,
            inf ? [["Wave", infWave ? infWave : "not read"], ["Best", infBest], ["Rounds", infRuns]] : PearlFields([["Streak", stat.streak], ["Wins", stat.wins " of " stat.runs], ["Win rate", total ? Round(stat.wins / total * 100) "%" : "–"]]),
            CaptureGamePng(shot) ? shot : "", false)
    }
}

Summary() {
    total := stat.wins + stat.losses
    return stat.wins " won, " stat.losses " lost" (total ? " (" Round(stat.wins / total * 100) "%)" : "")
        . ", " stat.dungeons " dungeon" (stat.dungeons = 1 ? "" : "s") " cleared"
        . (stat.pearlRounds ? ", " ShortNum(stat.pearls) " Summer Pearls" : "")
        . (infRuns ? ", " infRuns " Infinite round" (infRuns = 1 ? "" : "s") " (best wave " infBest ")" : "")
        . (stat.nmRounds ? ", " ShortNum(stat.candy) " Candy, " ShortNum(stat.tickets) " Tickets" : "") ". Running for " FmtTime(A_TickCount - stat.startTick)
}

ResultPearls() {
    global pearlOcrTxt
    if !(XpPanelUp() || Det("Next"))
        return -1
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
        txt := ""
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 150, oy + 336, 368, 36, OcrLang(), tf).Text
        }
        pearlOcrTxt := Trim(RegExReplace(txt, "\s+", " "))
        got := -1, pos := 1
        while pos := RegExMatch(txt, "\+\s*(\d[\d,.]{0,9})(\s*[xX][pP])?", &m, pos) {
            pos += m.Len
            if m[2] != ""
                continue
            n := RegExReplace(m[1], "[^\d]")
            if n != "" && StrLen(n) <= 8
                got := Integer(n)
        }
        if got <= 0 {
            pos := 1
            while pos := RegExMatch(txt, "(\d[\d,.]{1,9})(\s*[xX][pP])?", &m, pos) {
                pos += m.Len
                n := RegExReplace(m[1], "[^\d]")
                if m[2] = "" && n != "" && StrLen(n) <= 8
                    got := Max(got, Integer(n))
            }
        }
        if got > 0
            return got
    }
    return -1
}
global pearlOcrTxt := ""

PearlVote() {
    votes := Map()
    for spot in [[250, 338, 159, 32], [100, 82, 98, 24]]
        for v in PearlMaskReads(spot[1], spot[2], spot[3], spot[4], [6, 3, 5, 4])
            if v > 0
                votes[v] := (votes.Has(v) ? votes[v] : 0) + 1
    best := -1, most := 0
    for v, c in votes
        if c > most || c = most && v > best
            best := v, most := c
    return most >= 2 ? best : -1
}

PearlMaskReads(x, y, w, h, scales) {
    out := []
    for k in scales
        out.Push(-1)
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        on := [], colTop := [], colBot := []
        loop w {
            xx := A_Index - 1, col := [], t := 0, bt := 0
            loop h {
                c := scr.GetColor(ox + x + xx, oy + y + A_Index - 1, 0)
                r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
                p := r >= 215 && b >= 185 && r - g >= 30
                col.Push(p)
                if p {
                    if !t
                        t := A_Index
                    bt := A_Index
                }
            }
            on.Push(col), colTop.Push(t), colBot.Push(bt)
        }
        segs := [], a := 0, st := 0, sb := 0, tall := 0
        loop w + 1 {
            i := A_Index
            if i <= w && colTop[i] {
                if !a
                    a := i, st := colTop[i], sb := colBot[i]
                st := Min(st, colTop[i]), sb := Max(sb, colBot[i])
                continue
            }
            if a {
                segs.Push({a: a, z: i - 1, ht: sb - st + 1})
                tall := Max(tall, sb - st + 1)
                a := 0
            }
        }
        if tall < 8
            return out
        c1 := 0, c2 := 0, want := 0
        for s in segs
            if s.ht >= tall * 0.8 && s.z - s.a >= 2 {
                if !c1
                    c1 := s.a
                c2 := s.z
                want += Max(1, Round((s.z - s.a + 1) / 12))
            }
        if !c1 || want > 8
            return out
        pad := 6, sw := c2 - c1 + 1 + 2 * pad, sh := h + 2 * pad
        ink := (i, j) => i >= pad && i < sw - pad && j >= pad && j < sh - pad && on[c1 + i - pad][j - pad + 1] ? 1 : 0
        for si, k in scales {
            pw := sw * k, ph := sh * k
            pix := Buffer(pw * ph * 4, 0xFF)
            fr := []
            loop k
                fr.Push((k // 2 + A_Index - 0.5) / k - 0.5)
            j := -1
            while j < sh {
                i := -1
                while i < sw {
                    q1 := ink(i, j), q2 := ink(i + 1, j), q3 := ink(i, j + 1), q4 := ink(i + 1, j + 1)
                    if q1 + q2 + q3 + q4 {
                        loop k {
                            oy := k * j + k // 2 + A_Index - 1, fy := fr[A_Index]
                            if oy < 0 || oy >= ph
                                continue
                            loop k {
                                ox := k * i + k // 2 + A_Index - 1, fx := fr[A_Index]
                                if ox < 0 || ox >= pw
                                    continue
                                v := (q1 * (1 - fx) + q2 * fx) * (1 - fy) + (q3 * (1 - fx) + q4 * fx) * fy
                                gr := Round(255 * (1 - v))
                                NumPut("uint", 0xFF000000 | (gr << 16) | (gr << 8) | gr, pix, (oy * pw + ox) * 4)
                            }
                        }
                    }
                    i++
                }
                j++
            }
            bi := Buffer(40, 0)
            NumPut("uint", 40, bi, 0), NumPut("int", pw, bi, 4), NumPut("int", -ph, bi, 8)
            NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
            hbm := DllCall("CreateDIBSection", "ptr", 0, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
            if !hbm
                continue
            DllCall("RtlMoveMemory", "ptr", bits, "ptr", pix, "uptr", pw * ph * 4)
            txt := ""
            try txt := OCR.FromBitmap(hbm, OcrLang()).Text
            DllCall("DeleteObject", "ptr", hbm)
            for pair in [["O", "0"], ["o", "0"], ["D", "0"], ["l", "1"], ["I", "1"], ["|", "1"], ["S", "5"], ["B", "8"], ["Z", "2"], ["g", "9"]]
                txt := StrReplace(txt, pair[1], pair[2], true)
            v := RegExReplace(txt, "[^\d]")
            if StrLen(v) = want
                out[si] := Integer(v)
        }
    }
    return out
}

CountPearls() {
    global pearlOcrTxt
    stat.lastPearls := -1
    if !FoolMode()
        return
    static toldMiss := false
    n := -1, t0 := A_TickCount
    pearlOcrTxt := ""
    loop {
        if (n := PearlVote()) > 0 || A_TickCount - t0 >= 5000
            break
        Wait(300)
    }
    if n <= 0
        n := ResultPearls()
    if n > 0 {
        stat.pearls += n, stat.pearlRounds++, stat.lastPearls := n
        AllTimePearls(n)
        AddLog("Summer Pearls: +" Commas(n) "  (" Commas(stat.pearls) " this session)")
    } else {
        stat.pearlMissed++
        AddLog("Summer Pearls: couldn't read this round's amount (" Commas(stat.pearls) " this session)"
            . (pearlOcrTxt != "" ? "  read: " SubStr(pearlOcrTxt, 1, 60) : ""))
        if !toldMiss
            toldMiss := true, SaveDebugShot("pearls_unread")
    }
    try %"PearlsChanged"%()
}

AllTimePearls(add := 0) {
    static n := -1
    file := A_ScriptDir "\Settings\totals.ini"
    if n < 0 {
        v := IniRead(file, "AllTime", "SummerPearls", "")
        if IsInteger(v)
            n := Integer(v)
        else {
            n := 0
            try {
                loop read A_ScriptDir "\Logs\log.txt"
                    if RegExMatch(A_LoopReadLine, "Summer Pearls: \+([\d,]+)", &m)
                        n += Integer(StrReplace(m[1], ","))
            }
            try IniWrite n, file, "AllTime", "SummerPearls"
            if n > 0
                AddLog("All-time Summer Pearls: started from the " Commas(n) " already in the log")
        }
    }
    if add > 0 {
        n += add
        try IniWrite n, file, "AllTime", "SummerPearls"
        catch as e
            AddLog("Couldn't save the all-time Summer Pearls: " e.Message)
    }
    return n
}

CountNmLoot(again := false) {
    if !NightmareMode()
        return
    static toldMiss := false
    if again && stat.lastCandy > 0
        return
    stat.lastCandy := -1, stat.lastTickets := -1
    c := -1, t := -1, txt := "", prev := "", t0 := A_TickCount
    extraDone := nightmareExtraAt >= stageStart, extraTried := false
    loop {
        if !extraTried && NightmareExtraUp() {
            extraTried := true, extraDone := true
            AddLog("Nightmare: Extra Rewards first, then the Candy and Tickets")
            NightmareExtra()
            c := -1, t := -1, prev := "", t0 := A_TickCount
            continue
        }
        rc := -1, rt := -1
        NmLootRead(&rc, &rt, &txt)
        if rc > 0 {
            c := rc, t := rt
            if prev = rc "/" rt && (extraDone || A_TickCount - t0 >= 2000)
                break
            prev := rc "/" rt
        } else
            prev := ""
        if A_TickCount - t0 >= 5000 && (c > 0 || A_TickCount - t0 >= 15000 || !(XpPanelUp() || Det("Next")))
            break
        Wait(300)
    }
    if c > 0 {
        t := Max(t, 0)
        if again
            stat.nmMissed := Max(0, stat.nmMissed - 1)
        AllTimeNm("Candy", c), stat.candy += c, stat.lastCandy := c
        if t > 0
            AllTimeNm("Tickets", t)
        stat.tickets += t, stat.lastTickets := t
        stat.nmRounds++
        AddLog("Nightmare: +" Commas(c) " Candy, +" Commas(t) " Tickets" (again ? " (read after the popups)" : "") "  ("
            . Commas(stat.candy) " Candy, " Commas(stat.tickets) " Tickets this session)")
    } else if !again {
        stat.nmMissed++
        AddLog("Nightmare: couldn't read this round's Candy and Tickets" (txt != "" ? "  read: " SubStr(txt, 1, 60) : ""))
        if !toldMiss
            toldMiss := true, SaveDebugShot("nmloot_unread")
    }
    try %"NmLootChanged"%()
}

NmLootRead(&c, &t, &txt) {
    nums(s) {
        out := [], pos := 1
        while pos := RegExMatch(s, "(\d[\d,.]{0,9})", &m, pos) {
            pos += m.Len
            n := RegExReplace(m[1], "[^\d]")
            if n != "" && StrLen(n) <= 8 && Integer(n) > 0
                out.Push(Integer(n))
        }
        return out
    }
    icons := 0, reads := []
    try {
        got := NmLootMask(&icons)
        if icons
            reads.Push(got)
    }
    if !icons
        for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
            got := ""
            try {
                WinGetClientPos &ox, &oy, , , RBX
                got := OCR.FromRect(ox + 150, oy + 336, 368, 36, OcrLang(), tf).Text
            }
            reads.Push(got)
        }
    for got in reads {
        txt := Trim(RegExReplace(got, "\s+", " "))
        if RegExMatch(got, "[xX][pP]")
            a := nums(RegExReplace(got, "^.*?[xX][pP]"))
        else {
            a := nums(got)
            a := a.Length >= 2 && a.Length <= 3 ? (a.RemoveAt(1), a) : []
        }
        if (icons = 1 || icons = 2) ? a.Length = icons : (a.Length = 1 || a.Length = 2) {
            c := a[1], t := a.Length = 2 ? a[2] : 0
            return
        }
    }
}

NmLootMask(&icons) {
    icons := 0, txt := ""
    WinGetClientPos &ox, &oy, , , RBX
    Fresh()
    scr := FindText()
    icon := Map(), x0 := 0, mark := false, x := 150
    while x <= 519 {
        lit := false
        if x <= 518 {
            y := 340
            while y <= 371 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                mx := Max(r, g, b), d := mx - Min(r, g, b)
                if mx >= 90 {
                    lit := true
                    if d >= mx * 0.3 && ((r = mx && g - b < d * 0.13) || (b = mx && r - g > d / 3)) {
                        mark := true
                        break
                    }
                }
                y++
            }
        }
        if lit {
            if !x0
                x0 := x
        } else {
            if x0 && mark {
                icons++
                loop x - x0
                    icon[x0 + A_Index - 1] := true
            }
            x0 := 0, mark := false
        }
        x++
    }
    if !icons
        return ""
    k := 4, pad := 6, w := 369, h := 34
    pw := (w + 2 * pad) * k, ph := (h + 2 * pad) * k
    pix := Buffer(pw * ph * 4, 0xFF)
    loop h {
        yy := A_Index - 1
        loop w {
            xx := A_Index - 1
            if icon.Has(150 + xx)
                continue
            col := scr.GetColor(ox + 150 + xx, oy + 338 + yy, 0)
            r := (col >> 16) & 0xFF, b := col & 0xFF
            if r < 150 || r - b < 60
                continue
            loop k {
                base := (((yy + pad) * k + A_Index - 1) * pw + (xx + pad) * k) * 4
                loop k
                    NumPut("uint", 0xFF000000, pix, base + (A_Index - 1) * 4)
            }
        }
    }
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", pw, bi, 4), NumPut("int", -ph, bi, 8)
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    hbm := DllCall("CreateDIBSection", "ptr", 0, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    if !hbm
        return ""
    DllCall("RtlMoveMemory", "ptr", bits, "ptr", pix, "uptr", pw * ph * 4)
    try txt := OCR.FromBitmap(hbm, OcrLang()).Text
    DllCall("DeleteObject", "ptr", hbm)
    return txt
}

AllTimeNm(kind, add := 0) {
    static n := Map()
    file := A_ScriptDir "\Settings\totals.ini"
    if !n.Has(kind) {
        v := IniRead(file, "AllTime", "Nightmare" kind, "")
        n[kind] := IsInteger(v) ? Integer(v) : 0
    }
    if add > 0 {
        n[kind] += add
        try IniWrite n[kind], file, "AllTime", "Nightmare" kind
        catch as e
            AddLog("Couldn't save the all-time " kind ": " e.Message)
    }
    return n[kind]
}

PearlFields(fields) {
    if FoolMode() && (stat.pearlRounds || stat.pearlMissed)
        fields.Push(["Summer Pearls", (stat.lastPearls > 0 ? "+" ShortNum(stat.lastPearls) : "not read") "`n" ShortNum(stat.pearls) " this session"])
    if NightmareMode() && (stat.nmRounds || stat.nmMissed) {
        fields.Push(["Candy", (stat.lastCandy > 0 ? "+" ShortNum(stat.lastCandy) : "not read") "`n" ShortNum(stat.candy) " this session"])
        fields.Push(["Tickets", (stat.lastTickets >= 0 ? "+" ShortNum(stat.lastTickets) : "not read") "`n" ShortNum(stat.tickets) " this session"])
    }
    return fields
}

NmStopHook() {
    if !stat.nmRounds && !stat.nmMissed
        return
    f := [["Candy", ShortNum(stat.candy)], ["Tickets", ShortNum(stat.tickets)], ["Rounds", stat.nmRounds + stat.nmMissed], ["Time", FmtTime(A_TickCount - stat.startTick)]]
    if stat.nmMissed
        f.Push(["Not read", stat.nmMissed " round" (stat.nmMissed = 1 ? "" : "s")])
    try SendWebhook("Session finished: " ShortNum(stat.candy) " Candy, " ShortNum(stat.tickets) " Tickets", Summary(), 0xDC2626, f)
}

PearlsStopHook() {
    if !stat.pearlRounds && !stat.pearlMissed
        return
    f := [["Summer Pearls", ShortNum(stat.pearls)], ["Rounds", stat.pearlRounds + stat.pearlMissed], ["Time", FmtTime(A_TickCount - stat.startTick)]]
    if stat.pearlMissed
        f.Push(["Not read", stat.pearlMissed " round" (stat.pearlMissed = 1 ? "" : "s")])
    try SendWebhook("Session finished: " ShortNum(stat.pearls) " Summer Pearls", Summary(), 0xF472B6, f)
}

ShortNum(n) {
    n := Integer(n)
    for u in [[1000000000, "b"], [1000000, "m"], [1000, "k"]]
        if n >= u[1] {
            t := Floor(n * 10 / u[1])
            return (Mod(t, 10) ? Floor(t / 10) "." Mod(t, 10) : Floor(t / 10)) u[2]
        }
    return String(n)
}

Commas(n) {
    s := String(Integer(n)), out := ""
    while StrLen(s) > 3
        out := "," SubStr(s, -3) out, s := SubStr(s, 1, StrLen(s) - 3)
    return s out
}

IsDisconnected() {
    static lastAt := 0, lastRes := false, told := false
    if !(PixelIs(430, 384, 0xFFFFFF) && PixelIs(489, 341, 0x393B3D))
        return false
    if A_TickCount - lastAt < 5000
        return lastRes
    lastAt := A_TickCount
    txt := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 180, oy + 170, 440, 260, OcrLang(), {scale: 2, grayscale: true}).Text
    }
    global discoText := txt
    lastRes := !RegExMatch(txt, "[A-Za-z]{3}") || RegExMatch(txt, "i)disconnect|reconnect|connection|kicked|leave|lost|error code|shut ?down")
    if !lastRes && !told {
        told := true
        AddLog("Something looked like Roblox's disconnect box but isn't, carrying on")
        SaveDebugShot("not_disconnected")
    }
    return lastRes
}

global discoText := ""
DisconnectBoxUp() {
    global discoText
    if !(PixelIs(430, 384, 0xFFFFFF) && PixelIs(489, 341, 0x393B3D))
        return false
    txt := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 180, oy + 170, 440, 260, OcrLang(), {scale: 2, grayscale: true}).Text
    }
    discoText := txt
    return !RegExMatch(txt, "[A-Za-z]{3}") || RegExMatch(txt, "i)disconnect|reconnect|connection|kicked|leave|lost|error code|shut ?down")
}

SameAccount(txt) => RegExMatch(txt, "i)same\s*acc[o0]unt|different\s*dev[il1]ce|launched\s*experience|code:?\s*\(?273")

RobloxAppPage() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        return IsAppNav(OCR.FromRect(ox, oy + 40, 90, 320, OcrLang(), {scale: 2, grayscale: true}).Text)
    }
    return false
}

IsAppNav(txt) {
    n := 0
    for w in ["home", "moments", "chat"]
        n += !!RegExMatch(txt, "im)^\W*" w "\W*$")
    return n >= 2
}

CheckConnection(force := false) {
    global stageActive, wdBusy, wdRoundAt
    if MultiSolo() && multiBig != 1
        return MultiExtraConnection(force)
    if !force && WinExist(RBX) && !IsDisconnected()
        return false
    if !force && WinExist(RBX) && SameAccount(discoText)
        return StopSameAccount()
    if !force
        PartyDisconnected(!WinExist(RBX))
    AddLog(WinExist(RBX) ? "Disconnected! Reconnecting..." : "Roblox is closed, reopening it...")
    SendWebhook("Disconnected", "Trying to reconnect.`n" Summary(), 0xF59E0B)
    stageActive := false
    wdBusy := true
    try {
        if !force && WinExist(RBX) {
            if ReconnectHere() {
                AddLog("Reconnected")
                return true
            }
            if SameAccount(discoText)
                return StopSameAccount()
            AddLog("Reconnect didn't bring it back, opening Roblox again")
            CloseRoblox()
        }
        loop 5 {
            if A_Index > 1 && WinExist(RBX) {
                AddLog("Roblox didn't get to the Anime Adventures lobby (another game, or stuck loading). Closing it and trying again"
                    . (Trim(cfg["psLink"]) != "" ? ". Check your private server link in Settings: it has to be an Anime Adventures server" : ""))
                SaveDebugShot("wrong_game")
                CloseRoblox()
            }
            Launch(A_Index)
            Wait(15000)
            t0 := A_TickCount
            while A_TickCount - t0 < 150000 {
                if WinExist(RBX) {
                    FixWindow()
                    try WinActivate RBX
                    Sleep 200
                    if Det("Lobby") {
                        AddLog("Reconnected")
                        return true
                    }
                    if RobloxAppPage() {
                        AddLog("Roblox opened its app page instead of Anime Adventures. Opening the game again")
                        SaveDebugShot("roblox_app")
                        break
                    }
                    Clk(490, 400)
                }
                Wait(5000)
            }
            AddLog("Not back yet, trying again (" A_Index "/5)")
        }
        AddLog("Couldn't reconnect, stopping")
        StopMacro()
        Chk()
    } finally {
        wdBusy := false
        wdRoundAt := WdNow()
    }
}

StopSameAccount() {
    AddLog("Roblox error 273: this account was opened in another Roblox too (another window or PC). Stopped, so the two don't keep kicking each other. Close the other one, then start again")
    SaveDebugShot("same_account")
    SendWebhook("Stopped: account opened twice", "This account was opened in another Roblox too (error 273).`n" Summary(), 0xDC2626)
    StopMacro()
    Chk()
    return true
}

ReconnectHere() {
    Clk(430, 384)
    again := false, t0 := A_TickCount
    while A_TickCount - t0 < 60000 {
        Wait(2000)
        Stale()
        up := DisconnectBoxUp()
        if up && SameAccount(discoText)
            return false
        if !up && Det("Lobby")
            return true
        if !again && A_TickCount - t0 > 15000 && up
            again := true, Clk(430, 384)
    }
    return false
}

RejoinToLobby() {
    global stageActive
    stageActive := false
    if MultiSolo() && multiBig != 1
        return MultiExtraConnection(true)
    pid := 0
    try pid := WinGetPID(RBX)
    try WinClose RBX
    closed := false
    try closed := WinWaitClose(RBX, , 10)
    if !closed && pid && ProcessExist(pid) {
        AddLog("Roblox didn't close by itself, closing it")
        try ProcessClose pid
        try ProcessWaitClose pid, 10
    }
    Wait(2000)
    if WinExist(RBX) && pid && WinGetPID(RBX) = pid
        AddLog("Roblox still won't close. Reopening it anyway")
    CheckConnection(true)
}

Launch(try_ := 1) {
    link := PartyLink()
    try {
        if link != ""
            Run link
        else if Mod(try_, 2)
            Run "roblox://experiences/start?placeId=" AA_PLACE_ID
        else
            Run "roblox://placeId=" AA_PLACE_ID
    } catch as err {
        AddLog("Couldn't open Roblox: " err.Message)
    }
}

CloseRoblox() {
    if !WinExist(RBX)
        return
    pid := 0
    try pid := WinGetPID(RBX)
    try WinClose RBX
    closed := false
    try closed := WinWaitClose(RBX, , 10)
    if !closed && pid && ProcessExist(pid) {
        try ProcessClose pid
        try ProcessWaitClose pid, 10
    }
    Wait(2000)
}

EnsureRoblox() {
    static lastCheck := 0, fails := 0
    if !WinExist(RBX)
        return false
    if A_TickCount - lastCheck > 3000 {
        lastCheck := A_TickCount
        mm := 0
        try mm := WinGetMinMax(RBX)
        bad := mm = -1 || (fails < 3 && !WindowOk())
        if bad {
            AddLog(mm = -1 ? "Roblox was minimized, bringing it back" : "Roblox moved out of the macro's frame, putting it back")
            fails := FixWindow() ? 0 : fails + 1
            Wait(500)
        }
    }
    FocusRoblox()
    return true
}

FocusRoblox() {
    static told := 0
    if !WinExist(RBX) || WinActive(RBX)
        return
    try WinActivate RBX
    Sleep 120
    if WinActive(RBX)
        return
    fg := ""
    try fg := WinGetProcessName("A")
    try {
        WinGetClientPos &ox, &oy, &cw, , RBX
        old := A_CoordModeMouse
        CoordMode "Mouse", "Screen"
        try MouseClick "Left", ox + cw // 2, oy + 110, 1, 0
        CoordMode "Mouse", old
        Sleep 150
    }
    if A_TickCount - told > 300000 {
        told := A_TickCount
        AddLog("Another window" (fg != "" ? " (" fg ")" : "") " had the focus, so the macro's clicks and keys went there. Clicked into Roblox to take it back. Leave the other windows alone while the macro plays")
    }
}

FixWindow() {
    if !WinExist(RBX)
        return false
    try {
        if WinGetMinMax(RBX) != 0
            WinRestore RBX
        loop 2 {
            if HasFrame()
                break
            WinActivate RBX
            Sleep 150
            Send "{F11}"
            Sleep 900
        }
        loop 3 {
            WinMove , , WIN_W, WIN_H, RBX
            Sleep 150
            DockGui()
            Sleep 100
            if WindowOk()
                break
        }
        Stale()
        if WindowOk()
            return true
        SnapWhy()
        return false
    }
    return false
}

SnapWhy() {
    static told := false
    if told || !WinExist(RBX)
        return
    told := true
    why := [], fix := ""
    try {
        WinGetPos &x, &y, &w, &h, RBX
        WinGetClientPos , , &cw, &ch, RBX
        why.Push("size " w "x" h " (wanted " WIN_W "x" WIN_H ")" (HasFrame() ? "" : ", no window border (fullscreen?)"))
        pid := WinGetPID(RBX)
        path := ""
        try path := ProcessGetPath(pid)
        if InStr(path, "WindowsApps") {
            why.Push("the Microsoft Store Roblox")
            fix := "Install Roblox from roblox.com instead of the Microsoft Store: the Store version can't be moved by the macro"
        }
        if ProcElevated(pid) && !A_IsAdmin {
            why.Push("Roblox runs as administrator, the macro doesn't")
            fix := "Close Roblox and open it normally (not as administrator), or right-click the macro and choose Run as administrator"
        }
        if A_ScreenDPI != 96
            why.Push("Windows scaling " Round(A_ScreenDPI / 96 * 100) "%")
        if !HasFrame() && fix = ""
            fix := "Press F11 in Roblox to leave fullscreen, then F1"
        if fix = ""
            fix := "Close Roblox, open it again and press F1 (Snap Roblox). Still not: right-click the macro, Run as administrator"
    }
    AddLog("Roblox didn't snap into the frame (" (why.Length ? Join(why, ", ") : "no details") "). " fix)
}
ProcElevated(pid) {
    elevated := false
    h := DllCall("OpenProcess", "UInt", 0x1000, "Int", 0, "UInt", pid, "Ptr")
    if !h
        return false
    tok := 0
    if DllCall("advapi32\OpenProcessToken", "Ptr", h, "UInt", 0x0008, "Ptr*", &tok) {
        buf := Buffer(4, 0), ret := 0
        if DllCall("advapi32\GetTokenInformation", "Ptr", tok, "Int", 20, "Ptr", buf, "UInt", 4, "UInt*", &ret)
            elevated := NumGet(buf, 0, "UInt") != 0
        DllCall("CloseHandle", "Ptr", tok)
    }
    DllCall("CloseHandle", "Ptr", h)
    return elevated
}

HasFrame() {
    try {
        WinGetPos , , &w, &h, RBX
        WinGetClientPos , , &cw, &ch, RBX
        return w - cw >= 4 && h - ch >= 20
    }
    return false
}

KeepAwake() {
    static at := -60000
    if A_TickCount - at < 20000
        return
    at := A_TickCount
    try DllCall("SetThreadExecutionState", "UInt", 3)
}

PictureSmall() {
    if !WindowOk()
        return false
    try {
        WinGetClientPos &ox, &oy, &cw, &ch, RBX
        if cw < 700 || ch < 500
            return false
        Stale()
        Fresh()
        scr := FindText()
        base := scr.GetColor(ox + 600, oy + 450, 0) & 0xFFFFFF
        y := 20
        while y <= 580 {
            x := y < 310 ? MULTI_W + 20 : 20
            while x <= 780 {
                if ColorFar(scr.GetColor(ox + x, oy + y, 0), base, 12)
                    return false
                x += 40
            }
            y += 40
        }
        hits := 0, total := 0, y := 20
        while y <= MULTI_H - 20 {
            x := 20
            while x <= MULTI_W - 20 {
                total++, hits += ColorFar(scr.GetColor(ox + x, oy + y, 0), base, 40)
                x += 20
            }
            y += 20
        }
        return hits >= total * 0.3
    }
    return false
}

ColorFar(c, b, by) => Abs(((c >> 16) & 0xFF) - ((b >> 16) & 0xFF)) > by || Abs(((c >> 8) & 0xFF) - ((b >> 8) & 0xFF)) > by || Abs((c & 0xFF) - (b & 0xFF)) > by

PictureRedraw() {
    global multiSwapping
    was := multiSwapping, multiSwapping := true
    try {
        WinMove , , WIN_W - 60, WIN_H - 60, RBX
        Sleep 400
        FixWindow()
        Sleep 600
        if !PictureSmall()
            return true
        WinMinimize RBX
        Sleep 500
        WinRestore RBX
        Sleep 500
        FixWindow()
        Sleep 900
        return !PictureSmall()
    } catch
        return false
    finally
        multiSwapping := was
}

PictureCheck(wait := true) {
    static at := 0, lastFix := -60000
    if wait {
        if A_TickCount - at < 5000
            return true
        at := A_TickCount
    }
    if !PictureSmall()
        return true
    t0 := A_TickCount
    while A_TickCount - t0 < 1500 {
        Sleep 150
        if !PictureSmall()
            return true
    }
    if !wait && A_TickCount - lastFix < 15000
        return false
    AddLog("Roblox's picture stayed small in the big window, so clicks would miss. Redrawing it")
    lastFix := A_TickCount
    if PictureRedraw() {
        AddLog("The picture fills the window again")
        return true
    }
    if !wait
        return false
    AddLog("It's still small. Waiting for it, trying again every 15 s (is the screen off or the PC locked?)")
    SaveDebugShot("picture_small")
    try SendWebhook("Roblox's picture is stuck", "It stays small in the big window, so the macro waits. Check that the screen is on and the PC isn't locked.", 0xF59E0B)
    loop {
        Step("waiting for Roblox's picture to fill the window")
        Wait(15000)
        if !PictureSmall() || PictureRedraw() {
            AddLog("The picture fills the window again, going on")
            Stale()
            return true
        }
    }
}

WindowOk() {
    if !WinExist(RBX)
        return false
    try {
        WinGetPos &x, &y, &w, &h, RBX
        if w != WIN_W || h != WIN_H || !HasFrame()
            return false
        MG.GetPos(&gx, &gy)
        return Abs(x - (gx + STRIP + CAP_X)) <= 1 && Abs(y - (gy + CAP_Y)) <= 1
    }
    return false
}

Snap() {
    global snapTick
    if !WinExist(RBX)
        return false
    try {
        WinGetPos &wx, &wy, &ww, &wh, RBX
        FindText().ScreenShot(wx, wy, wx + ww + 40, wy + wh + 10)
        snapTick := A_TickCount
        return true
    }
    return false
}

Stale() {
    global snapTick
    snapTick := 0
}

Fresh() => (A_TickCount - snapTick <= SNAP_AGE) || Snap()

Tolerance() {
    static tols := [0, 0.05, 0.1]
    i := cfg["tolerance"]
    return (i >= 1 && i <= 3) ? tols[i] : 0.05
}

FT(&X := "", &Y := "", x1 := 0, y1 := 0, x2 := 0, y2 := 0, err1 := 0, err0 := 0, text := "", strict := false, all := 0) {
    dx := 0, dy := 0, shot := 1
    try {
        if WinExist(RBX) {
            WinGetPos &wx, &wy, , , RBX
            dx := wx - CAP_X, dy := wy - CAP_Y
            shot := Fresh() ? 0 : 1
        }
    }
    tol := strict ? 0.0001 : Max(Tolerance(), 0.0001)
    e1 := strict ? 0.0001 : Max(err1, tol), e0 := strict ? 0.0001 : Max(err0, tol)
    ok := FindText(&X, &Y, x1 + dx, y1 + dy, x2 + dx, y2 + dy, e1, e0, text, shot, all)
    if ok && IsNumber(X) && IsNumber(Y)
        X -= dx, Y -= dy
    return ok
}

Seen(x1, y1, x2, y2, pattern, err := 0, strict := false) {
    if pattern = ""
        return false
    return FT(&fx, &fy, x1, y1, x2, y2, err, err, pattern, strict) ? true : false
}

ImgFind(files, cx1, cy1, cx2, cy2, &ix := "", &iy := "", variation := 15, err := 0.0001) {
    if !WinExist(RBX)
        return false
    try WinGetClientPos &ox, &oy, , , RBX
    catch
        return false
    Fresh()
    hexVar := Format("{:06X}", variation << 16 | variation << 8 | variation)
    spec := ""
    for f in (files is Array ? files : [files])
        spec .= "|##" hexVar "$" f
    try ok := FindText(&rx, &ry, ox + cx1, oy + cy1, ox + cx2, oy + cy2, err, err, spec, 0, 0)
    catch
        ok := 0
    if !ok
        return false
    ix := ok[1].x - ox, iy := ok[1].y - oy
    return true
}

PlayerMenuHook() {
    static busy := false, last := 0
    if busy || camBusy || camFineBusy || settingsBusy || !stageActive || A_TickCount - last < 1500
        return
    busy := true
    try
        ClosePlayerMenu()
    finally {
        busy := false
        last := A_TickCount
    }
}

ClosePlayerMenu() {
    static lastLog := 0
    if camBusy || camFineBusy
        return false
    if !ImgFind(PlayerMenuTitles, 250, 60, 816, 560, &tx, &ty, 40, 0.15)
        return false
    xx := tx + 98, xy := ty - 84
    if A_TickCount - lastLog > 5000 {
        AddLog("Player menu found (Titles), clicking its X at " xx ", " xy)
        lastLog := A_TickCount
    }
    Step("closing the player menu")
    Clk(xx, xy)
    Wait(300)
    return true
}

StartPlayerMenuCheck() {
    Step("checking for an open player menu")
    closed := 0
    loop 3 {
        Snap()
        if !ClosePlayerMenu()
            break
        closed++
        Wait(400)
        Stale()
    }
    if closed && ImgFind(PlayerMenuTitles, 250, 60, 816, 560, , , 40, 0.15)
        AddLog("Start: a player menu is open and its X didn't close it. Close it in Roblox")
    else if closed
        AddLog("Start: closed an open player menu")
}

PixelIs(x, y, color) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        return (FindText().GetColor(ox + x, oy + y, 0) & 0xFFFFFF) = color
    }
    return false
}

Chk() {
    if (!running && !manualRun) || (manualRun && cancelManual)
        throw MacroStop("stopped")
    if paused && running {
        ReleaseKeys()
        Step("paused  (F4 to carry on)")
        PauseCardShow()
        while paused && running
            Sleep 100
        if PauseCardClose()
            Sleep 50
        if !running
            throw MacroStop("stopped")
        Stale()
    }
    WatchdogCheck()
    PartyCheck()
}

global wdRoundAt := 0, wdFires := 0, wdBusy := false, wdStepTold := Map(), wdLastAt := 0, wdInStage := false
WdNow() => A_TickCount
WatchdogCheck() {
    global wdRoundAt, wdFires, wdStepTold, wdLastAt, wdInStage
    now := WdNow()
    if wdBusy || !running || paused || manualRun {
        wdRoundAt := now
        return
    }
    if now - wdLastAt < 1000
        return
    wdLastAt := now
    if !wdRoundAt
        wdRoundAt := now
    st := IsSet(stepNow) ? stepNow : ""
    if stageActive {
        if !wdInStage
            wdStepTold := Map(), wdInStage := true
        wdRoundAt := now, wdFires := 0
        if InStr(st, "place slot") && IsSet(stepAt) && now - stepAt >= 180000 && !wdStepTold.Has(st) {
            wdStepTold[st] := true
            WatchdogStepStuck(st)
        }
        return
    }
    wdInStage := false
    if InStr(st, "waiting for you to type") || InStr(st, "party:") {
        wdRoundAt := now
        return
    }
    if now - wdRoundAt >= 240000 {
        wdFires++
        throw MacroRecover("Nothing happened for 4 minutes: no round started (last step: " st "). "
            . (wdFires >= 2 ? "Rejoining your server" : "Going back to the lobby"))
    }
}

WatchdogStepStuck(st) {
    if RegExMatch(st, "place slot (\d)", &m) {
        n := Integer(m[1])
        AddLog("Slot " n ": still waiting to place it after 3 minutes (yen " ReadYen() ", its price " SlotCost(n)
            . ", its card looks " (SlotReady(n) ? "ready" : "greyed out") ")")
    } else
        AddLog("Still on '" st "' after 3 minutes")
    DbgSaveSoon("stuck: " st)
}

WatchdogRecover(msg) {
    global wdBusy, wdRoundAt
    wdBusy := true
    try {
        AddLog(msg)
        DbgSaveSoon("stuck: no round for 4 minutes")
        try SendWebhook("Macro was stuck", msg, 0xF59E0B)
        if wdFires >= 2
            RejoinToLobby()
        else {
            Stale()
            if !Det("Lobby") && !BackToLobby()
                RejoinToLobby()
        }
    } finally {
        wdBusy := false
        wdRoundAt := WdNow()
    }
}

Wait(ms) {
    endT := A_TickCount + ms
    loop {
        Chk()
        FoolWaitHook()
        PlayerMenuHook()
        PromoHook()
        left := endT - A_TickCount
        if left <= 0
            break
        Sleep Min(left, 50)
    }
}

WaitFor(fn, timeout, step := 100) {
    t0 := A_TickCount
    loop {
        if fn()
            return true
        if A_TickCount - t0 >= timeout
            return false
        Wait(step)
    }
}

WaitDet(name, timeout, &x := "", &y := "") {
    t0 := A_TickCount
    loop {
        if Det(name, &x, &y)
            return true
        if A_TickCount - t0 >= timeout
            return false
        Wait(100)
    }
}

ClickDet(name, ox, oy, maxMs := 20000) {
    t0 := A_TickCount
    while Det(name, &fx, &fy) {
        if A_TickCount - t0 > maxMs {
            AddLog("The " DetDefs()[name].label " wouldn't go away, moving on")
            return false
        }
        Clk(fx + ox, fy + oy)
        WaitFor(() => !Det(name), 1000)
    }
    return true
}

global voteClick := false
ICWindowUp(&fx := 0, &fy := 0) {
    if FT(&fx, &fy, 325, 520, 489, 587, 0.15, 0.15, ModeCancel)
        return true
    if ColorShare(355, 424, 447, 452, (r, g, b) => g >= 150 && r <= 140 && b <= 110) >= 0.4
        && ColorShare(355, 512, 447, 540, (r, g, b) => r >= 150 && g <= 70 && b <= 70) >= 0.3 {
        fx := 413, fy := 557
        return true
    }
    return false
}

Clk(x, y, btn := "Left") {
    if !voteClick && FoolMode() && stageActive && x > 130 && x < 670 && y > 140 && y < 520 && VoteOnScreen() {
        ClearVote()
        if VoteOnScreen()
            return
    }
    if paused && running
        Chk()
    try DbgFrame("click " x "," y), DbgNote("click", x "," y (btn != "Left" ? " " btn : ""))
    FocusRoblox()
    RbxMove(x, y)
    Sleep 40
    MouseMove 1, 0, , "R"
    Sleep 30
    MouseClick btn, -1, 0, , , , "R"
    Sleep 120
    Stale()
}

RbxMove(x, y) {
    static told := 0
    try {
        WinGetClientPos &ox, &oy, , , RBX
        old := A_CoordModeMouse
        CoordMode "Mouse", "Screen"
        try MouseMove ox + x, oy + y
        MouseGetPos &mx, &my
        if Abs(mx - ox - x) > 4 || Abs(my - oy - y) > 4 {
            try SendEvent "{Click " (ox + x) " " (oy + y) " 0}"
            MouseGetPos &mx, &my
            how := "SendEvent"
            if Abs(mx - ox - x) > 4 || Abs(my - oy - y) > 4 {
                DllCall("SetCursorPos", "Int", ox + x, "Int", oy + y)
                Sleep 30
                MouseGetPos &mx, &my
                how := "SetCursorPos"
            }
            static toldHow := ""
            if Abs(mx - ox - x) <= 4 && Abs(my - oy - y) <= 4 && toldHow != how {
                toldHow := how
                AddLog("The mouse only moved with " how " (the normal way was blocked)")
            }
            if (Abs(mx - ox - x) > 4 || Abs(my - oy - y) > 4) && A_TickCount - told > 120000 {
                told := A_TickCount
                fg := ""
                try fg := WinGetProcessName("A")
                AddLog("Windows didn't let the macro move the mouse (stuck at " mx "," my ")" (fg != "" ? " (" fg " is in front)" : "")
                    . (A_IsAdmin ? "" : ". If Roblox (or Bloxstrap) was opened as administrator, open it normally, or run the macro as administrator too (right click it, Run as administrator)"))
            }
        }
        CoordMode "Mouse", old
        return
    }
    MouseMove x, y
}

Keys(k) {
    if paused && running
        Chk()
    try DbgNote("key", k)
    FocusRoblox()
    SendKeys(k)
    Stale()
}

CloseChat() {
    if Det("Chat")
        Clk(138, 30)
    ClosePlayerCard()
}

FmtTime(ms) {
    s := ms // 1000
    return s >= 3600 ? Format("{}h {:02}m", s // 3600, Mod(s // 60, 60)) : Format("{}m {:02}s", s // 60, Mod(s, 60))
}

SendWebhook(title, desc, color := 0x7DD3FC, fields := "", imageFile := "", sync := true) {
    ok := false
    for url in WebhookUrls()
        ok := SendWebhookTo(url, title, desc, color, fields, imageFile, sync) || ok
    return ok
}

WebhookUrls() {
    out := []
    more := cfg.Has("webhookMore") ? cfg["webhookMore"] : ""
    for u in StrSplit(Trim(cfg["webhook"]) "|" more, "|", " `t") {
        if u != "" && RegExMatch(u, "i)^https://(\w+\.)?discord(app)?\.com/api/webhooks/")
            && !IndexOf(out, u)
            out.Push(u)
    }
    return out
}

ChestHookUrl() {
    u := cfg.Has("chestHook") ? Trim(cfg["chestHook"]) : ""
    return RegExMatch(u, "i)^https://(\w+\.)?discord(app)?\.com/api/webhooks/") ? u : ""
}

SendWebhookTo(url, title, desc, color := 0x7DD3FC, fields := "", imageFile := "", sync := true) {
    static pending := []
    ts := FormatTime(A_NowUTC, "yyyy-MM-dd") "T" FormatTime(A_NowUTC, "HH:mm:ss") ".000Z"
    emb := '{"title":"' JsonEsc(title) '","color":' color ',"timestamp":"' ts '"'
    if desc != ""
        emb .= ',"description":"' JsonEsc(desc) '"'
    if IsObject(fields) && fields.Length {
        list := ""
        for fld in fields
            list .= (list = "" ? "" : ",") '{"name":"' JsonEsc(fld[1]) '","value":"' JsonEsc(String(fld[2])) '","inline":true}'
        emb .= ',"fields":[' list ']'
    }
    hasImg := imageFile != "" && FileExist(imageFile)
    if hasImg
        emb .= ',"image":{"url":"attachment://result.png"}'
    emb .= ',"footer":{"text":"Fatcobo"}}'
    payload := '{"username":"Fatcobo","embeds":[' emb ']}'
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("POST", url, true)
        if hasImg {
            boundary := "AAMacro" A_TickCount
            req.SetRequestHeader("Content-Type", "multipart/form-data; boundary=" boundary)
            req.Send(MultipartBody(boundary, payload, imageFile))
        } else {
            req.SetRequestHeader("Content-Type", "application/json")
            req.Send(payload)
        }
        if !sync {
            pending.Push(req)
            SetTimer(() => pending.Length && pending.RemoveAt(1), -60000)
            return true
        }
        req.WaitForResponse(8)
        return req.Status >= 200 && req.Status < 300
    }
    return false
}

MultipartBody(boundary, payload, file) {
    img := FileRead(file, "RAW")
    head := "--" boundary "`r`nContent-Disposition: form-data; name=`"payload_json`"`r`nContent-Type: application/json`r`n`r`n" payload
        . "`r`n--" boundary "`r`nContent-Disposition: form-data; name=`"files[0]`"; filename=`"result.png`"`r`nContent-Type: image/png`r`n`r`n"
    tail := "`r`n--" boundary "--`r`n"
    hLen := StrPut(head, "UTF-8") - 1, tLen := StrPut(tail, "UTF-8") - 1
    hb := Buffer(hLen + 1), StrPut(head, hb, "UTF-8")
    tb := Buffer(tLen + 1), StrPut(tail, tb, "UTF-8")
    arr := ComObjArray(0x11, hLen + img.Size + tLen)
    pData := NumGet(ComObjValue(arr), 8 + A_PtrSize, "Ptr")
    DllCall("RtlMoveMemory", "Ptr", pData, "Ptr", hb, "UPtr", hLen)
    DllCall("RtlMoveMemory", "Ptr", pData + hLen, "Ptr", img, "UPtr", img.Size)
    DllCall("RtlMoveMemory", "Ptr", pData + hLen + img.Size, "Ptr", tb, "UPtr", tLen)
    return arr
}

CaptureGamePng(file, x := 0, y := 0, w := 0, h := 0) {
    try {
        WinGetClientPos &ox, &oy, &cw, &ch, RBX
        if w > 0 && h > 0
            ox += x, oy += y, w := Min(w, cw - x), h := Min(h, ch - y)
        else
            w := Min(cw, 800), h := Min(ch, 600)
        if w < 50 || h < 50
            return false
        sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
        mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
        obm := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
        DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", ox, "Int", oy, "UInt", 0x40CC0020)
        DllCall("SelectObject", "Ptr", mdc, "Ptr", obm)
        DllCall("DeleteDC", "Ptr", mdc)
        DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
        GdiplusUp()
        pBmp := 0
        DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hbm, "Ptr", 0, "Ptr*", &pBmp)
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", clsid)
        res := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pBmp, "WStr", file, "Ptr", clsid, "Ptr", 0)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
        DllCall("DeleteObject", "Ptr", hbm)
        return res = 0 && FileExist(file)
    }
    return false
}

GdiplusUp() {
    static token := 0
    if token
        return
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    si := Buffer(24, 0), NumPut("UInt", 1, si)
    tok := 0
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &tok, "Ptr", si, "Ptr", 0)
    token := tok
}

JsonEsc(s) {
    s := StrReplace(s, "\", "\\")
    s := StrReplace(s, '"', '\"')
    s := StrReplace(s, "`r", "")
    s := StrReplace(s, "`n", "\n")
    return StrReplace(s, "`t", " ")
}

BuiltInWalks() {
    static m := 0
    if IsObject(m)
        return m
    m := Map()
    m["Air Craft"] := [
        {checks: [[true, [[AirCraftAngle, 535, 110, 620, 175, 0.15]]]], route: "s+0,s-800,d+1800,d-2800,s+3800,s-4600,end@5600"},
        {checks: [[false, [[AirCraftAngle, 535, 110, 620, 175, 0.15]]]], route: "w+0,w-1000,d+2000,d-3000,w+4000,w-4400,d+5400,d-6400,end@7400"}
    ]
    m["Alien Spaceship"] := [
        {checks: [[true, [[AlienSpaceshipAngle, 0, 244, 48, 278, 0.15]]]], route: "rc73;176@0,end@2500"},
        {checks: [[false, [[AlienSpaceshipAngle, 0, 244, 48, 278, 0.15]]]], route: "rc658;61@0,end@2500"}
    ]
    m["Ant Kingdom"] := [
        {checks: [[true, [[AntKingdomAngle, 531, 205, 582, 251, 0.15]]]], route: "a+0,a-1000,s+2000,s-2500,a+3500,a-4000,s+5000,s-5500,a+6500,a-7400,s+8400,s-8700,a+9700,a-13700,w+14700,w-15700,a+16700,a-17200,w+18200,w-21200,end@22200"},
        {checks: [[false, [[AntKingdomAngle, 531, 205, 582, 251, 0.15]]]], route: "a+0,a-500,s+1500,s-2000,a+3000,a-3500,s+4500,s-5900,a+6900,a-7700,s+8700,s-11700,a+12700,a-15500,w+16500,w-18000,a+19000,a-20500,w+21500,w-23500,a+24500,a-25000,w+26000,w-27000,a+28000,a-28800,end@29800"}
    ]
    m["Cursed Festival"] := [
        {checks: [[true, [[FestivalAngle, 560, 285, 615, 350, 0.15]]]], route: "d+0,d-1800,end@2800"},
        {checks: [[false, [[FestivalAngle, 560, 285, 615, 350, 0.15]]]], route: "a+0,a-1800,end@2800"}
    ]
    m["Fiend City"] := [
        {checks: [], route: "s+0,s-500,a+1000,a-4800,s+5300,s-7300,end@7300"}
    ]
    m["Haunted Academy"] := [
        {checks: [], route: "d+0,d-4700,end@4700"}
    ]
    m["Hellish City"] := [
        {checks: [[true, [[HellishAngle, 370, 210, 465, 265, 0.15]]]], route: "d+0,d-1200,end@1200"},
        {checks: [[false, [[HellishAngle, 370, 210, 465, 265, 0.15]]]], route: "a+0,a-800,w+1300,w-2100,d+2600,d-5000,s+5500,s-6100,end@6100"}
    ]
    m["Magic Hills"] := [
        {checks: [[true, [[MagicHillsBench, 518, 334, 566, 404, 0.2], [MagicHillLegendStageBench, 522, 339, 557, 402, 0.2]]]], route: "d+0,d-500,w+1500,w-4100,d+5100,d-5600,w+6600,w-10600,a+11600,a-12600,w+13600,w-17600,d+18600,d-21100,w+22100,w-24900,d+25900,d-27400,end@28400"},
        {checks: [[false, [[MagicHillsBench, 518, 334, 566, 404, 0.2], [MagicHillLegendStageBench, 522, 339, 557, 402, 0.2]]]], route: "w+0,w-500,a+1500,a-8500,s+9500,s-10900,a+11900,a-15400,w+16400,w-19200,a+20200,a-23700,w+24700,w-25800,end@26800"}
    ]
    m["Magic Town"] := [
        {checks: [], route: "d+0,d-3000,s+5000,s-6200,d+8200,d-11400,end@12400"}
    ]
    m["Mountain Temple"] := [
        {checks: [], route: "w+0,d+0,w-2000,d-2000,end@3000"}
    ]
    m["Navy Bay"] := [
        {checks: [], route: "a+0,w+0,a-1700,w-1700,end@1700"}
    ]
    m["Nightmare Train"] := [
        {checks: [], route: "a+0,a-1800,end@1800"}
    ]
    m["Planet Greenie"] := [
        {checks: [], route: "a+0,w+0,a-2200,w-2200,end@2200"}
    ]
    m["Sand Village"] := [
        {checks: [], route: "s+0,s-700,d+1700,d-4400,s+5400,s-7800,a+8800,a-11200,s+12200,s-14000,end@14000"}
    ]
    m["Shibuya District"] := [
        {checks: [], route: "a+0,a-600,a+1100,w+1100,a-2600,w-2600,end@2600"}
    ]
    m["Snowy Town"] := [
        {checks: [], route: "d+0,d-3000,w+4000,w-5000,end@6000"}
    ]
    m["Space Center"] := [
        {checks: [], route: "d+0,d-2000,w+3000,w-4500,end@4500"}
    ]
    m["Spirit World"] := [
        {checks: [], route: "d+0,w+0,d-4000,w-4000,d+5000,d-6900,w+7900,w-9900,end@10900"}
    ]
    return m
}

FoolMode() => cfg.Has("mode") && cfg["mode"] = "Fool's Hunt"
global foolBusy := false, foolVotes := 0
FoolRandom() => false
FoolWaitHook() {
    global foolBusy, waveDoneAt
    static last := 0
    if foolBusy || camBusy || !stageActive || A_TickCount - last < 700 || !FoolMode()
        return
    last := A_TickCount
    if WaveDoneUp()
        waveDoneAt := A_TickCount
    if !FoolVoteUp() {
        if AdaptationUp()
            AdaptationPick()
        return
    }
    Keys("q")
    Sleep 100
    FoolCardsNow(15000)
}

AdaptationUp() {
    yellow := (r, g, b) => r >= 235 && g >= 200 && g <= 245 && b <= 120
    top := 0, bottom := 0
    loop 7 {
        top := Max(top, ColorShare(150, 295 + A_Index, 370, 295 + A_Index, yellow))
        bottom := Max(bottom, ColorShare(150, 390 + A_Index, 370, 390 + A_Index, yellow))
    }
    return top >= 0.8 && bottom >= 0.8
        && ColorShare(150, 302, 370, 308, (r, g, b) => Max(r, g, b) <= 45) >= 0.7
        && ColorShare(255, 311, 365, 329, (r, g, b) => r >= 230 && g >= 160 && b <= 110) >= 0.05
}

AdaptationPick() {
    global voteClick
    Step("Summer Hunt: picking an Adaptation")
    which := ["middle", "right", "left"]
    for i, x in [260, 337, 184] {
        voteClick := true
        try Clk(x, 342)
        voteClick := false
        Sleep 700
        Stale()
        if !AdaptationUp() {
            AddLog("Summer Hunt: picked an Adaptation (the " which[i] " one)")
            return true
        }
    }
    AddLog("Summer Hunt: the Adaptation choice stayed up after clicking each of the three")
    SaveDebugShot("adaptation")
    return false
}
PlaceKey(mapName) => FoolMode() && mapName != "" && cfg["walks"].Has(mapName " (Fool's Hunt)") ? mapName " (Fool's Hunt)"
    : FoolMode() && VariantBase(mapName) != "" && cfg["walks"].Has(VariantBase(mapName) " (Fool's Hunt)") ? VariantBase(mapName) " (Fool's Hunt)" : mapName
VariantBase(mapName) => RegExMatch(mapName, "^(.+?) \((?!Fool's Hunt)[A-Za-z]+\)$", &m) ? m[1] : ""
FoolTick() {
    global foolBusy
    static last := 0
    if foolBusy || camBusy || !FoolMode() || !stageActive || A_TickCount - last < 1500
        return
    last := A_TickCount
    foolBusy := true
    try FoolCards()
    finally foolBusy := false
}
VoteOnScreen() {
    static lastUp := 0
    if !FoolMode()
        return false
    if FoolVoteUp() {
        lastUp := A_TickCount
        return true
    }
    return A_TickCount - lastUp < 1500
}
global waveDoneAt := 0
WaveDoneUp() => FoolMode() && ColorShare(300, 452, 330, 476, (r, g, b) => g >= 200 && r >= 40 && r <= 160 && b <= 120) >= 0.15
    && ColorShare(467, 452, 497, 476, (r, g, b) => g >= 200 && r >= 40 && r <= 160 && b <= 120) >= 0.15
CardsPause() {
    global waveDoneAt
    if !FoolMode() || !stageActive
        return
    if WaveDoneUp()
        waveDoneAt := A_TickCount
    if A_TickCount - waveDoneAt >= 4000 || VoteOnScreen()
        return
    Step("Summer Hunt: wave done, waiting a moment for the cards")
    while A_TickCount - waveDoneAt < 4000 && !VoteOnScreen() && !StageOver()
        Wait(250)
}

ClearVote() {
    if VoteOnScreen() {
        Keys("q")
        Sleep 100
        FoolCardsNow(15000)
    }
}

StartSummerHunt() {
    Step("lobby: going to Summer Hunt")
    AddLog("In the lobby, going to Summer Hunt")
    if !FoolToPad() {
        AddLog("Couldn't reach the Summer Hunt portal. Send Logs\fools_entry_....bmp in Discord so it can be fixed")
        Wait(3000)
        return
    }
    matched := cfg.Has("foolMatch") && cfg["foolMatch"] && FoolMatchTries(FoolToPad, "Summer Hunt")
    if !matched {
        PlayHere()
        Wait(800)
        SummerOpenPortal()
    }
    Step("waiting for Summer Hunt to start")
    t0 := A_TickCount, backSince := 0, started := 0, clearSince := 0
    while A_TickCount - t0 < 150000 {
        Stale()
        if CaptchaWindowUp() {
            AddLog("A Find Match number window is still open: closing it and going for Find Match again")
            CaptchaClose()
            return
        }
        if !matched && !started && (FoolJoinUp() || OpenPortalRow()) {
            clearSince := 0
            if FoolJoinUp()
                PlayHere(), Wait(800)
            else
                OpenPortalFriends()
            continue
        }
        if SummerStartUp() || PadCancelRed() {
            clearSince := 0
            if !matched && started < 5 && SummerStartUp() {
                started++
                Step("Summer Hunt: Start")
                AddLog("Summer Hunt: pressing Start" (started > 1 ? " (try " started ")" : ""))
                StartClick(401, 463)
                Wait(1500)
            } else
                Wait(250)
            continue
        }
        if LoadingScreenUp() {
            LoadStage()
            return
        }
        if FoolGear() || Det("Lobby")
            clearSince := 0
        else if !clearSince
            clearSince := A_TickCount
        else if A_TickCount - clearSince >= (matched || started ? 4000 : 12000) {
            LoadStage()
            return
        }
        if A_TickCount - t0 > 4000 && Det("Lobby") {
            if !backSince
                backSince := A_TickCount
            else if A_TickCount - backSince > 45000 {
                AddLog("The Summer Hunt didn't start, back in the lobby. Trying again")
                SaveDebugShot("fools_queue")
                return
            }
        }
        Wait(250)
    }
    AddLog("Summer Hunt didn't start within 2.5 minutes. Trying again")
    SaveDebugShot("fools_queue")
}

FindMatchEnd(&cx, &cy) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        xs := [], top := 0, low := 0
        py := 70
        while py <= 180 {
            was := "", runFrom := 0, leftEnd := -99
            px := 20
            while px <= 762 {
                kind := ""
                if px <= 760 {
                    col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    kind := g > 170 && r < 150 && b < 120 ? "g" : r > 200 && g > 130 && b < 100 ? "y" : r <= 110 && g >= 140 && b >= 170 ? "c" : ""
                }
                if kind !== was {
                    wide := px - runFrom
                    if was == "c" && wide >= 130 && wide <= 210 && runFrom - leftEnd <= 24 {
                        xs.Push((runFrom + px) // 2), top := top ? top : py, low := py
                    } else if (was == "g" || was == "y") && wide >= 130 && wide <= 210
                        leftEnd := px
                    was := kind, runFrom := px
                }
                px += 2
            }
            py += 2
        }
        if xs.Length < 3
            return false
        cx := MiddleOf(xs), cy := low - top >= 24 ? (top + low) // 2 : top + 19
        return true
    }
    return false
}

MatchAgain(what, map := "") {
    global foolReplayAt
    Step(what ": looking for Find Match")
    t0 := A_TickCount
    while !FindMatchEnd(&mx, &my) {
        if A_TickCount - t0 > 8000 {
            AddLog(what ": no Find Match button on the results, going back to the lobby for it")
            SaveDebugShot("match_again")
            return false
        }
        Wait(250)
        Stale()
    }
    AddLog(what ": " (lastResult = "win" ? "won" : lastResult = "loss" ? "lost" : "round over") ", pressing Find Match")
    t0 := A_TickCount, clicks := 0, told := false, nextClick := 0
    while A_TickCount - t0 < 200000 {
        Stale()
        if LoadingScreenUp() || Det("VoteStart") {
            LoadStage(map)
            return true
        }
        if CaptchaUp() {
            Step(what ": Find Match, waiting for you to type the number")
            if !told {
                told := true
                AddLog(what ": the game asks for a number. Type it in Roblox yourself, the macro waits")
                Notify("Find Match: type the number in Roblox", "bad")
            }
            Wait(1000)
            continue
        }
        if A_TickCount - t0 > 4000 && Det("Lobby")
            return true
        if A_TickCount >= nextClick && FindMatchEnd(&mx, &my) {
            if ++clicks > 10
                break
            foolReplayAt := A_TickCount
            Clk(mx, my)
            nextClick := A_TickCount + 2500
        } else
            Step(what ": Find Match pressed, waiting for the map to load")
        Wait(400)
    }
    AddLog(what ": no match came up, going back to the lobby to try again")
    SaveDebugShot("match_again")
    return false
}

SummerReplay() {
    if OrderDue() {
        AddLog("Order list: Summer Hunt's time is up, back to the lobby")
        BackToLobby()
        Wait(800)
        return
    }
    if cfg.Has("foolMatch") && cfg["foolMatch"] {
        PartyEndGate("Find Match")
        if !MatchAgain("Summer Hunt") {
            BackToLobby()
            Wait(800)
        }
        return
    }
    AddLog("Summer Hunt: " (lastResult = "win" ? "won" : lastResult = "loss" ? "lost" : "round over") ", replaying")
    Step("replaying Summer Hunt")
    PartyEndGate("Replay")
    ClickOpenDungeon()
    global foolReplayAt := A_TickCount
    Wait(800)
    t0 := A_TickCount
    while A_TickCount - t0 < 10000 {
        Stale()
        if !Det("EndScreen")
            break
        Wait(250)
    }
    if Det("EndScreen")
        return
    Step("waiting for the next round to load")
    t0 := A_TickCount
    while A_TickCount - t0 < 45000 {
        Stale()
        if !FoolGear() || Det("Lobby") || Det("EndScreen")
            break
        Wait(250)
    }
    if !Det("Lobby") && !Det("EndScreen")
        LoadStage()
}

CardEffect(cx) {
    t := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + cx - 75, oy + 244, 150, 95, OcrLang(), {scale: 3, grayscale: true}).Text
    }
    return Trim(RegExReplace(t, "\s+", " "))
}

CardGreen(cx) => ColorShare(cx - 40, 345, cx + 40, 395, (r, g, b) => g > r + 15) >= 0.5

CardPearls(cx) {
    static valid := [30, 50, 70, 100, 150]
    best := 0, seen := false
    for gray in [true, false] {
        t := ""
        try {
            WinGetClientPos &ox, &oy, , , RBX
            t := OCR.FromRect(ox + cx - 78, oy + 244, 156, 26, OcrLang(), {scale: 3, grayscale: gray}).Text
        }
        if !RegExMatch(t, "i)pearl|summer|earls|mmer")
            continue
        seen := true
        t := RegExReplace(t, "(?<=[\d+\s])[Oo](?=[\d%\s])|(?<=\d)[Oo]", "0")
        t := RegExReplace(t, "(?<![A-Za-z])[Il|](?=\d|\s*%)", "1")
        if RegExMatch(t, "(\d{1,3})\s*%", &m) {
            n := Integer(m[1]), near := 0, bd := 1e9
            for v in valid
                if Abs(v - n) < bd
                    near := v, bd := Abs(v - n)
            if n = 7 || n = 70 || n = 170
                near := 70, bd := 0
            else if n = 15 || n = 150
                near := 150, bd := 0
            else if n = 3 || n = 30
                near := 30, bd := 0
            else if n = 10 || n = 100
                near := 100, bd := 0
            else if n = 5 || n = 50
                near := 50, bd := 0
            if bd <= 10 {
                if !best || near > best
                    best := near
            }
        }
    }
    if best
        return best
    return seen ? -1 : 0
}

global voteNew := false

FoolVoteDy() {
    global voteNew, dbgVote
    static halfAt := 0
    if settingsBusy {
        dbgVote := "the game's Settings open: no vote"
        return ""
    }
    white := (r, g, b) => r > 220 && g > 220 && b > 220
    dark := (r, g, b) => r + g + b < 150
    ts := ColorShare(317, 154, 487, 171, white), t := ts >= 0.06
    es := ColorShare(340, 457, 462, 473, white), e := es >= 0.12
    c := 0
    if t + e = 1 {
        hov := CardUnderMouse()
        l := hov = 1 ? -1 : ColorShare(173, 330, 273, 410, dark)
        m := hov = 2 ? -1 : ColorShare(350, 330, 450, 410, dark)
        r := hov = 3 ? -1 : ColorShare(527, 330, 627, 410, dark)
        c := hov = 2 ? l >= 0.85 && r >= 0.85 : m >= 0.65 && (l >= 0.6 || r >= 0.6)
        if c && ColorShare(280, 384, 360, 404, (r, g, b) => g >= 170 && r <= 120 && b <= 90) >= 0.45
            c := false
    }
    dbgVote := Format("title {:.2f}, vote-ends {:.2f}, cards {} = {}", ts, es, c, t + e + c >= 2 ? "UP" : "no")
    if t + e + c >= 2 {
        voteNew := true
        return 0
    }
    if t && stageActive && FoolMode() && A_TickCount - halfAt > 60000 {
        halfAt := A_TickCount
        AddLog("Card title seen without the cards (cards " Round(ColorShare(350, 330, 450, 410, dark), 2)
            ", " Round(ColorShare(527, 330, 627, 410, dark), 2) ")")
        SaveDebugShot("cards_half")
    }
    voteNew := false
    return ""
}
CardUnderMouse() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        old := A_CoordModeMouse
        CoordMode "Mouse", "Screen"
        MouseGetPos &mx, &my
        CoordMode "Mouse", old
        mx -= ox, my -= oy
        if my < 195 || my > 430
            return 0
        return mx >= 143 && mx <= 303 ? 1 : mx >= 320 && mx <= 480 ? 2 : mx >= 498 && mx <= 658 ? 3 : 0
    }
    return 0
}

FoolVoteDyOld() {
    white := (r, g, b) => r > 220 && g > 220 && b > 220
    best := 0, bestDy := 0
    for dy in [0, 6, -6, 12, 18, 24, 30, 36, 42, 48, -12, -18]
        if (sh := ColorShare(327, 408 + dy, 477, 426 + dy, white)) > best {
            best := sh, bestDy := dy
            if dy = 0 && sh >= 0.13
                break
        }
    if best < 0.13
        return ""
    return ColorShare(272, 128 + bestDy, 527, 160 + bestDy, white) >= 0.12 ? bestDy : ""
}

FoolVoteUp() => FoolVoteDy() != ""

FoolCardsNow(maxMs) {
    global foolBusy
    if foolBusy
        return
    foolBusy := true
    try {
        t0 := A_TickCount
        while A_TickCount - t0 < maxMs && FoolVoteUp() {
            FoolCards()
            Wait(300)
        }
    } finally foolBusy := false
}

FoolCards() {
    global foolVotes, voteClick
    static words := [["frostb|bite", "frostbite"], ["hail", "hailstorm"], ["white", "whiteout"], ["perma", "permafrost"], ["ice\s*br|breaker", "icebreaker"], ["bonf", "bonfire"],
        ["firebreak|fire\s*br", "slow"], ["phoen", "phoenix"], ["cind", "cinders"], ["wave|heatw", "heatwave"], ["scor", "scorch"],
        ["dispe", "dispel"], ["mana\s*su", "manasurge"], ["mana\s*sh", "manashield"], ["ward", "arcaneward"], ["arcane\s*st|arc\w*\s*storm", "arcanestorm"], ["leyl|ley\s*line", "leyline"],
        ["tidal|tida\s*su", "tidalsurge"], ["rising|ris\w*\s*tide", "risingtide"], ["salv|saiv|sal\w*age", "salvage"], ["low\s*tide", "lowtide"], ["tsun", "tsunami"],
        ["sand\s*arm", "sandarmor"], ["sandbl|blast", "sandblast"], ["buried|treas", "buriedtreasure"], ["clear|skies", "clearskies"], ["star\s*dust|stardust", "stardust"], ["dust|devil", "dustdevil"], ["haboo|boob", "haboob"],
        ["rain\s*bar|barrel", "rainbarrel"], ["wash", "washout"], ["flash|flood", "flashflood"], ["\bmud\b", "mud"], ["torre", "torrent"],
        ["cyclo", "cyclone"], ["cross\s*w|crossw", "crosswind"],
        ["thunder", "thunderhead"], ["squal", "squall"], ["eye\s*of|of the st", "eyestorm"], ["super\s*c|supercell", "supercell"], ["conduc", "conductor"], ["lightn|rod\b", "lightningrod"],
        ["wish", "wishingstar"], ["forged", "starforged"], ["doom", "doomsday"], ["cosmic|rays", "cosmicrays"],
        ["double|half\s*range", "doubleatk"], ["active", "activecd"], ["curse", "randomcurse"],
        ["gale", "gale"], ["updraft|draft", "updraft"], ["ground", "grounded"], ["boss", "boss"], ["shield", "shield"], ["regen", "regen"], ["health|enemy\s*hea|\bhp\b", "health"], ["speed", "speed"],
        ["\byen\b|¥", "yen"], ["range", "range"], ["cool|c[o0]{1,2}[lt]\s*d[o0]wn|\bcd\b", "cooldown"], ["attack|\batk\b|damage", "attack"],
        ["explo", "explosive"], ["resist", "resistant"], ["spell|proof", "spellproof"], ["plate", "plated"]]
    static votedAt := 0, firstSeen := 0
    if (dy := FoolVoteDy()) = "" {
        firstSeen := 0
        return false
    }
    if voteNew && A_TickCount - votedAt < 25000
        return true
    if voteNew {
        if !firstSeen
            firstSeen := A_TickCount
        if A_TickCount - firstSeen < 1500 {
            Step("Summer Hunt: cards up, waiting a moment")
            return true
        }
    }
    Step("Summer Hunt: picking a card")
    loop 3 {
        if !NewMenu()
            break
        voteClick := true
        try CloseMenuClick()
        voteClick := false
        Wait(400)
        Stale()
    }
    if PlayerCardUp() {
        voteClick := true
        try ClosePlayerCard()
        voteClick := false
    }
    if (dy := FoolVoteDy()) = ""
        return false
    cards := [], shown := ""
    if voteNew && CardUnderMouse() {
        RbxMove(400, 500)
        Wait(250)
        Stale()
    }
    imgHits := (voteNew && cfg.Has("foolImg") && cfg["foolImg"]) ? CardImageMatch() : Map()
    for cx in voteNew ? [223, 401, 578] : [258, 398, 544] {
        if imgHits.Has(cx) {
            ik := imgHits[cx], ci := CardLib().info[ik]
            ilvl := RegExMatch(ik, "(\d)$", &lm0) ? Integer(lm0[1]) : 1
            cards.Push({x: cx, key: ik, txt: ci.name, lvl: ilvl, pearls: ci.pearls, green: ci.pearls = 0})
            shown .= (shown = "" ? "" : " | ") ci.name (ci.pearls > 0 ? " +" ci.pearls "%" : "") " [pic]"
            continue
        }
        txt := "", pearls := -1, pearlGuess := false
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := voteNew ? OCR.FromRect(ox + cx - 80, oy + 212, 160, 26, OcrLang(), {scale: 3, grayscale: true}).Text
                : OCR.FromRect(ox + cx - 68, oy + 225 + dy, 136, 32, OcrLang(), {scale: 3, grayscale: true}).Text
            txt := Trim(RegExReplace(txt, "\s+", " "))
        }
        eff := "", green := false
        if voteNew
            pearls := CardPearls(cx), green := CardGreen(cx)
        key := ""
        for w in words
            if RegExMatch(txt, "i)" w[1]) {
                key := w[2]
                break
            }
        if key = "" && voteNew
            eff := CardEffect(cx)
        if key = "" && eff != ""
            for w in green ? [["\byen\b|¥|\d{3,}\s*[y¥]", "yen"], ["attack|\batk\b|damage", "attack"], ["range", "range"],
                ["cool|c[o0]{1,2}[lt]\s*d[o0]wn|\bcd\b", "cooldown"], ["flying|flyer", "grounded"], ["enemy\s*speed|slow", "slow"]]
                : [["shield", "shield"], ["regen", "regen"], ["health|\bhp\b", "health"], ["speed", "speed"], ["explo", "explosive"],
                ["physical[\s\S]*magic|magic[\s\S]*physical", "resistant"], ["magic", "spellproof"], ["physical", "plated"], ["resist", "resistant"], ["flying|flyer|soar", "gale"], ["boss", "boss"]]
                if RegExMatch(eff, "i)" w[1]) {
                    key := w[2]
                    break
                }
        lvl := RegExMatch(txt, "[Il1|]{1,3}(?=\W*$)", &lm) ? StrLen(lm[0]) : 1
        if key = "health" && pearls = 150
            lvl := 3
        if voteNew && !green && pearls > 0 {
            pl := pearls >= 150 ? 3 : pearls >= 70 && pearls < 100 ? 2 : pearls = 30 ? 1 : 0
            if pl > lvl && InStr("|boss|shield|regen|health|speed|explosive|resistant|spellproof|plated|", "|" key "|")
                lvl := pl
            if pl && lvl < pl && key = ""
                lvl := pl
        }
        if voteNew && pearls = -1 {
            pearls := green ? 0 : [30, 70, 150][Min(3, lvl)]
            pearlGuess := true
        }
        key := FoolKey(key, lvl)
        cards.Push({x: cx, key: key, txt: txt, lvl: lvl, pearls: pearls, green: green})
        shown .= (shown = "" ? "" : " | ") (txt = "" ? "?" : txt) (pearls > 0 ? " +" pearls "%" (pearlGuess ? "?" : "") : "")
    }
    if !cfg.Has("foolCards")
        cfg["foolCards"] := FOOL_CARDS()
    best := 0, bestRank := 1e18, known := 0, mid := cfg["foolCards"].Length / 2 + 0.5
    static enemy := "|boss|shield|regen|health|speed|explosive|resistant|spellproof|plated|gale|updraft|"
    coinsFirst := cfg.Has("foolCoins") && cfg["foolCoins"]
    safe := cfg.Has("foolSafe") && cfg["foolSafe"]
    for c in cards {
        rk := c.key != "" ? IndexOf(cfg["foolCards"], c.key) : 0
        base := RegExReplace(c.key, "\d+$")
        if !rk && c.key != ""
            rk := IndexOf(cfg["foolCards"], base = "firebreak" ? "slow" : base)
        known += rk ? 1 : 0
        coins := c.pearls >= 0 ? c.pearls : c.key != "" && InStr(enemy, "|" base "|") ? [30, 70, 150][Min(3, c.lvl)] : 0
        buff := voteNew ? c.green : (c.key != "" && !InStr(enemy, "|" base "|"))
        lv := c.pearls >= 120 ? 3 : c.pearls >= 60 ? 2 : c.pearls > 0 ? 1 : c.lvl
        score := (safe ? (buff ? -100000 : coins * 100) : coinsFirst ? -coins * 100 : 0) + (rk || mid) + (buff ? -lv : lv) * 0.01
        if score < bestRank
            best := c, bestRank := score
    }
    readCoins := 0
    for c in cards
        readCoins += c.pearls > 0
    if !known && !(coinsFirst && readCoins) {
        best := cards[2]
        static told := false
        if !told {
            told := true
            SaveDebugShot("fool_cards")
        }
    }
    if !IsObject(best)
        best := cards[Min(2, cards.Length)]
    confirmed := FoolVoteAt(best.x, dy)
    votedAt := A_TickCount, firstSeen := 0
    foolVotes++
    AddLog("Card: " (best.txt != "" ? best.txt : "the middle one") "  (cards: " shown ")"
        . (confirmed ? "" : "  [Vote didn't go through, saved a screenshot: Logs\vote_miss_....bmp]"))
    t0 := A_TickCount
    while A_TickCount - t0 < 12000 {
        Wait(400)
        Stale()
        if !FoolVoteUp()
            break
    }
    return true
}

CardLib() {
    static lib := ""
    if IsObject(lib)
        return lib
    lib := {pat: "", info: Map()}
    try {
        for line in StrSplit(FileRead(A_ScriptDir "\Lib\cardlib.txt"), "`n", "`r") {
            c := SubStr(line, 1, 1)
            if c = "@" {
                p := StrSplit(SubStr(line, 2), "|")
                if p.Length >= 3 && IsInteger(p[3])
                    lib.info[p[1]] := {name: p[2], pearls: Integer(p[3])}
            } else if c = "|"
                lib.pat .= line
        }
    }
    return lib
}

CardImageMatch() {
    found := Map()
    lib := CardLib()
    if lib.pat = ""
        return found
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        for cx in [223, 401, 578] {
            keys := Map()
            ok := FindText(&rx, &ry, ox + cx - 76, oy + 198, ox + cx + 76, oy + 342, 0.02, 0.06, lib.pat, 0, 1)
            if ok
                for m in ok
                    if m.id != "" && lib.info.Has(m.id)
                        keys[m.id] := true
            if keys.Count = 1
                for k, v in keys
                    found[cx] := k
        }
    }
    return found
}

FoolKey(base, lvl) {
    if base = ""
        return ""
    if base = "slow"
        return "firebreak"
    list := FOOL_CARDS()
    if IndexOf(list, base)
        return base
    lvl := Min(3, Max(1, lvl))
    for n in [lvl, 2, 1, 3] {
        if IndexOf(list, base n)
            return base n
    }
    return base
}

FoolVoteAt(x, dy) {
    global voteClick := true
    try return FoolVoteClicks(x, dy)
    finally voteClick := false
}
FoolVoteClicks(x, dy) {
    if voteNew && OverviewUp() {
        Keys("f")
        Wait(500)
        Stale()
    }
    if voteNew {
        t0 := A_TickCount, cardClicks := 0, votes := 0, lastCard := 0
        while A_TickCount - t0 < 9000 {
            Stale()
            if FoolVoteDy() = "" {
                Wait(400), Stale()
                if FoolVoteDy() = ""
                    return votes > 0
            }
            vote := VoteButton(&bx, &by)
            other := false
            for ox in [223, 401, 578]
                if ox != x && CardPicked(ox)
                    other := true
            if vote && !other {
                if votes >= 2
                    break
                Clk(bx, by), votes++
                Wait(700)
                Stale()
                if !VoteButton(&bx, &by) || FoolVoteDy() = "" || CardVotes(x) >= 1
                    return true
                continue
            }
            if cardClicks && !vote && A_TickCount - lastCard > 1500
                SaveDebugShot("vote_miss")
            if cardClicks < 3 && A_TickCount - lastCard > 2500 {
                Clk(x, 300), cardClicks++, lastCard := A_TickCount
                RbxMove(785, 330)
                Wait(500)
                continue
            }
            Wait(250)
        }
        SaveDebugShot("vote_miss")
        return votes > 0
    }
    Clk(x, 241 + dy)
    Wait(150)
    Clk(x, 300 + dy)
    t1 := A_TickCount
    while A_TickCount - t1 < 1500 {
        Wait(250)
        if voteNew ? VoteButton(&bx, &by) : FoolConfirm(x, &bx, &by, dy) {
            Clk(bx, by)
            return true
        }
    }
    Clk(voteNew ? 339 : x, (voteNew ? 496 : 364) + dy)
    return false
}

CardPicked(cx) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        x := cx - 82
        while x <= cx - 75 {
            hit := 0, n := 0, y := 220
            while y <= 400 {
                c := scr.GetColor(ox + x, oy + y, 0)
                hit += ((c >> 16) & 0xFF) > 200 && ((c >> 8) & 0xFF) > 200 && (c & 0xFF) > 200, n++, y += 4
            }
            if hit / n >= 0.7
                return true
            x++
        }
    }
    return false
}

CardVotes(cx) {
    t := ""
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + cx - 20, oy + 410, 40, 24, OcrLang(), {scale: 4, grayscale: true}).Text
    }
    t := StrReplace(StrReplace(StrReplace(t, "O", "0"), "o", "0"), "l", "1")
    return RegExMatch(t, "\d+", &m) ? Integer(m[0]) : -1
}

VoteButton(&bx, &by) {
    if ColorShare(285, 486, 392, 506, (r, g, b) => g > 170 && r < 120 && b < 100 && g - r > 70) >= 0.3 {
        bx := 339, by := 496
        return true
    }
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        n := 0, sx := 0, sy := 0, red := 0, y := 430
        while y <= 535 {
            x := 220
            while x <= 600 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if x <= 480 && g > 170 && r < 120 && b < 100 && g - r > 70
                    n++, sx += x, sy += y
                else if r >= 180 && g <= 70 && b <= 70
                    red++
                x += 4
            }
            y += 4
        }
        if n >= 40 && red >= 20 {
            bx := Round(sx / n), by := Round(sy / n)
            return true
        }
    }
    return false
}

FoolConfirm(cx, &bx, &by, dy := 0) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        n := 0, sx := 0, sy := 0
        y := (voteNew ? 330 : 340) + dy
        while y <= (voteNew ? 440 : 392) + dy {
            x := cx - 66
            while x <= cx + 66 {
                col := scr.GetColor(ox + x, oy + y, 0)
                r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                if g > 170 && r < 120 && b < 100 && g - r > 70
                    n++, sx += x, sy += y
                x += 3
            }
            y += 3
        }
        if n >= 40 {
            bx := Round(sx / n), by := Round(sy / n)
            return true
        }
    }
    return false
}

SummerPortalUp() => ColorShare(190, 334, 310, 366, (r, g, b) => g >= 200 && r <= 140 && b <= 120) >= 0.2
    && ColorShare(354, 334, 478, 366, (r, g, b) => r >= 200 && g >= 150 && b <= 90) >= 0.2
    && ColorShare(494, 334, 610, 366, (r, g, b) => r >= 190 && g <= 60 && b <= 60) >= 0.15

SummerStartUp() => ColorShare(320, 436, 482, 488, (r, g, b) => g >= 200 && r <= 140 && b <= 120) >= 0.2
    || ColorShare(320, 420, 482, 515, (r, g, b) => g >= 200 && r <= 140 && b <= 120) >= 0.15

SummerOpenPortal() {
    t0 := A_TickCount
    while A_TickCount - t0 < 2500 {
        Stale()
        if SelectModeUp()
            PlayHere()
        else if SummerPortalUp() {
            Clk(400, 350)
            Wait(1000)
            return true
        }
        Wait(250)
    }
    return false
}

FoolToPad() {
    if !Det("Lobby") && !FoolJoinUp()
        BackToLobby()
    if CaptchaUp() {
        AddLog("A Find Match number window was left open, closing it")
        CaptchaClose()
    }
    Clk(400, 340), Clk(400, 390)
    CloseChat()
    loop 2 {
        if FoolJoinUp()
            break
        moved := false
        loop 3 {
            before := SceneSig()
            PlayTo("summer")
            Step("lobby: waiting for the teleport")
            if WaitAreaTeleport(before, A_Index < 3) || FoolJoinUp() {
                moved := true
                break
            }
        }
        if !moved {
            AddLog("Play didn't teleport (3 tries)")
            break
        }
        FocusRoblox()
        Step("walking to Summer Hunt")
        key := "w"
        SendKeys("{w down}")
        t0 := A_TickCount, sig0 := SceneSig(), checkAt := A_TickCount + 2000, nudged := 0, walkStart := A_TickCount
        while A_TickCount - t0 < 12000 {
            Wait(250)
            Stale()
            if FoolJoinUp() {
                break
            }
            if key = "w" && A_TickCount - walkStart >= 3500 {
                key := "a", SendKeys("{a down}")
                t0 := A_TickCount, sig0 := SceneSig(), checkAt := A_TickCount + 2000
            }
            if checkAt && A_TickCount >= checkAt {
                if SigDiff(SceneSig(), sig0) >= 20 || nudged >= 2
                    checkAt := 0
                else {
                    nudged++
                    SendKeys("{" key " up}")
                    Clk(400, 470)
                    Wait(200)
                    FocusRoblox()
                    SendKeys("{" key " down}")
                    t0 := A_TickCount, sig0 := SceneSig(), checkAt := A_TickCount + 2000
                }
            }
        }
        SendKeys("{w up}"), SendKeys("{a up}")
        Wait(500)
        Stale()
    }
    if FoolJoinUp()
        return true
    SaveDebugShot("fools_entry")
    return false
}

FoolFindMatch(last := true, what := "Summer Hunt") {
    Step(what ": Find Match, waiting for you to type the number")
    Clk(SelectModeUp() ? 400 : 460, 330)
    t0 := A_TickCount
    Wait(1500)
    while !CaptchaUp() && A_TickCount - t0 < 4000
        Wait(250)
    if !CaptchaUp() {
        if !last {
            AddLog("Find Match: no number window came up")
            return "retry"
        }
        AddLog("Find Match: no number window came up, using Play Here")
        return "nowin"
    }
    loop 3 {
        n := CaptchaNumber()
        Wait(300)
        n2 := CaptchaNumber()
        if n != n2 {
            Wait(300)
            n3 := CaptchaNumber()
            n := n3 = n2 ? n2 : n3 = n ? n : (StrLen(n2) > StrLen(n) ? n2 : n)
        }
        if n = ""
            break
        FocusRoblox()
        Clk(401, 335)
        Wait(500)
        Keys("^a{BackSpace}")
        Wait(250)
        loop parse n {
            SendText A_LoopField
            Sleep 150
        }
        Wait(500)
        Clk(305, 384)
        Wait(2000)
        Stale()
        if CaptchaWrong() {
            AddLog("Find Match: the game says the number was wrong (typed " n "), trying again")
            return "retry"
        }
        if !CaptchaUp() {
            AddLog("Find Match: typed the number (" n "), matching")
            return true
        }
    }
    if !last {
        CaptchaClose()
        return "retry"
    }
    AddLog("Find Match: type the number in Roblox yourself and press Submit. The macro waits up to 1 minute, then plays alone")
    Notify("Find Match: type the number in Roblox", "bad")
    SendWebhook("Find Match needs you", "Type the matchmaking number in Roblox, the macro is waiting (1 minute).", 0xF59E0B, "", "", false)
    t0 := A_TickCount, gone := 0, lastBeep := 0
    while A_TickCount - t0 < 60000 {
        if A_TickCount - lastBeep > 20000 {
            lastBeep := A_TickCount
            try SoundPlay "*48"
        }
        Wait(1000)
        gone := CaptchaUp() ? 0 : gone + 1
        if gone >= 3 {
            AddLog("Find Match: number entered, matching")
            return true
        }
    }
    AddLog("Find Match: nobody typed the number in a minute, using Play Here instead")
    CaptchaClose()
    return false
}

FoolMatchTries(toPad, what) {
    loop 3 {
        r := FoolFindMatch(A_Index = 3, what)
        if r == "nowin"
            return false
        if r == "retry" {
            if A_Index = 3
                break
            AddLog("Find Match didn't go through: Play, walking back and trying again (" A_Index + 1 " of 3)")
            if CaptchaUp()
                CaptchaClose()
            if !toPad()
                return false
            continue
        }
        return !!r
    }
    if !FoolJoinUp()
        toPad()
    return false
}

CaptchaNumber() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := StrSplit(OCR.FromRect(ox + 244, oy + 260, 300, 50, OcrLang(), {grayscale: true, scale: 2}).Text, "`n")[1]
        for pair in [["O", "0"], ["o", "0"], ["D", "0"], ["Ø", "0"], ["ø", "0"], ["θ", "0"], ["l", "1"], ["I", "1"], ["|", "1"], ["S", "5"], ["B", "8"], ["Z", "2"]]
            txt := StrReplace(txt, pair[1], pair[2])
        n := RegExReplace(txt, "[^\d]")
        if StrLen(n) >= 5 && StrLen(n) <= 7
            return RegExMatch(n, "[08]") ? CaptchaZeros(n) : n
    }
    return ""
}
CaptchaUp() => CaptchaNumberUp() || CaptchaWindowUp()
CaptchaWindowUp() => ColorShare(262, 370, 350, 404, (r, g, b) => g >= 120 && g - r >= 60 && g - b >= 60) >= 0.25
    && ColorShare(452, 370, 540, 404, (r, g, b) => r >= 120 && r - g >= 70 && r - b >= 70) >= 0.25
    && ColorShare(340, 200, 470, 226, (r, g, b) => r >= 200 && g >= 130 && b <= 90) >= 0.1
CaptchaClose() {
    for pt in [[496, 387], [586, 192], [572, 190], [496, 387]] {
        Clk(pt[1], pt[2])
        Wait(800)
        Stale()
        if !CaptchaUp()
            return true
    }
    AddLog("Couldn't close the Find Match number window (Cancel and its X did nothing)")
    SaveDebugShot("captcha")
    return false
}
CaptchaWrong() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        t := OCR.FromRect(ox + 150, oy + 425, 500, 60, OcrLang(), {scale: 2, grayscale: true}).Text
        return RegExMatch(t, "i)inc[o0]rr\w*\s*capt|try\s*aga[il1]n|[il1]ncorrect")
    }
    return false
}

CaptchaZeros(n) {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        G(x, y) {
            col := scr.GetColor(ox + x, oy + y, 0)
            cr := (col >> 16) & 0xFF, cg := (col >> 8) & 0xFF, cb := col & 0xFF
            return cg >= 140 && cg - cr >= 70 && cg - cb >= 40
        }
        segs := [], start := 0
        x := 244
        while x <= 545 {
            on := false
            y := 262
            while y <= 310 && !on
                on := G(x, y), y += 1
            if on && !start
                start := x
            else if !on && start
                segs.Push([start, x - 1]), start := 0
            x += 1
        }
        if segs.Length != StrLen(n)
            return n
        out := ""
        for i, sg in segs {
            d := SubStr(n, i, 1)
            if (d = "8" || d = "0") && sg[2] - sg[1] >= 8 {
                top := 0, bot := 0
                y := 262
                while y <= 310 {
                    xx := sg[1], row := false
                    while xx <= sg[2] && !row
                        row := G(xx, y), xx += 1
                    if row
                        top := top ? top : y, bot := y
                    y += 1
                }
                mid := (top + bot) // 2, l := 0, r := 0
                loop 3 {
                    yy := mid - 2 + A_Index
                    l += G(sg[1], yy) || G(sg[1] + 1, yy)
                    r += G(sg[2], yy) || G(sg[2] - 1, yy)
                }
                d := (l >= 2 && r >= 2) ? "0" : "8"
            }
            out .= d
        }
        return out
    }
    return n
}

CaptchaNumberUp() {
    try {
        WinGetClientPos &ox, &oy, , , RBX
        txt := OCR.FromRect(ox + 244, oy + 260, 300, 50, OcrLang(), {grayscale: true, scale: 2}).Text
        n := StrLen(RegExReplace(StrSplit(txt, "`n")[1], "[^\d]"))
        return n >= 5 && n <= 7
    }
    return false
}


Join(arr, sep := ", ") {
    s := ""
    for i, v in arr
        s .= (i > 1 ? sep : "") v
    return s
}
