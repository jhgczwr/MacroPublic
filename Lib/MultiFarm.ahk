global multiBig := 1, multiSwapping := false, multiRunning := false, multiHomeTeam := 1
global multiStore := Map(), multiOut := Map(), multiRound := Map(), multiEnded := -1, multiOthers := []
global MULTI_TURN := 25000, MULTI_RETRY := 8000, MULTI_SLICE := 15000
global MULTI_HOLD := 10000, MULTI_BACK := 8000, MULTI_LONG := 25000, MULTI_CHAIN := 60000, MULTI_PRESS := 4000, multiWaits := Map()
global multiJobs := [], MULTI_MATE := 600000

class MultiUsed extends Map {
    Has(key) => super.Has(key) || MultiTaken(key)
}

MultiTaken(key) {
    p := StrSplit(key, ",")
    if p.Length != 2
        return false
    for u in multiOthers
        if (u.x - p[1]) ** 2 + (u.y - p[2]) ** 2 < 484
            return true
    return false
}

MultiName(n) => n = 1 ? "Main account" : "Account " MultiLabel(n)
MultiTag() => multiRunning && multiAlts.Count ? MultiName(multiBig) ": " : ""
MultiFarming() => multiRunning && running && cfg["multiFrames"] && (multiBig != 1 || MultiNumbers().Length > 0)

MultiFarmBegin() {
    global multiLoad := "", multiWork := "", multiTurnAt := 0, multiAskLater := false
    global multiSoloRun := false, multiSeen := Map(), multiTally := Map(), multiPokes := Map(), multiWaits := Map()
    global multiRunning, multiHomeTeam, multiStore, multiOut, multiRound, multiEnded, multiOthers
    multiRunning := false
    if !cfg["multiFarm"]
        return
    if !cfg["multiFrames"]
        return AddLog("Farm with all accounts needs 'Small windows for extra accounts' on (Custom > MultiAcc). Farming with the main one only")
    MultiTick()
    MultiGoHome()
    SyncTeam()
    multiHomeTeam := cfg["team"], multiStore := Map(), multiOut := Map(), multiRound := Map(), multiEnded := -1, multiOthers := []
    multiRunning := true, multiSoloRun := cfg["mode"] = "Dungeon"
    if !multiAlts.Count
        return AddLog("Farm with all accounts is on, but only one Roblox is open")
    names := ""
    for n in MultiNumbers()
        names .= (names = "" ? "" : ", ") MultiName(n)
    if names = ""
        return AddLog("Every extra account is leeching: only the main account plays")
    if multiSoloRun
        return AddLog("Dungeon with the main account and " names ": each runs its own dungeon and the macro plays one while the other's round runs"
            . (OrderOn() || cfg.Get("autoChallenge", 0) ? ". The Order list and challenges wait meanwhile" : ""))
    AddLog("Farming with the main account and " names ". They have to be in the main account's party")
}

MultiFarmEnd() {
    global multiRunning
    if !multiRunning
        return
    try MultiGoHome()
    multiRunning := false
    SaveConfig()
}

MultiState() {
    list := ["placedUnits", "allPlaced", "slotPrice", "slotMenuName", "placeUnsure", "unseenFound", "menuTimes", "walkedHere", "abilityReps",
    "nightmareCharms", "nightmareWalls", "slotStops", "slotCap", "slotOne", "slotFull", "mapFull", "goodSpots", "autoOpenSeen", "autoOpenOff", "clickOpened"]
    if multiSoloRun
        list.Push(MultiSoloState()*)
    return list
}

MultiStash(n) {
    global
    local kept := Map(), name
    for name in MultiState()
        kept[name] := %name%
    multiStore[n] := kept
}

MultiFetch(n) {
    global
    local name, value
    if multiStore.Has(n) {
        for name, value in multiStore[n]
            %name% := value
    } else {
        MultiNewRound()
        slotStops := Map(), slotCap := Map(), slotOne := Map(), slotFull := Map(), mapFull := 0, goodSpots := Map()
        autoOpenSeen := false, autoOpenOff := false, clickOpened := 0
        if multiSoloRun
            MultiSoloFresh()
    }
    MultiLoadTeam(n)
}

MultiNewRound() {
    global
    placedUnits := [], allPlaced := false, slotPrice := Map(), slotMenuName := Map(), placeUnsure := Map(), unseenFound := [], menuTimes := []
    walkedHere := false, abilityReps := [], nightmareCharms := [], nightmareWalls := ""
}

MultiLoadTeam(n) {
    if !multiRunning
        return
    i := n = 1 ? multiHomeTeam : MultiPicks().Get(n, multiHomeTeam)
    if i < 1 || i > cfg["teams"].Length
        i := 1
    t := cfg["teams"][i]
    if !t.slots.Length
        t.slots := CopySlots(cfg["slots"])
    cfg["slots"] := t.slots, cfg["build"] := t.build, cfg["team"] := i
}

