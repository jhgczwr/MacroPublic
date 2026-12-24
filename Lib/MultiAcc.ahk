global MULTI_EXE := "ahk_exe RobloxPlayerBeta.exe", MULTI_W := 400, MULTI_H := 300, MULTI_TOP := 33, MULTI_SIDE := 3
global multiMain := 0, multiAlts := Map(), multiNoRoom := false

MultiTick() {
    static busy := false
    if busy || multiSwapping
        return
    busy := true
    try MultiUpdate()
    finally
        busy := false
}

MultiUpdate() {
    global multiMain, multiNoRoom
    if !cfg["multiFrames"]
        return MultiOff()
    wins := MultiWins()
    MultiLabelsCheck(wins)
    for h in MultiKeys()
        if !IndexOf(wins, h)
            MultiDrop(h)
    if multiMain && !IndexOf(wins, multiMain)
        multiMain := 0
    if !multiMain
        multiMain := MultiPick(wins)
    if !multiMain && wins.Length = 1 && !running && !manualRun
        MultiPromote(wins[1])
    MultiPin(multiMain ? wins.Length > 1 : multiAlts.Count > 0)
    if splashUp
        return
    while h := MultiNew(wins)
        multiAlts[h] := MultiEntry(h, MultiNumber(h))
    if !multiAlts.Count
        multiNoRoom := false
    MultiMode()
    if MultiAway()
        return
    for h in MultiKeys()
        try MultiDock(h, multiAlts[h])
}

MultiEntry(h, n) => {hwnd: h, gui: 0, title: 0, close: 0, min: 0, n: n, x: 0, y: 0, w: 0, h: 0, dx: 0, dy: 0, tries: 0, placed: false, shown: false, told: false, away: false}

MultiAway() {
    if WinGetMinMax(MG) = -1 {
        for h, a in multiAlts {
            MultiHide(a)
            if !a.away && WinGetMinMax(h) != -1
                a.away := true, DllCall("ShowWindowAsync", "Ptr", h, "Int", 7)
        }
        return true
    }
    for h, a in multiAlts
        if a.away
            a.away := false, DllCall("ShowWindowAsync", "Ptr", h, "Int", 4)
    return false
}

MultiMinimize() {
    if multiRunning && multiAlts.Count && !paused
        return Notify("Pause the macro first (F4): it needs its windows to switch accounts", "bad")
    MG.Minimize()
    MultiTick()
}

MultiPin(several) {
    global RBX
    want := several ? "ahk_id " (multiMain ? multiMain : 1) : MULTI_EXE
    if RBX != want {
        RBX := want
        Stale()
    }
}

MultiKeys() {
    keys := []
    for h, a in multiAlts {
        at := 1
        while at <= keys.Length && multiAlts[keys[at]].n < a.n
            at++
        keys.InsertAt(at, h)
    }
    return keys
}

MultiWins() {
    list := []
    for h in WinGetList(MULTI_EXE)
        try {
            if WinGetTitle(h) = "Roblox"
                list.Push(h)
        }
    return list
}

MultiPick(wins) {
    best := 0, bestAt := 0, bestSmall := 0
    for h in wins
        if !multiAlts.Has(h) && MultiSavedNo(h) = 1
            return h
    for h in wins {
        if multiAlts.Has(h)
            continue
        cw := 0
        try WinGetClientPos , , &cw, , h
        small := cw && cw < 700 ? 1 : 0, at := MultiStarted(h)
        if !best || small < bestSmall || (small = bestSmall && at < bestAt)
            best := h, bestAt := at, bestSmall := small
    }
    return best
}

MultiNew(wins) {
    best := 0, bestAt := 0
    for h in wins
        if h != multiMain && !multiAlts.Has(h) {
            at := MultiStarted(h)
            if !best || at < bestAt
                best := h, bestAt := at
        }
    return best
}

MultiStarted(hwnd) {
    at := 0
    try {
        p := DllCall("OpenProcess", "UInt", 0x1000, "Int", 0, "UInt", WinGetPID(hwnd), "Ptr")
        if p {
            DllCall("GetProcessTimes", "Ptr", p, "Int64*", &at, "Int64*", 0, "Int64*", 0, "Int64*", 0)
            DllCall("CloseHandle", "Ptr", p)
        }
    }
    return at
}

