global SPOT_SHOTS := A_ScriptDir "\Settings\Maps"
global spotView := false, spotHole := -1
global spotRec := []

SpotMapName(name) {
    names := MapNames()
    if name = "" || name = "Unknown"
        return ""
    if IndexOf(names, name)
        return name
    base := VariantBase(name)
    return base != "" && IndexOf(names, base) ? base : ""
}

SpotMapSeen(name) {
    static last := ""
    n := SpotMapName(name)
    if n = last
        return
    last := n
    SpotMapShow(n)
}

SpotMapShow(name) {
    if (n := SpotMapName(name)) = ""
        return
    cfg["lastSpotMap"] := n
    UI("spotMap", n)
}

SpotMapRead(&inStage := false) {
    inStage := false
    if !WindowOk()
        return ""
    Stale()
    if !IsLoaded() || Det("Lobby")
        return ""
    inStage := true
    name := MinimapMap()
    if name = "" {
        for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
            raw := ""
            try {
                WinGetClientPos &ox, &oy, , , RBX
                raw := OCR.FromRect(ox + 150, oy + 30, 500, 24, OcrLang(), tf).Text
            }
            if raw != "" && (name := MatchMapStrict(RegExReplace(raw, "i)dungeon.*$", ""))) != ""
                break
        }
    }
    return SpotMapName(name)
}

SpotDetect(fresh) {
    static last := "", busy := false
    if busy || running || manualRun || spotView
        return
    busy := true
    try {
        name := SpotMapRead(&inStage)
        if !inStage
            last := ""
        else if name != "" && (fresh || name != last)
            last := name, SpotMapShow(name)
    } finally busy := false
}

SpotShotFile(name) => SPOT_SHOTS "\" RegExReplace(PlaceKey(name), "[^A-Za-z0-9]+", "_") ".png"

SpotShotUrl(name) {
    if !FileExist(file := SpotShotFile(name))
        return ""
    SplitPath file, &fname
    return "https://" WV_HOST "/Settings/Maps/" fname "?t=" FileGetTime(file)
}

SpotShotAuto(name, manual := false) {
    n := SpotMapName(name)
    if n = "" || (n = "Infinity Castle" && !manual) || !cfg["zoom"] || !(manual || cfg["tpSpawn"])
        return
    file := SpotShotFile(n)
    if FileExist(file) || !WindowOk()
        return
    if manual && (seen := SpotMapRead()) != "" && !SameMap(seen, n) {
        AddLog("No map picture saved: you picked " n ", but the game is on " seen)
        return
    }
    Wait(500)
    if VoteOnScreen() || LoadingScreenUp()
        return
    try DirCreate SPOT_SHOTS
    if CaptureGamePng(file) {
        AddLog("Saved a map picture of " n " for the Spots page")
        UI("spotShot", n, SpotShotUrl(n))
    }
}

SpotShotDrop(name) {
    if name = "" || !FileExist(file := SpotShotFile(name))
        return false
    try FileDelete file
    catch
        return false
    UI("spotShot", name, "")
    return true
}

SpotShotClear(name) {
    SpotViewSet(false)
    if name != "" && !FileExist(SpotShotFile(name))
        return Notify("No picture of " name " yet")
    if SpotShotDrop(name)
        Notify("Picture of " name " cleared. A new one is taken the next time the macro walks there", "good")
    else
        Notify("Couldn't clear the picture", "bad")
}

SpotViewSet(on) {
    global spotView
    on := on ? true : false
    if on && (running || manualRun) {
        UI("spotViewOff")
        return Notify("Stop the macro first")
    }
    if on = spotView
        return
    spotView := on
    CheckRoblox()
    if !on {
        UI("spotViewOff")
        Sleep 120
        Stale()
    }
}