MultiHwndOf(n) {
    for h, a in multiAlts
        if a.n = n
            return h
    return 0
}

MultiGo(n) {
    global multiMain, multiBig, multiSwapping
    if n = multiBig && multiMain && WinExist("ahk_id " multiMain)
        return true
    if !(to := MultiHwndOf(n)) || !WinExist("ahk_id " to)
        return false
    multiSwapping := true
    try {
        try ReleaseKeys()
        MultiStash(multiBig)
        a := multiAlts.Delete(to), old := multiMain && WinExist("ahk_id " multiMain) ? multiMain : 0
        if old {
            a.hwnd := old, a.n := multiBig, a.tries := 0, a.told := false
            multiAlts[old] := a
            if a.gui
                a.title.Text := "   " MultiName(a.n)
        } else if a.gui
            a.gui.Destroy()
        multiMain := to, multiBig := n
        MultiPin(multiAlts.Count > 0)
        try MultiSwapWindows(to, old, a)
        MultiFetch(n)
    } finally
        multiSwapping := false
    if !WindowOk()
        FixWindow()
    if running
        PictureCheck(false)
    Stale()
    return true
}

MultiSwapWindows(to, old, a) {
    if WinGetMinMax(to) != 0
        WinRestore to
    if old {
        WinGetPos &ox, &oy, &ow, &oh, old
        WinGetClientPos &cx, &cy, &cw, &ch, old
        flags := a.placed ? 0x4414 : 0x4416
        MultiPut(old, a.x + MULTI_SIDE - (cx - ox), a.y + MULTI_TOP - (cy - oy), MULTI_W + ow - cw, MULTI_H + oh - ch, flags)
    }
    MG.GetPos(&gx, &gy)
    MultiPut(to, gx + STRIP + CAP_X, gy + CAP_Y, WIN_W, WIN_H, 0x0010)
    try WinActivate to
    t0 := A_TickCount
    while A_TickCount - t0 < 1500 && !WindowOk()
        Sleep 50
    if a.gui
        DllCall("SetWindowPos", "Ptr", a.gui.Hwnd, "Ptr", -1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x0013)
    Sleep 400
}

MultiGoHome() {
    global multiMain, multiBig, multiSwapping
    if multiBig = 1 || MultiGo(1)
        return
    multiSwapping := true
    try {
        MultiStash(multiBig)
        if multiMain && WinExist("ahk_id " multiMain)
            multiAlts[multiMain] := MultiEntry(multiMain, multiBig)
        multiMain := 0, multiBig := 1
        MultiPin(multiAlts.Count > 0)
        MultiFetch(1)
    } finally
        multiSwapping := false
}

MultiNumbers() {
    out := []
    for h in MultiKeys()
        if multiAlts[h].n != 1 && !multiOut.Has(multiAlts[h].n) && !MultiLeech(multiAlts[h].n)
            out.Push(multiAlts[h].n)
    return out
}

MultiReady() {
    global multiRound := Map(1, true)
    try {
        for n in MultiNumbers() {
            if !MultiGo(n)
                continue
            MultiNewRound()
            Step("waiting for this account's map")
            if !WaitFor(() => (Stale(), IsLoaded() && !Det("Lobby")), 20000, 500) {
                AddLog("Not in this match (is it in the main account's party?). Skipped this round")
                SaveDebugShot("multi_not_in")
                continue
            }
            SetupCamera()
            MultiDefenses()
            loop 3 {
                Stale()
                if !Det("VoteStart")
                    break
                Clk(350, 103), Clk(350, 100), Clk(350, 97)
                Wait(400)
            }
            multiRound[n] := true
        }
    } finally
        MultiGoHome()
}

MultiSteps() {
    if BuildMode()
        return cfg["build"]
    order := [], steps := []
    for i, sl in cfg["slots"] {
        if !sl.on || sl.count < 1
            continue
        at := 1
        while at <= order.Length && cfg["slots"][order[at]].prio <= sl.prio
            at++
        order.InsertAt(at, i)
    }
    for i in order
        steps.Push({kind: "place", slot: i, count: cfg["slots"][i].count, up: 0, units: 0})
    for i in order
        if cfg["slots"][i].up
            steps.Push({kind: "upgrade", slot: i, count: 1, up: cfg["slots"][i].limit ? cfg["slots"][i].limit : -1, units: 0})
    return steps
}

MultiJob(n) => {n: n, steps: "", i: 1, ctx: "", began: false, got: 0, units: [], up: "", since: 0, nextAt: 0, lastAt: 0, done: false, waitEnd: 0, endAt: 0, gated: false, later: [], voted: false, votes: 0, want: ""}