MultiNumber(hwnd) {
    n := 2, saved := MultiSavedNo(hwnd)
    if saved > 1 && saved != multiBig {
        taken := false
        for h, a in multiAlts
            taken := taken || a.n = saved
        if !taken
            return saved
    }
    loop {
        used := multiBig = n
        for h, a in multiAlts
            used := used || a.n = n
        if !used
            return n
        n++
    }
}

MultiTakeMain() {
    if multiMain || !cfg["multiFrames"]
        return
    keys := MultiKeys()
    if !keys.Length
        return
    MultiPromote(keys[1])
    MultiPin(multiAlts.Count > 0)
}

MultiPromote(hwnd) {
    global multiMain, multiBig
    pick := multiAlts.Has(hwnd) ? MultiPicks().Get(multiAlts[hwnd].n, 0) : 0
    if multiAlts.Has(hwnd)
        MultiLabelFlip(1, multiAlts[hwnd].n)
    MultiDrop(hwnd)
    multiMain := hwnd, multiBig := 1
    if !running && !manualRun
        MultiRemember(), MultiRetitle()
    if pick && !running && !manualRun
        UseTeam(pick)
    MultiPut(hwnd, 0, 0, WIN_W, WIN_H, 0x4016)
}

MultiDrop(hwnd) {
    if !multiAlts.Has(hwnd)
        return
    a := multiAlts.Delete(hwnd)
    if a.gui
        try a.gui.Destroy()
}

MultiOff() {
    global multiMain, multiBig
    for h in MultiKeys() {
        MultiDrop(h)
        MultiPut(h, 0, 0, WIN_W, WIN_H, 0x4016)
    }
    multiMain := 0, multiBig := 1
    if cfg.Get("multiOrder", "") != ""
        for h in MultiWins()
            if MultiSavedNo(h) = 1
                multiMain := h
    MultiPin(multiMain != 0)
}

MultiPut(hwnd, x, y, w, h, flags) => DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", x, "Int", y, "Int", w, "Int", h, "UInt", flags)

MultiHide(a) {
    if a.shown
        a.gui.Hide(), a.shown := false
}

MultiDock(hwnd, a) {
    global multiNoRoom
    state := WinGetMinMax(hwnd)
    if state = -1
        return MultiHide(a)
    WinGetPos &ox, &oy, &ow, &oh, hwnd
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    if ow - cw < 4 || oh - ch < 20 {
        MultiHide(a)
        if !a.told {
            a.told := true
            Notify(MultiName(a.n) " is fullscreen. Press F11 in it to snap it into its small window")
        }
        return
    }
    if state = 1 {
        DllCall("ShowWindowAsync", "Ptr", hwnd, "Int", 4)
        return
    }
    if a.tries < 6 && (cw != MULTI_W || ch != MULTI_H) {
        a.tries++
        MultiPut(hwnd, 0, 0, MULTI_W + ow - cw, MULTI_H + oh - ch, 0x4416)
        if a.tries < 6
            return
    }
    w := cw + 2 * MULTI_SIDE, h := ch + MULTI_TOP + MULTI_SIDE
    if !a.placed || w != a.w || h != a.h {
        if !MultiSlot(hwnd, w, h, a.placed ? a : 0, &x, &y) {
            MultiHide(a)
            a.placed := false
            if !multiNoRoom {
                multiNoRoom := true
                Notify("No free room on the screen for " MultiName(a.n) "'s small window", "bad")
            }
            return
        }
        MG.GetPos(&gx, &gy)
        a.x := x, a.y := y, a.w := w, a.h := h, a.dx := x - gx, a.dy := y - gy, a.placed := true
        MultiFrame(hwnd, a)
    }
    if !a.shown
        a.gui.Show("NA x" a.x " y" a.y " w" a.w " h" a.h), a.shown := true
    MultiFollow(hwnd, a)
}

MultiFollow(hwnd, a) {
    WinGetPos &ox, &oy, , , hwnd
    WinGetClientPos &cx, &cy, , , hwnd
    dx := a.x + MULTI_SIDE - cx, dy := a.y + MULTI_TOP - cy
    if dx || dy
        MultiPut(hwnd, ox + dx, oy + dy, 0, 0, 0x4015)
}