SpotAdd(name, x, y) {
    if name = "" || name = "Unknown" || !IsInteger(x) || !IsInteger(y)
        return
    x := ClampInt(x, 0, 799, 400), y := ClampInt(y, 0, 598, 300)
    if NoPlace(x, y)
        return Notify("That's on a button or the unit bar, pick another place", "bad")
    SpotsOf(name).Push({x: x, y: y})
    SaveSoon()
    SendSpots(name)
}

SpotSet(name, i, x, y) {
    if name = "" || name = "Unknown" || !IsInteger(i) || !IsInteger(x) || !IsInteger(y)
        return
    list := SpotsOf(name)
    if i < 1 || i > list.Length
        return
    x := ClampInt(x, 0, 799, 400), y := ClampInt(y, 0, 598, 300)
    if NoPlace(x, y)
        Notify("That's on a button or the unit bar, pick another place", "bad")
    else {
        list[i] := {x: x, y: y}
        SaveSoon()
    }
    SendSpots(name)
}

SpotIsBox(p) => p.HasOwnProp("x2")

SpotsText(list) {
    out := ""
    for p in list
        out .= (A_Index > 1 ? "|" : "") p.x "," p.y (SpotIsBox(p) ? "," p.x2 "," p.y2 : "")
    return out
}

SpotsParse(text) {
    list := []
    for part in StrSplit(text, "|") {
        f := StrSplit(part, ","), ok := f.Length = 2 || f.Length = 4
        for v in f
            ok := ok && IsInteger(v)
        if !ok
            continue
        p := {x: Integer(f[1]), y: Integer(f[2])}
        if f.Length = 4
            p.x2 := Integer(f[3]), p.y2 := Integer(f[4])
        list.Push(p)
    }
    return list
}