MultiStage(ctx) {
    global multiAskLater, multiWaits := Map(), multiJobs := []
    jobs := multiJobs, home := MultiJob(1), home.ctx := ctx
    if multiAskLater
        home.later.Push([0, {count: 1}]), multiAskLater := false
    jobs.Push(home)
    for n in MultiNumbers()
        if multiRound.Has(n)
            jobs.Push(MultiJob(n))
    cur := home, turnAt := A_TickCount
    try {
        loop {
            Chk()
            Stale()
            if !WinExist(RBX) || IsDisconnected() {
                if cur.n = 1 {
                    CheckConnection()
                    return
                }
                multiOut[cur.n] := true, cur.done := true
                AddLog("Disconnected or closed. Going on without it until you start the macro again")
                gone := cur.n
                MultiGoHome()
                MultiForget(gone)
                cur := home, turnAt := A_TickCount
                continue
            }
            if StageOver() {
                if cur.n = 1
                    return
                out := cur
                MultiGoHome()
                cur := home, turnAt := A_TickCount
                Stale()
                if StageOver()
                    return
                out.done := true
                if multiRound.Has(out.n)
                    multiRound.Delete(out.n)
                MultiForget(out.n)
                AddLog(MultiName(out.n) " left the match, going on without it this round")
                continue
            }
            hold := MultiHold(cur)
            if !hold
                MultiLeechTick()
            for j in jobs
                j.done := j.done || MultiLeech(j.n)
            now := A_TickCount, back := hold ? 0 : MultiComing()
            if !back && MultiIsReady(cur, now) && (hold || now - turnAt < MULTI_TURN) {
                cur.lastAt := now
                MultiSlice(cur)
                continue
            }
            next := "", busy := false
            for j in jobs {
                busy := busy || !j.done || !MultiLeech(j.n) && MultiTimer(j.n)
                if j != cur && !hold && MultiIsReady(j, now) && (!IsObject(next) || j.n = back || next.n != back && j.lastAt < next.lastAt)
                    next := j
            }
            if !busy {
                MultiGoHome()
                AddLog("Every account's build order is done")
                return
            }
            if IsObject(next) {
                if MultiGo(next.n) {
                    cur := next, cur.lastAt := A_TickCount
                    AddLog("Its turn")
                } else {
                    next.done := true, multiOut[next.n] := true
                    AddLog(MultiName(next.n) "'s Roblox is gone, going on without it")
                    MultiForget(next.n)
                }
                turnAt := A_TickCount
                continue
            }
            if MultiIsReady(cur, now) {
                turnAt := now
                continue
            }
            Step(MultiWaitText(jobs, cur))
            Wait(400)
        }
    } finally
        MultiGoHome()
}

MultiWaitText(jobs, cur) {
    open := "", at := 0, who := 0
    for j in jobs {
        if MultiLeech(j.n)
            continue
        if !j.done
            open .= (open = "" ? "" : ", ") MultiName(j.n)
        if (t := MultiTimer(j.n)) && (!at || t < at)
            at := t, who := j.n
    }
    if open = ""
        return "build orders done, watching the stage" (at ? " (" MultiName(who) " has something to repeat in " Max(1, Ceil((at - A_TickCount) / 5000) * 5) " s)" : "")
    return (cur.done ? "build order done. " : "") open " can't place or upgrade yet, waiting"
}

MultiForget(n) {
    MultiWaitDrop(n)
    if multiStore.Has(n)
        multiStore.Delete(n)
}

MultiIsReady(j, now) => !MultiLeech(j.n) && (!j.done && now >= j.nextAt && !MultiWanting(j) || (at := MultiTimer(j.n)) && now >= at)

MultiTimer(n) {
    if n != multiBig && !multiStore.Has(n)
        return 0
    reps := n = multiBig ? abilityReps : multiStore[n]["abilityReps"]
    charms := n = multiBig ? nightmareCharms : multiStore[n]["nightmareCharms"]
    walls := n = multiBig ? nightmareWalls : multiStore[n]["nightmareWalls"]
    at := 0
    for list in [reps, charms]
        for r in list
            if !at || r.next < at
                at := r.next
    if IsObject(walls) && (!at || walls.next < at)
        at := walls.next
    return at
}

MultiOtherUnits(n) {
    out := []
    if multiSoloRun
        return out
    for k, kept in multiStore
        if k != n
            for u in kept["placedUnits"]
                if !UnitGone(u)
                    out.Push(u)
    return out
}

MultiByLabel(k) {
    if multiBig && MultiLabel(multiBig) = k
        return multiBig
    for h, a in multiAlts
        if MultiLabel(a.n) = k
            return a.n
    return 0
}