MultiFrame(hwnd, a) {
    if !a.gui {
        a.gui := Gui("+AlwaysOnTop -Caption -DPIScale +ToolWindow +E0x08000000", "Fatcobo account " a.n)
        a.gui.BackColor := SPLASH_LOOK.bg
        a.gui.SetFont("s10 w600 c" SPLASH_LOOK.ink, "Segoe UI")
        a.title := a.gui.AddText("x0 y0 w100 h" MULTI_TOP " +0x200", "   " MultiName(a.n))
        a.min := a.gui.AddText("x100 y0 w32 h" MULTI_TOP " +0x200 Center", "–")
        a.close := a.gui.AddText("x132 y0 w32 h" MULTI_TOP " +0x200 Center", "×")
        a.title.OnEvent("Click", (*) => MultiAttached() ? DragWindow() : PostMessage(0xA1, 2, 0, , a.gui.Hwnd))
        a.min.OnEvent("Click", (*) => DllCall("ShowWindowAsync", "Ptr", a.hwnd, "Int", 7))
        a.close.OnEvent("Click", (*) => PostMessage(0x10, 0, 0, , a.hwnd))
    }
    a.title.Move(0, 0, a.w - 64)
    a.min.Move(a.w - 64), a.close.Move(a.w - 32)
    a.gui.Move(a.x, a.y, a.w, a.h)
    rgn := DllCall("CreateRectRgn", "Int", 0, "Int", 0, "Int", a.w, "Int", a.h, "Ptr")
    cut := DllCall("CreateRectRgn", "Int", MULTI_SIDE, "Int", MULTI_TOP, "Int", a.w - MULTI_SIDE, "Int", a.h - MULTI_SIDE, "Ptr")
    DllCall("CombineRgn", "Ptr", rgn, "Ptr", rgn, "Ptr", cut, "Int", 4)
    DllCall("DeleteObject", "Ptr", cut)
    DllCall("SetWindowRgn", "Ptr", a.gui.Hwnd, "Ptr", rgn, "Int", 1)
}

MultiMoved(wParam, lParam, msg, hwnd) {
    for h, a in multiAlts {
        if !a.gui || a.gui.Hwnd != hwnd
            continue
        if msg = 0x0216
            a.x := NumGet(lParam, 0, "Int"), a.y := NumGet(lParam, 4, "Int")
        else
            a.gui.GetPos(&x, &y), a.x := x, a.y := y
        try MultiFollow(h, a)
        return
    }
}

MultiSlot(hwnd, w, h, keep, &x, &y) {
    if MultiAttached()
        return MultiAttach(hwnd, w, h, &x, &y)
    MG.GetPos(&gx, &gy)
    others := []
    for k, a in multiAlts
        if k != hwnd && a.placed
            others.Push(MultiRect(a))
    game := [gx + STRIP, gy, gx + STRIP + 803, gy + GUI_H]
    areas := MultiAreas(gx + GUI_W // 2, gy + 15)
    if keep && MultiFits(keep.x, keep.y, w, h, MultiPlus(others, game), areas) {
        x := keep.x, y := keep.y
        return true
    }
    if MultiFind(w, h, MultiPlus(others, [gx, gy, gx + GUI_W, gy + GUI_H]), areas, &x, &y)
        return true
    if !running && !manualRun && WinGetMinMax(MG) != -1 {
        nx := areas[1][1], ny := areas[1][2]
        if MultiFind(w, h, MultiPlus(others, [nx, ny, nx + GUI_W, ny + GUI_H]), areas, &x, &y) {
            MG.Move(nx, ny)
            DockGui()
            return true
        }
    }
    return MultiFind(w, h, MultiPlus(others, game), areas, &x, &y)
}

MultiPlus(list, one) {
    out := list.Clone()
    out.Push(one)
    return out
}

MultiAreas(px, py) {
    out := []
    loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
        if px >= ml && px < mr && py >= mt && py < mb
            out.InsertAt(1, [l, t, r, b])
        else
            out.Push([l, t, r, b])
    }
    return out
}

MultiFits(x, y, w, h, avoid, areas) {
    inside := false
    for m in areas
        inside := inside || (x >= m[1] && y >= m[2] && x + w <= m[3] && y + h <= m[4])
    if !inside
        return false
    for r in avoid
        if x < r[3] && x + w > r[1] && y < r[4] && y + h > r[2]
            return false
    return true
}

