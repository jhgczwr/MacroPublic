global orderIdx := 0, orderSince := 0

OrderOn() => cfg.Has("orderOn") && cfg["orderOn"] && cfg.Has("order") && cfg["order"].Length

OrderStart() {
    global orderIdx
    orderIdx := 0
    if OrderOn()
        OrderGo(1)
}

OrderGo(i) {
    global orderIdx, orderSince
    e := cfg["order"][i]
    orderIdx := i, orderSince := A_TickCount
    if cfg["mode"] != e.mode {
        SetCfg("mode", e.mode)
        UI("refresh", UiState())
        try UpdateMapLabel()
    }
    AddLog("Order list " i "/" cfg["order"].Length ": " OrderModeName(e.mode) " for " OrderTime(e.mins))
}

OrderDue() => OrderOn() && !MultiSolo() && orderIdx >= 1 && orderIdx <= cfg["order"].Length
    && A_TickCount - orderSince >= cfg["order"][orderIdx].mins * 60000

OrderNext() {
    if !OrderDue()
        return false
    if orderIdx < cfg["order"].Length
        OrderGo(orderIdx + 1)
    else if cfg["orderRepeat"]
        OrderGo(1)
    else {
        AddLog("Order list done (" OrderTime(OrderTotal()) "), stopping")
        StopMacro()
    }
    return true
}

OrderModeName(m) => m = "Fool's Hunt" ? "Summer Hunt" : m = "Portal" ? "Portals" : m
OrderTime(mins) => mins >= 60 ? (Mod(mins, 60) ? Format("{:.1f}", mins / 60) : mins // 60) " h" : mins " min"
OrderTotal() {
    t := 0
    for e in cfg["order"]
        t += e.mins
    return t
}

ReadOrder(modes) {
    list := []
    loop ClampInt(IniRead(cfgFile, "Order", "Count", 0), 0, 20, 0) {
        f := StrSplit(IniRead(cfgFile, "Order", "S" A_Index, ""), ",")
        if f.Length = 2 && IndexOf(modes, f[1]) && IsInteger(f[2])
            list.Push({mode: f[1], mins: ClampInt(f[2], 5, 1440, 60)})
    }
    return list
}
WriteOrder(ini) {
    ini.Set("Order", "Count", cfg["order"].Length)
    for i, e in cfg["order"]
        ini.Set("Order", "S" i, e.mode "," e.mins)
}
SetOrder(list, modes) {
    if !(list is Array)
        return
    out := []
    for e in list
        if e is Map && IndexOf(modes, e.Get("mode", "")) && IsInteger(e.Get("mins", ""))
            out.Push({mode: e["mode"], mins: ClampInt(e["mins"], 5, 1440, 60)})
    if out.Length > 20
        out.Length := 20
    cfg["order"] := out
    SaveConfig()
}