MultiMateUnit(st, me, &why := "", &later := false) {
    why := "", later := false, name := "Account " st.onAcc
    if !MultiFarming() || multiSoloRun {
        why := name "'s units are only known with Farm with all accounts on and everyone in the same match"
        return 0
    }
    if !(n := MultiByLabel(st.onAcc)) || multiOut.Has(n) {
        why := name " isn't open"
        return 0
    }
    if n = me {
        why := name " is this account itself (pick My unit for its own units)"
        return 0
    }
    if !multiRound.Has(n) || MultiLeech(n) {
        why := name " isn't playing this round"
        return 0
    }
    k := 0, units := n = multiBig ? placedUnits : multiStore.Has(n) ? multiStore[n]["placedUnits"] : []
    for u in units {
        if u.slot != st.onSlot || ++k != st.onUnit
            continue
        if !UnitGone(u) && !u.lost
            return u
        why := name "'s slot " st.onSlot " unit " st.onUnit " " (UnitGone(u) ? "is gone" : "can't be found on the map")
        return 0
    }
    why := name "'s slot " st.onSlot " unit " st.onUnit " isn't placed"
    for j in multiJobs
        if j.n = n && !j.done
            later := true
    return 0
}

MultiWanting(j) {
    if !IsObject(j.want)
        return false
    MultiMateUnit(j.want, j.n, , &later)
    return later && A_TickCount - j.since < MULTI_MATE
}

MultiNext(j, at := 0) {
    j.i++, j.began := false, j.waitEnd := 0, j.endAt := at ? at : A_TickCount
    if (due := MultiWaitDue(j)) && due - A_TickCount > MULTI_HOLD {
        j.began := true, j.waitEnd := due, j.nextAt := due - MULTI_BACK
        multiWaits[j.n] := {due: due, back: j.nextAt}
        AddLog("Step " j.i ": " StepText(j.steps[j.i]))
    }
}

MultiStepKind(j, i) => IsObject(j.steps) && i >= 1 && i <= j.steps.Length ? j.steps[i].kind : ""

MultiWaitDue(j) => MultiStepKind(j, j.i) != "wait" ? 0 : j.waitEnd ? j.waitEnd : (j.endAt ? j.endAt : A_TickCount) + j.steps[j.i].count * 1000

MultiHold(j) {
    if !IsObject(j) || j.done
        return false
    if due := MultiWaitDue(j)
        return due - A_TickCount <= MULTI_HOLD
    return !j.began && MultiStepKind(j, j.i) != "" && MultiStepKind(j, j.i - 1) = "wait"
}

MultiPressOk(j) => !MultiHold(j) || (due := MultiWaitDue(j)) && due - A_TickCount > MULTI_PRESS

MultiComing(early := 0) {
    best := 0, at := 0
    for n, w in multiWaits
        if n != multiBig && !multiOut.Has(n) && !MultiLeech(n) && A_TickCount >= w.back - early && (!best || w.due < at)
            best := n, at := w.due
    return best
}

MultiOtherWait() {
    for n, w in multiWaits
        if n != multiBig && !multiOut.Has(n) && !MultiLeech(n) && w.due - A_TickCount <= MULTI_CHAIN
            return n
    return 0
}

MultiWaitDrop(n) {
    if multiWaits.Has(n)
        multiWaits.Delete(n)
}

MultiWait(j, st) {
    if !j.waitEnd
        j.waitEnd := MultiWaitDue(j)
    if j.waitEnd - A_TickCount > MULTI_HOLD {
        j.nextAt := j.waitEnd - MULTI_BACK
        multiWaits[j.n] := {due: j.waitEnd, back: j.nextAt}
        return false
    }
    while (left := j.waitEnd - A_TickCount) > 0 {
        if StageOver()
            return false
        if left > MULTI_PRESS && (at := MultiTimer(j.n)) && A_TickCount >= at {
            NightmareCharmTick()
            continue
        }
        Step("build order: waiting " Ceil(left / 1000) " s")
        Wait(Min(left, 500))
    }
    MultiWaitDrop(j.n)
    AddLog("Step " j.i ": wait over, " Format("{:.1f}", (A_TickCount - j.waitEnd) / 1000) " s late")
    MultiNext(j, j.waitEnd)
    return true
}