MultiFind(w, h, avoid, areas, &x, &y) {
    gap := 4
    for m in areas {
        xs := [m[1], m[3] - w], ys := [m[4] - h, m[2]]
        for r in avoid
            xs.Push(r[3] + gap, r[1] - w - gap), ys.Push(r[2] - h - gap, r[4] + gap, r[2])
        for cy in ys {
            bestX := ""
            for cx in xs
                if (bestX = "" || cx < bestX) && MultiFits(cx, cy, w, h, avoid, [m])
                    bestX := cx
            if bestX != "" {
                x := bestX, y := cy
                return true
            }
        }
    }
    return false
}

MultiRam(force := false) {
    static last := ""
    if !uiReady
        return
    info := MultiRamInfo()
    now := ToJson(info)
    if now = last && !force
        return
    last := now
    UI("ram", info)
}

MultiRamInfo() {
    left := MultiWins(), rows := [], sum := 0, i := 0, picks := MultiPicks()
    while left.Length {
        best := 1
        for k, h in left
            if MultiRank(h) < MultiRank(left[best])
                best := k
        h := left.RemoveAt(best), i++
        mb := 0
        try mb := MultiProcMb(WinGetPID(h))
        n := !cfg["multiFrames"] ? 0 : h = multiMain ? multiBig : multiAlts.Has(h) ? multiAlts[h].n : 0
        name := n ? "Account " MultiLabel(n) : "Roblox " i
        rows.Push(Map("id", h, "main", h = multiMain ? 1 : 0, "name", name, "mb", mb, "n", n, "team", n = 1 ? (multiRunning ? multiHomeTeam : cfg["team"]) : picks.Get(n, 0), "leech", n && MultiLeech(n) ? 1 : 0, "tally", n && multiTally.Has(n) ? multiTally[n].won " won, " multiTally[n].lost " lost" (multiRunning && multiOut.Has(n) ? " (stopped)" : "") : "")), sum += mb
    }
    MultiPcMb(&total, &free)
    return Map("rows", rows, "sum", sum, "total", total, "free", free)
}

MultiRank(h) {
    n := !cfg["multiFrames"] ? 0 : h = multiMain ? multiBig : multiAlts.Has(h) ? multiAlts[h].n : 0
    return n ? MultiLabel(n) : 1000 + MultiStarted(h)
}

MultiProcMb(pid) {
    p := DllCall("OpenProcess", "UInt", 0x1000, "Int", 0, "UInt", pid, "Ptr")
    if !p
        return 0
    bytes := 0
    full := A_PtrSize = 8 ? 96 : 56, basic := 8 + 8 * A_PtrSize
    buf := Buffer(full, 0)
    NumPut("UInt", full, buf)
    if DllCall("psapi\GetProcessMemoryInfo", "Ptr", p, "Ptr", buf, "UInt", full)
        bytes := NumGet(buf, 8 + 9 * A_PtrSize, "UPtr")
    if !bytes {
        NumPut("UInt", basic, buf)
        if DllCall("psapi\GetProcessMemoryInfo", "Ptr", p, "Ptr", buf, "UInt", basic)
            bytes := NumGet(buf, 8 + A_PtrSize, "UPtr")
    }
    DllCall("CloseHandle", "Ptr", p)
    return Round(bytes / 1048576)
}

MultiPcMb(&total, &free) {
    buf := Buffer(64, 0)
    NumPut("UInt", 64, buf)
    ok := DllCall("GlobalMemoryStatusEx", "Ptr", buf)
    total := ok ? Round(NumGet(buf, 8, "Int64") / 1048576) : 0
    free := ok ? Round(NumGet(buf, 16, "Int64") / 1048576) : 0
}

MultiAttached() => !cfg["multiApart"]

MultiRect(a) => [a.x, a.y, a.x + a.w, a.y + a.h]

MultiMode() {
    static was := "", wide := 0
    now := MultiAttached()
    if was != "" && was != now
        for h, a in multiAlts
            a.placed := false
    was := now
    if !now || WinGetMinMax(MG) = -1
        return
    MultiCarry()
    if wide && wide != GUI_W
        MultiReattach()
    wide := GUI_W
}