SpotBoxLine(from, to) {
    out := [], n := Max(1, (to - from - 10) // 30 + 1), at := (from + to - (n - 1) * 30) / 2
    loop n
        out.Push(Round(at + (A_Index - 1) * 30))
    return out
}

SpotBoxPoints(b) {
    pts := []
    for y in SpotBoxLine(b.y, b.y2)
        for x in SpotBoxLine(b.x, b.x2)
            if !NoPlace(x, y)
                pts.Push({x: x, y: y})
    SortByDistance(pts, (b.x + b.x2) / 2, (b.y + b.y2) / 2)
    return pts
}

SpotBox(name, i, x, y, x2, y2) {
    if name = "" || name = "Unknown"
        return
    for v in [i, x, y, x2, y2]
        if !IsInteger(v)
            return
    list := SpotsOf(name)
    if i < 0 || i > list.Length
        return
    b := {x: ClampInt(Min(x, x2), 0, 779, 0), y: ClampInt(Min(y, y2), 0, 578, 0)}
    b.x2 := ClampInt(Max(x, x2), b.x + 20, 799, 799), b.y2 := ClampInt(Max(y, y2), b.y + 20, 598, 598)
    if !SpotBoxPoints(b).Length
        Notify("That box is on a button or the unit bar, pick another place", "bad")
    else {
        if i
            list[i] := b
        else
            list.Push(b)
        SaveSoon()
    }
    SendSpots(name)
}

RecordPlacement(name) {
    global manualRun, cancelManual
    if running || manualRun
        return WalkBusy()
    if !WinExist(RBX)
        return Notify("Open Roblox and load into a map first")
    SpotViewSet(false)
    if (seen := SpotMapRead()) != "" && !SameMap(seen, name)
        name := seen, SpotMapShow(name)
    if name = "" || name = "Unknown"
        return Notify("Pick the map first")
    manualRun := true, cancelManual := false
    try {
        AddLog("Recording placement on " name ": camera and walk first")
        FocusRoblox()
        GoToSpot(name, true, true)
        SpotShotAuto(name, true)
        got := SpotRecord(name)
        if !IsObject(got)
            AddLog("Placement recording cancelled, nothing saved")
        else if !got.Length
            Notify("No units were placed, nothing saved")
        else {
            for p in got
                SpotsOf(name).Push(p)
            SaveConfig()
            AddLog("Saved " got.Length " placement spot" (got.Length = 1 ? "" : "s") " for " name)
            Notify(got.Length " spot" (got.Length = 1 ? "" : "s") " saved for " name (cfg["useSpots"] ? "" : ". Turn on Use my spots to use them"), "good")
        }
    } catch MacroStop {
        AddLog("Placement recording cancelled, nothing saved")
    } catch as err {
        AddLog("Placement recording stopped: " err.Message)
    }
    ToolTip()
    ReleaseKeys()
    manualRun := false
    SendSpots(name)
}

SpotRecKeys(on) {
    state := on ? "On" : "Off"
    HotIfWinActive RBX
    try {
        loop 6
            Hotkey "~*vk" Format("{:02X}", 0x30 + A_Index), SpotRecSlot, state
        Hotkey "~*vk51", SpotRecDrop, state
        Hotkey "~*Backspace", SpotRecUndo, state
        Hotkey "~*F6", SpotRecDone, state
        Hotkey "~*LButton", SpotRecClick, state
    } finally HotIfWinActive()
}
SpotRecSlot(*) => spotRec.Push({k: "slot"})
SpotRecDrop(*) => spotRec.Push({k: "drop"})
SpotRecUndo(*) => spotRec.Push({k: "undo"})
SpotRecDone(*) => spotRec.Push({k: "done"})
SpotRecClick(*) {
    MouseGetPos &x, &y
    if x >= 0 && y >= 0 && x < 800 && y < 600
        spotRec.Push({k: "click", x: x, y: y, t: A_TickCount})
}

SpotRecTip(name, n, note := "") {
    ToolTip("RECORDING PLACEMENT  -  " name ", " n " saved" (note = "" ? "" : "  -  " note)
        . "`nPress a unit's key (1-6), then click where it goes"
        . "`nF6: done    Backspace: remove the last one    F3: cancel", 10, 10)
}

SpotRecord(name) {
    global spotRec
    got := [], pend := 0, hold := false, redAt := -9999, t0 := A_TickCount
    spotRec := []
    SpotRecKeys(true)
    SpotRecTip(name, 0)
    try {
        loop {
            if cancelManual
                return 0
            if !WinExist(RBX) || A_TickCount - t0 > 900000
                break
            while spotRec.Length {
                ev := spotRec.RemoveAt(1)
                switch ev.k {
                    case "slot":
                        if pend
                            got.Push(pend.p), pend := 0
                        hold := true
                        SpotRecTip(name, got.Length)
                    case "drop":
                        if !pend
                            hold := false
                    case "undo":
                        if pend
                            pend := 0
                        else if got.Length
                            got.Pop()
                        SpotRecTip(name, got.Length)
                    case "done":
                        if pend
                            got.Push(pend.p)
                        return got
                    case "click":
                        if NoPlace(ev.x, ev.y)
                            hold := hold || ev.y > 500
                        else if hold {
                            Stale()
                            pend := {p: {x: ev.x, y: ev.y}, t: ev.t, menu: !pend && A_TickCount - ev.t < 150 && NewMenu()}
                        }
                }
            }
            if pend {
                age := A_TickCount - pend.t, ok := false
                Stale()
                if !pend.menu && NewMenu()
                    ok := true
                else if age > (pend.t - redAt < 4000 ? 1500 : 500) && LimitMessage() != "" {
                    redAt := A_TickCount, pend := 0
                    SpotRecTip(name, got.Length, "can't go there, click another place")
                } else if age > 2500 || (pend.menu && age > 900 && NewMenu())
                    ok := true
                if ok {
                    got.Push(pend.p), pend := 0, hold := false
                    SpotRecTip(name, got.Length)
                }
            }
            Sleep 20
        }
        if pend
            got.Push(pend.p)
        return got
    } finally {
        SpotRecKeys(false)
        ToolTip()
    }
}