MultiSlice(j) {
    global multiOthers := MultiOtherUnits(j.n)
    if (at := MultiTimer(j.n)) && A_TickCount >= at && MultiPressOk(j)
        NightmareCharmTick()
    if j.later.Length && !Det("VoteStart") {
        for e in j.later
            NightmareHordesStep(e[1] ? e[1] : "No at the start", e[2])
        j.later := []
    }
    if j.done || A_TickCount < j.nextAt
        return
    if !IsObject(j.steps)
        j.steps := j.n = 1 ? NdKeepSteps(MultiSteps()) : MultiSteps()
    if !IsObject(j.ctx)
        j.ctx := NewPlaceCtx()
    ctx := j.ctx, ctx.build := true, ctx.over := false
    if !(ctx.used is MultiUsed) {
        used := MultiUsed()
        for k, v in ctx.used
            used[k] := v
        ctx.used := used
    }
    if j.i > j.steps.Length {
        if j.later.Length {
            j.nextAt := A_TickCount + 3000
            return
        }
        j.done := true
        AddLog(j.steps.Length ? "Build order done" : "No steps in its build order, nothing to place")
        return
    }
    st := j.steps[j.i]
    if !j.began && st.kind != "wait" && MultiStepKind(j, j.i + 1) = "wait" && MultiStepKind(j, j.i - 1) != "wait" && (n := MultiOtherWait()) {
        j.nextAt := Max(multiWaits[n].back, A_TickCount) + 1000
        if !j.gated
            j.gated := true, AddLog("Step " j.i ": has a Wait after it, holding off until " MultiName(n) "'s timed steps are done")
        return
    }
    if !j.began {
        j.began := true, j.got := 0, j.units := [], j.up := "", j.since := A_TickCount, j.waitEnd := 0
        AddLog("Step " j.i ": " StepText(st))
    }
    switch st.kind {
        case "place":
            if !IsObject(j.up) {
                if !MultiPlace(j, st)
                    return
                if st.up = 0 || !j.units.Length
                    return MultiNext(j)
            }
            if MultiUpgrade(j, st.up)
                MultiNext(j)
        case "auto":
            if ChrolloMate(st) {
                if !IsObject(j.want) {
                    j.want := st
                    if MultiWanting(j)
                        AddLog("Step " j.i ": waits until Account " st.onAcc " has placed slot " st.onSlot "'s unit " st.onUnit " (10 min at most)")
                }
                if MultiWanting(j)
                    return
                j.want := ""
            }
            if st.HasOwnProp("manual") && st.manual {
                ManualAbilityStep(j.i, st)
                if st.HasOwnProp("rep") && st.rep
                    AbilityRepeatAdd(j.i, st)
            } else
                AutoAbilityStep(j.i, st)
            MultiNext(j)
        case "prio": PrioStep(j.i, st), MultiNext(j)
        case "hordes":
            if Det("VoteStart")
                j.later.Push([j.i, st]), AddLog("Step " j.i ": waits until the start vote is gone")
            else
                NightmareHordesStep(j.i, st)
            MultiNext(j)
        case "charm": NightmareCharmStep(j.i, st), MultiNext(j)
        case "walls": NightmareWallsStep(j.i, st), MultiNext(j)
        case "wait":
            if MultiWait(j, st) && MultiHold(j)
                MultiSlice(j)
        default:
            if !IsObject(j.up) {
                most := st.HasOwnProp("units") && st.units ? st.units : 99
                for u in placedUnits
                    if u.slot = st.slot && !UnitGone(u) && j.units.Length < most
                        j.units.Push(u)
                if !j.units.Length {
                    AddLog("Step " j.i ": no slot " st.slot " units placed yet, skipping")
                    return MultiNext(j)
                }
            }
            if MultiUpgrade(j, st.up)
                MultiNext(j)
    }
}

MultiPlace(j, st) {
    ctx := j.ctx, part := {}
    for k, v in st.OwnProps()
        part.%k% := v
    part.count := st.count - j.got
    FreeGoneSpots(ctx)
    ctx.till := A_TickCount + MULTI_SLICE, ctx.why := ""
    for n, w in multiWaits
        if n != j.n && !multiOut.Has(n) && !MultiLeech(n)
            ctx.till := Min(ctx.till, Max(w.back, A_TickCount + 1000))
    try {
        if st.HasOwnProp("near") && st.near
            fresh := PlaceNear(ctx, j.i, part)
        else
            fresh := PlaceSlot(ctx, st.slot, part.count, st.HasOwnProp("hill") && st.hill, st.HasOwnProp("farm") && st.farm)
    } finally
        ctx.DeleteProp("till")
    for u in fresh
        j.units.Push(u)
    j.got += fresh.Length
    if fresh.Length
        j.since := A_TickCount
    if ctx.over
        return false
    if j.got < st.count {
        if ctx.why != "" && A_TickCount - j.since < 360000 {
            if ctx.why = "yen"
                j.nextAt := A_TickCount + MULTI_RETRY
            return false
        }
        AddLog("Step " j.i ": only " j.got " of " st.count " placed")
    }
    return true
}