MultiCarry() {
    if !MultiAttached()
        return
    MG.GetPos(&gx, &gy)
    for h, a in multiAlts {
        if !a.placed || (a.x = gx + a.dx && a.y = gy + a.dy)
            continue
        a.x := gx + a.dx, a.y := gy + a.dy
        MultiPut(a.gui.Hwnd, a.x, a.y, 0, 0, 0x0015)
        if a.shown
            try MultiFollow(h, a)
    }
}

MultiReattach() {
    if !MultiAttached() || WinGetMinMax(MG) = -1
        return
    MG.GetPos(&gx, &gy)
    areas := MultiAreas(gx + GUI_W // 2, gy + 15)
    for h in MultiKeys() {
        a := multiAlts[h]
        if !a.placed || MultiFits(a.x, a.y, a.w, a.h, [[gx, gy, gx + GUI_W, gy + GUI_H]], areas)
            continue
        if !MultiBeside(h, a.w, a.h, &x, &y)
            continue
        a.dx := x - gx, a.dy := y - gy
        MultiCarry()
    }
}

MultiAttach(hwnd, w, h, &x, &y) {
    if MultiBeside(hwnd, w, h, &x, &y)
        return true
    if running || manualRun
        return false
    MG.GetPos(&gx, &gy)
    area := MultiAreas(gx + GUI_W // 2, gy + 15)[1]
    if gx = area[1] && gy = area[2]
        return false
    MG.Move(area[1], area[2])
    DockGui()
    MultiCarry()
    MultiReattach()
    if MultiBeside(hwnd, w, h, &x, &y)
        return true
    MG.Move(gx, gy)
    DockGui()
    MultiCarry()
    MultiReattach()
    return false
}

MultiBeside(hwnd, w, h, &x, &y) {
    MG.GetPos(&gx, &gy)
    right := gx + GUI_W, bottom := gy + GUI_H
    avoid := [[gx, gy, right, bottom]], xs := [gx], ys := [gy]
    for k in MultiKeys() {
        a := multiAlts[k]
        if k = hwnd || !a.placed
            continue
        avoid.Push(MultiRect(a)), xs.Push(a.x + a.w), ys.Push(a.y + a.h)
    }
    areas := MultiAreas(gx + GUI_W // 2, gy + 15)
    for side in ["below", "right", "above", "left"] {
        flat := side = "below" || side = "above", best := ""
        for v in flat ? xs : ys {
            if v < (flat ? gx : gy) || v >= (flat ? right : bottom)
                continue
            px := flat ? v : side = "right" ? right : gx - w
            py := !flat ? v : side = "below" ? bottom : gy - h
            if (best = "" || v < best) && MultiFits(px, py, w, h, avoid, areas)
                best := v, x := px, y := py
        }
        if best != ""
            return true
    }
    return false
}

MultiPicks() {
    m := Map()
    for part in StrSplit(cfg["multiTeams"], ",")
        if RegExMatch(part, "^(\d{1,2}):(\d{1,2})$", &p) && p[1] >= 2 && p[2] >= 1 && p[2] <= cfg["teams"].Length
            m[Integer(p[1])] := Integer(p[2])
    return m
}

MultiPicksSave(m) {
    out := ""
    for n, i in m
        out .= (out = "" ? "" : ",") n ":" i
    cfg["multiTeams"] := out
    SaveConfig()
}

MultiPickSet(n, i) {
    if !IsInteger(n) || !IsInteger(i) || n < 1 || n > 99 || i < 0 || i > cfg["teams"].Length
        return
    n := Integer(n), i := Integer(i)
    if n = 1 {
        if i
            UseTeam(i)
    } else {
        m := MultiPicks()
        if i
            m[n] := i
        else if m.Has(n)
            m.Delete(n)
        MultiPicksSave(m)
    }
    MultiRam()
}

MultiPicksGone(i) {
    m := MultiPicks(), out := Map()
    for n, k in m
        if k != i
            out[n] := k > i ? k - 1 : k
    MultiPicksSave(out)
}

MultiSnapped(h, a) {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, h
        return a.shown && WinGetMinMax(h) = 0 && Abs(cx - a.x - MULTI_SIDE) <= 1 && Abs(cy - a.y - MULTI_TOP) <= 1
            && Abs(a.w - cw - 2 * MULTI_SIDE) <= 1 && Abs(a.h - ch - MULTI_TOP - MULTI_SIDE) <= 1
    }
    return false
}

MultiSnapAll(&good, &bad) {
    good := [], bad := []
    MultiTick()
    for h in MultiKeys() {
        a := multiAlts[h]
        a.tries := 0, a.told := false, a.away := false
        try {
            if WinGetMinMax(h) = -1
                DllCall("ShowWindow", "Ptr", h, "Int", 4), Sleep(300)
            WinGetPos , , &ow, &oh, h
            WinGetClientPos , , &cw, &ch, h
            if (ow - cw < 4 || oh - ch < 20) && !running {
                WinActivate h
                if WinWaitActive(h, , 1) {
                    Sleep 150
                    Send "{F11}"
                    Sleep 900
                }
            }
            for z in [-1, -2]
                DllCall("SetWindowPos", "Ptr", h, "Ptr", z, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x0013)
        }
    }
    loop 12 {
        MultiTick()
        Sleep 150
        left := 0
        for h in MultiKeys()
            left += !MultiSnapped(h, multiAlts[h])
        if !left && A_Index > 1
            break
    }
    for h in MultiKeys()
        (MultiSnapped(h, multiAlts[h]) ? good : bad).Push(MultiName(multiAlts[h].n))
}

MultiSavedNo(hwnd) {
    order := cfg.Get("multiOrder", "")
    if order = "" || !(at := MultiStarted(hwnd))
        return 0
    return RegExMatch("," order ",", "," at ":(\d{1,2}),", &p) ? Integer(p[1]) : 0
}

MultiRemember() {
    out := multiMain ? MultiStarted(multiMain) ":1" : ""
    if cfg["multiFrames"]
        for h in MultiKeys()
            out .= (out = "" ? "" : ",") MultiStarted(h) ":" multiAlts[h].n
    cfg["multiOrder"] := out
    SaveConfig()
}

MultiMayMove() {
    if running || manualRun {
        Notify("Stop the macro first, then move the accounts", "bad")
        return false
    }
    return !multiSwapping
}

MultiChoose(id) {
    global multiMain
    try {
        if !IsInteger(id) || !MultiMayMove()
            return
        id := Integer(id)
        MultiTick()
        if !IndexOf(MultiWins(), id) || id = multiMain
            return
        if !cfg["multiFrames"]
            multiMain := id, MultiPin(true)
        else if multiMain
            MultiSwap(id, multiMain)
        else
            MultiPromote(id), MultiPin(multiAlts.Count > 0)
        MultiShowMain()
    } finally
        MultiRam(true)
}

MultiReorder(ids) {
    try {
        if !(ids is Array) || !cfg["multiFrames"] || !MultiMayMove()
            return
        MultiTick()
        now := MultiOrderNow()
        if ids.Length != now.Length
            return
        for id in ids
            if !IndexOf(now, id)
                return
        labels := [], small := []
        for id in now
            labels.Push(MultiLabel(MultiSlotOf(id)))
        for id in ids
            if id != multiMain
                small.Push(id)
        for i, id in small
            if (other := MultiKeys()[i]) != id
                MultiSwap(id, other)
        m := MultiLabels()
        for i, id in ids
            m[MultiSlotOf(id)] := labels[i]
        MultiLabelsSave(m)
        MultiRemember(), MultiRetitle(), MultiTick()
    } finally
        MultiRam(true)
}

MultiOrderNow() {
    list := []
    for h in MultiAllKeys() {
        at := 1
        while at <= list.Length && MultiRank(list[at]) < MultiRank(h)
            at++
        list.InsertAt(at, h)
    }
    return list
}

MultiAllKeys() {
    list := MultiKeys()
    if multiMain
        list.InsertAt(1, multiMain)
    return list
}

MultiSlotOf(h) => h = multiMain ? multiBig : multiAlts[h].n

MultiLabels() {
    m := Map()
    for e in StrSplit(cfg.Get("multiLabels", ""), ",")
        if RegExMatch(e, "^(\d{1,2}):(\d{1,2})$", &p)
            m[Integer(p[1])] := Integer(p[2])
    return m
}

MultiLabel(n) => MultiLabels().Get(n, n)

MultiLabelsSave(m) {
    out := ""
    for n, k in m
        if n != k
            out .= (out = "" ? "" : ",") n ":" k
    cfg["multiLabels"] := out
}

MultiLabelFlip(p, q) {
    m := MultiLabels(), a := m.Get(p, p), b := m.Get(q, q)
    m[p] := b, m[q] := a
    MultiLabelsSave(m)
}

MultiLabelsCheck(wins) {
    static first := true
    if cfg.Get("multiLabels", "") = "" {
        first := false
        return
    }
    keep := wins.Length && !first
    if first
        for h in wins
            keep := keep || MultiSavedNo(h) > 0
    first := false
    if !keep
        cfg["multiLabels"] := ""
}

MultiRetitle() {
    for h, a in multiAlts
        if a.gui
            a.title.Text := "   " MultiName(a.n)
}

MultiShowMain() {
    MultiRemember()
    Stale()
    FixWindow()
    try WinActivate RBX
    MultiTick()
}

MultiSwap(x, y) {
    global multiMain, multiSwapping
    if y != multiMain && x = multiMain
        z := x, x := y, y := z
    multiSwapping := true
    try {
        a := multiAlts.Delete(x)
        if y = multiMain {
            a.hwnd := y, a.tries := 0, a.told := false, a.away := false
            multiAlts[y] := a, multiMain := x
            MultiPin(true)
            MultiLabelFlip(1, a.n)
            MultiRetitle()
            MultiTrade(1, a.n)
            if WinGetMinMax(y) = -1
                DllCall("ShowWindow", "Ptr", y, "Int", 4)
            try MultiSwapWindows(x, y, a)
        } else {
            b := multiAlts.Delete(y)
            for e in [a, b]
                e.tries := 0, e.told := false, e.away := false
            a.hwnd := y, b.hwnd := x
            multiAlts[y] := a, multiAlts[x] := b
            MultiTrade(Min(a.n, b.n), Max(a.n, b.n))
        }
    } finally
        multiSwapping := false
}

MultiTrade(p, q) {
    m := MultiPicks(), was := m.Get(q, 0)
    if p > 1
        MultiFlip(m, p, q), MultiPicksSave(m)
    else if was && was != cfg["team"] {
        m[q] := cfg["team"]
        MultiPicksSave(m)
        UseTeam(was)
    }
    if (on := MultiLeech(p)) != MultiLeech(q)
        MultiLeechSet(p, !on), MultiLeechSet(q, on)
    for n in [p, q]
        if multiJumps.Has(n)
            multiJumps.Delete(n)
    MultiFlip(multiTally, p, q)
    left := ""
    if !MultiTradePick("multiAreas", "placeBox", "placeBoxSaves", "|", "=", p, q)
        left := "placing area"
    if !MultiTradePick("multiSpots", "nmSpots", "nmSpotSaves", "~", ":", p, q)
        left .= (left = "" ? "" : " and ") "defense spots"
    if left != ""
        Notify("The " left " stayed where they were: the main account's aren't saved under a name")
    out := Map()
    for key in ["multiAreas", "multiSpots", "placeBox", "nmSpots"]
        out[key] := cfg.Get(key, "")
    UI("multiCfg", out)
}

MultiFlip(m, p, q) {
    a := m.Has(p) ? m.Delete(p) : "", b := m.Has(q) ? m.Delete(q) : ""
    if a != ""
        m[q] := a
    if b != ""
        m[p] := b
}

MultiTradePick(key, val, saves, sep, cut, p, q) {
    m := Map()
    for e in StrSplit(cfg.Get(key, ""), "|")
        if RegExMatch(e, "^(\d{1,2})=(.+)$", &f)
            m[Integer(f[1])] := f[2]
    if p > 1
        MultiFlip(m, p, q)
    else {
        if !m.Has(q)
            return true
        plain := val = "placeBox" ? "180,150,600,450" : ""
        cur := cfg.Get(val, ""), cur := cur = "" ? plain : cur
        want := "", mine := ""
        for e in StrSplit(cfg.Get(saves, ""), sep) {
            if !(at := InStr(e, cut))
                continue
            name := SubStr(e, 1, at - 1), text := SubStr(e, at + 1)
            if name = m[q]
                want := text
            if text = cur && mine = ""
                mine := name
        }
        if want = "" || want = cur
            return true
        if mine = ""
            return false
        cfg[val] := want = plain ? "" : want
        m[q] := mine
    }
    out := ""
    for n, name in m
        out .= (out = "" ? "" : "|") n "=" name
    cfg[key] := out
    return true
}