MultiUpgrade(j, times) {
    if times = -2 {
        AutoUpgradeOn(j.units)
        return true
    }
    if !IsObject(j.up) {
        j.up := {start: Map(), gainAt: A_TickCount}
        for u in j.units
            j.up.start[u] := u.HasOwnProp("lvlEst") ? u.lvlEst : 0
    }
    left := 0, gain := 0
    for u in j.units {
        base := j.up.start[u], have := (u.HasOwnProp("lvlEst") ? u.lvlEst : 0) - base
        if u.maxed || u.lost || (times >= 0 && have >= times)
            continue
        left++
        if StageOver()
            return false
        if gain && MultiComing()
            break
        g := UpgradeUnit(u, times < 0 ? 3 : Min(3, times - have), false, times < 0 ? -1 : base + times)
        gain += g
        if !g && !u.maxed && !u.lost
            break
    }
    if !left {
        AddLog("Slot " j.units[1].slot ": " (times < 0 ? "fully upgraded" : "upgraded"))
        return true
    }
    if gain {
        j.up.gainAt := A_TickCount
        return false
    }
    if A_TickCount - j.up.gainAt > (times < 0 ? 300000 : 150000) {
        AddLog("Slot " j.units[1].slot ": no upgrade went through for a while (not enough yen?), moving to the next step")
        return true
    }
    j.nextAt := A_TickCount + MULTI_RETRY
    return false
}

MultiRoundEnd() {
    global multiEnded
    if multiEnded = stageStart
        return
    Stale()
    if !StageOver() || Det("Lobby")
        return
    multiEnded := stageStart
    try {
        for n in MultiNumbers() {
            if !multiRound.Has(n) || !MultiGo(n)
                continue
            Step("closing its reward popups")
            loop 3 {
                ClickAway()
                Wait(500)
            }
            loop 8 {
                Stale()
                if !PartyEndPopup()
                    break
                ClickAway()
                Wait(500)
            }
        }
    } finally
        MultiGoHome()
}

global multiJumps := Map(), MULTI_JUMP := 600000

MultiLeech(n) => cfg["multiFrames"] && InStr("," cfg["multiLeech"] ",", "," n ",") > 0

MultiLeechSet(n, on) {
    if !IsInteger(n) || n < 1 || n > 99
        return
    n := Integer(n), out := ""
    for v in StrSplit(cfg["multiLeech"], ",")
        if IsInteger(v) && v != n
            out .= (out = "" ? "" : ",") v
    if on
        out .= (out = "" ? "" : ",") n
    if multiJumps.Has(n)
        multiJumps.Delete(n)
    cfg["multiLeech"] := out
    SaveConfig()
    MultiRam()
}

MultiLeechTick() {
    if !running || manualRun || !cfg["multiFrames"] || cfg["multiLeech"] = ""
        return
    all := Map()
    if multiMain
        all[multiBig] := multiMain
    for h, a in multiAlts
        all[a.n] := h
    did := false
    for n, h in all {
        if !MultiLeech(n) || A_TickCount < multiJumps.Get(n, 0)
            continue
        did := true
        if MultiJump(h) {
            multiJumps[n] := A_TickCount + MULTI_JUMP
            AddLog(MultiName(n) " (leeching): jumped so it isn't kicked")
        } else {
            multiJumps[n] := A_TickCount + 30000
            AddLog(MultiName(n) " (leeching): couldn't switch to its window to jump, trying again in 30 s")
        }
    }
    if !did
        return
    try WinActivate RBX
    Sleep 250
    Stale()
}

MultiJump(hwnd) {
    try {
        WinActivate hwnd
        if !WinWaitActive(hwnd, , 1)
            return false
        Sleep 250
        SendEvent "{Space down}"
        Sleep 120
        SendEvent "{Space up}"
        Sleep 150
        return true
    }
    return false
}

MultiVal(key) => (v := MultiPicked(key)) != "" ? v : cfg.Get(key, "")

MultiPicked(key) {
    if !multiRunning || multiBig = 1
        return ""
    want := ""
    for e in StrSplit(cfg.Get(key = "placeBox" ? "multiAreas" : "multiSpots", ""), "|")
        if (p := InStr(e, "=")) && SubStr(e, 1, p - 1) = multiBig
            want := SubStr(e, p + 1)
    if want = ""
        return ""
    saves := cfg.Get(key = "placeBox" ? "placeBoxSaves" : "nmSpotSaves", ""), cut := key = "placeBox" ? "=" : ":"
    for e in StrSplit(saves, key = "placeBox" ? "|" : "~")
        if (p := InStr(e, cut)) && SubStr(e, 1, p - 1) = want
            return SubStr(e, p + 1)
    return ""
}

MultiDefenses() {
    if !NightmareMode() || MultiPicked("nmSpots") = ""
        return
    for name in NM_SPOT_ITEMS()
        if NmMySpots(name).Length
            NightmareDefenses(name)
}

MultiLeave() {
    if multiRunning && multiBig != 1
        MultiLoadTeam(1)
}

global multiSoloRun := false, multiSeen := Map(), multiTally := Map(), multiPokes := Map()
global multiMapSure := false, multiSetupAt := 0
global MULTI_WATCH := 2500, MULTI_REVISIT := 15000, MULTI_RELOOK := 6000, MULTI_STEP := 60000
global multiLoad := "", multiWork := "", multiTurnAt := 0, multiAskLater := false

MultiSolo() => multiSoloRun && multiRunning && running && (multiBig != 1 || MultiPhase() = "load" || MultiPhase() = "build" || multiOut.Has(1) || MultiLeech(1) || MultiNumbers().Length > 0)
MultiTeam() => !multiSoloRun && MultiFarming()

MultiSoloState() => ["stageActive", "stageStart", "curMap", "mapHow", "curDepth", "prevDepth", "dungeonTotal", "lastMapRaw", "lastCurseRaw", "lastResult",
    "defeatStreak", "postStage", "idleSince", "bossDone", "chestsDone", "closeStreak", "lostRooms", "lastRoomI", "roomBoosts", "dungeonLoot", "multiLoad", "multiWork"]

MultiSoloFresh() {
    global
    stageActive := false, stageStart := 0, curMap := "Unknown", mapHow := "", curDepth := "", prevDepth := "", dungeonTotal := 20
    lastMapRaw := "", lastCurseRaw := "", lastResult := "", defeatStreak := 0, postStage := 0, idleSince := 0
    bossDone := false, chestsDone := false, closeStreak := 0, lostRooms := Map(), lastRoomI := 0, roomBoosts := [], dungeonLoot := Map(), multiLoad := "", multiWork := ""
}

MultiSoloCan(n) => !multiOut.Has(n) && !MultiLeech(n)

MultiSoloOthers() {
    list := MultiNumbers()
    if multiBig != 1 && MultiSoloCan(1)
        list.InsertAt(1, 1)
    return list
}

MultiPhase() => IsObject(multiLoad) ? "load" : !stageActive ? "room" : IsObject(multiWork) && !multiWork.done ? "build" : allPlaced ? "watch" : "room"

MultiAllAtSpots() {
    if MultiPhase() != "build" && MultiPhase() != "watch"
        return false
    for n in MultiSoloOthers()
        if !multiSeen.Has(n) || multiSeen[n].phase != "build" && multiSeen[n].phase != "watch"
            return false
    return true
}

MultiSoloVote() {
    if !IsObject(multiWork) || multiWork.voted || !MultiAllAtSpots()
        return
    Stale()
    if !Det("VoteStart") {
        multiWork.voted := ++multiWork.votes >= 3
        return
    }
    Step("everyone is at their spots, pressing Yes")
    loop 3 {
        Clk(350, 103), Clk(350, 100), Clk(350, 97)
        Wait(400)
        Stale()
        if !Det("VoteStart") {
            multiWork.voted := true
            AddLog("Everyone is at their spots: pressed Yes to start")
            return
        }
    }
    if ++multiWork.votes >= 3
        multiWork.voted := true, AddLog("The start vote is still up after pressing Yes, letting it run out")
}

MultiSoloNext(any := false) {
    best := 0, bestAt := 0, bestPri := 9, now := A_TickCount, vote := MultiAllAtSpots()
    waitLeft := IsObject(multiWork) && !multiWork.done && (due := MultiWaitDue(multiWork)) ? due - now : 0
    if !any && MultiHold(multiWork)
        return 0
    if !any && (n := MultiComing())
        return n
    for n in MultiSoloOthers() {
        seen := multiSeen.Has(n) ? multiSeen[n] : {at: 0, phase: "room", nextAt: 0, voted: true}
        due := (at := MultiTimer(n)) && now >= at
        switch seen.phase {
            case "room": pri := 1, ready := true
            case "load": pri := 2, ready := now - seen.at >= MULTI_RELOOK
            case "build": pri := 3, ready := now >= seen.nextAt || due
            default: pri := 3, ready := now - seen.at >= MULTI_REVISIT || due
        }
        if vote && !seen.voted
            pri := 2, ready := true
        if !ready && !any
            continue
        if waitLeft && !any && (seen.phase = "room" || seen.phase = "load") && waitLeft < MULTI_LONG + MULTI_BACK
            continue
        if pri < bestPri || pri = bestPri && seen.at < bestAt
            best := n, bestAt := seen.at, bestPri := pri
    }
    return best
}

MultiSoloGo(n) {
    global multiTurnAt
    phase := MultiPhase()
    multiSeen[multiBig] := {at: A_TickCount, phase: phase, nextAt: phase = "build" ? multiWork.nextAt : 0,
        voted: phase != "build" && phase != "watch" || !IsObject(multiWork) || multiWork.voted}
    if MultiGo(n) {
        multiTurnAt := A_TickCount
        try UpdateMapLabel()
        return true
    }
    MultiWaitDrop(n)
    if n = 1
        MultiGoHome()
    else {
        multiOut[n] := true
        AddLog(MultiName(n) "'s Roblox is gone, going on without it")
    }
    return false
}

MultiSoloSwitch() => (n := MultiSoloNext()) ? (MultiSoloGo(n), true) : false

MultiSoloLoad(ld) {
    global multiLoad
    if !MultiSolo() || !MultiSoloOthers().Length
        return false
    multiLoad := ld
    return true
}

MultiSoloBuild() {
    global multiWork, multiTurnAt, stageStart, allPlaced, multiSetupAt
    if allPlaced
        return
    if !IsObject(multiWork) {
        stageStart := A_TickCount
        MultiWaitDrop(multiBig)
        multiWork := MultiJob(multiBig), multiTurnAt := A_TickCount - MULTI_STEP
        if multiSetupAt
            AddLog("Ready to place " Round((A_TickCount - multiSetupAt) / 1000, 1) " s after its map had loaded"), multiSetupAt := 0
    }
}

MultiSoloRound() {
    global multiWork := "", multiLoad := ""
}

MultiSoloTick() {
    global multiLoad, multiWork, multiTurnAt, allPlaced, multiMapSure, multiSetupAt, idleSince
    if !MultiSoloCan(multiBig) {
        if n := MultiSoloNext(true)
            return MultiSoloGo(n)
        AddLog("No account is left to play, stopping")
        StopMacro()
        Chk()
        return
    }
    phase := MultiPhase(), hold := phase = "build" && MultiHold(multiWork)
    if !hold && (n := MultiComing(phase = "room" || phase = "load" ? MULTI_LONG : 0))
        return MultiSoloGo(n)
    if phase = "room" || !WinExist(RBX) || IsDisconnected() {
        multiLoad := ""
        Tick()
        MultiSoloStuck(15000)
        return
    }
    if !hold
        MultiLeechTick()
    if phase = "load" {
        Step("loading the map")
        res := LoadWait(multiLoad, A_TickCount + 1500)
        if res = "wait"
            return MultiSoloSwitch()
        fromRoom := multiLoad.fromRoom, multiLoad := ""
        if res = "loaded" {
            multiMapSure := fromRoom && curMap != "Unknown", multiSetupAt := A_TickCount
            try LoadDone()
            finally multiMapSure := false
        }
        return
    }
    MultiSoloVote()
    Stale()
    if phase = "build" {
        if StageOver() {
            allPlaced := true, multiWork := ""
            MultiWaitDrop(multiBig)
            Tick()
            return
        }
        now := A_TickCount, ready := MultiIsReady(multiWork, now)
        if ready && (hold || now - multiTurnAt < MULTI_STEP) {
            stepWas := multiWork.i
            MultiSlice(multiWork)
            allPlaced := multiWork.done
            if multiWork.i != stepWas && !MultiHold(multiWork)
                multiTurnAt := A_TickCount - MULTI_STEP
            return
        }
        if MultiSoloSwitch()
            return
        if ready
            multiTurnAt := now
        else {
            Step("can't place or upgrade yet, waiting")
            Wait(400)
        }
        return
    }
    UpgradeAndWatch(A_TickCount + MULTI_WATCH)
    Stale()
    if stageActive && !StageOver() && (StageBarUp() || IsLoaded()) {
        idleSince := 0
        if A_TickCount - multiPokes.Get(multiBig, 0) > 300000
            multiPokes[multiBig] := A_TickCount, ClickAway()
        MultiSoloSwitch()
        return
    }
    Tick()
    MultiSoloStuck(3000)
}

MultiSoloStuck(ms) {
    if idleSince && A_TickCount - idleSince >= ms && !IsObject(multiLoad)
        MultiSoloSwitch()
}

MultiRetire(why) {
    if !MultiSolo() || !MultiSoloOthers().Length
        return false
    multiOut[multiBig] := true
    AddLog(why ". Stopped for this account, the others go on")
    try SendWebhook(MultiName(multiBig) " stopped", why ". The other accounts go on.", 0xF59E0B)
    return true
}

MultiExtraConnection(force) {
    global stageActive
    here := WinExist(RBX)
    if !force && here && !IsDisconnected()
        return false
    stageActive := false
    if !force && here && !SameAccount(discoText) {
        AddLog("Disconnected! Pressing Reconnect...")
        if ReconnectHere() {
            AddLog("Reconnected")
            return true
        }
    }
    multiOut[multiBig] := true
    AddLog((here ? "Couldn't get back into the game" : "Its Roblox is closed") ". Going on without this account until you start the macro again")
    return true
}

MultiCount() {
    if !MultiSolo()
        return
    if !multiTally.Has(multiBig)
        multiTally[multiBig] := {won: 0, lost: 0}
    t := multiTally[multiBig]
    t.won += lastResult = "win", t.lost += lastResult = "loss"
    AddLog("This account so far: " t.won " won, " t.lost " lost")
}
