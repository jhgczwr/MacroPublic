global SINGLETON_NAME := "ROBLOX_singletonEvent"

CloseSingletonNow() {
    r := CloseSingleton()
    if !r.procs
        return Notify("Open Roblox first, then press this", "bad")
    if r.closed {
        AddLog("Closed Roblox_SingletonEvent in " r.closed " Roblox window" (r.closed = 1 ? "" : "s"))
        return Notify("Event closed. You can open another Roblox now", "good")
    }
    if r.denied {
        AddLog("Couldn't close Roblox_SingletonEvent: Windows didn't allow access to Roblox (error " r.err ")")
        return Notify("Roblox didn't allow it" (A_IsAdmin ? "" : ". If Roblox runs as administrator, run the macro as administrator too"), "bad")
    }
    AddLog("Roblox_SingletonEvent wasn't found in any open Roblox")
    Notify("Event not found: it's already closed, or Roblox changed it", "bad")
}

CloseSingleton(exe := "RobloxPlayerBeta.exe", name := SINGLETON_NAME) {
    r := {procs: 0, closed: 0, denied: 0, err: 0}
    for pid in SingletonPids(exe) {
        r.procs++
        h := DllCall("OpenProcess", "UInt", 0x0440, "Int", 0, "UInt", pid, "Ptr")
        if !h {
            r.denied++, r.err := A_LastError
            continue
        }
        try {
            n := SingletonCloseIn(h, name, &err)
            if n > 0
                r.closed++
            else if n < 0
                r.denied++, r.err := err
        } finally
            DllCall("CloseHandle", "Ptr", h)
    }
    return r
}

SingletonPids(exe) {
    pids := []
    snap := DllCall("CreateToolhelp32Snapshot", "UInt", 2, "UInt", 0, "Ptr")
    if snap = -1
        return pids
    size := A_PtrSize = 8 ? 568 : 556
    pe := Buffer(size, 0)
    NumPut("UInt", size, pe)
    ok := DllCall("Process32FirstW", "Ptr", snap, "Ptr", pe)
    while ok {
        if StrGet(pe.Ptr + (A_PtrSize = 8 ? 44 : 36), 260, "UTF-16") = exe
            pids.Push(NumGet(pe, 8, "UInt"))
        ok := DllCall("Process32NextW", "Ptr", snap, "Ptr", pe)
    }
    DllCall("CloseHandle", "Ptr", snap)
    return pids
}

SingletonCloseIn(proc, name, &err) {
    err := 0
    list := SingletonHandles(proc, &err)
    if !list
        return -1
    me := DllCall("GetCurrentProcess", "Ptr")
    types := Map(), closed := 0, tried := 0, copied := 0, stuck := false
    for e in list {
        if types.Has(e.type) && !types[e.type]
            continue
        dup := 0
        tried++
        if !DllCall("DuplicateHandle", "Ptr", proc, "Ptr", e.handle, "Ptr", me, "Ptr*", &dup, "UInt", 0, "Int", 0, "UInt", 2) {
            err := A_LastError
            continue
        }
        copied++
        if !types.Has(e.type)
            types[e.type] := SingletonObjText(dup, 2) = "Event"
        hit := types[e.type] && RegExMatch(SingletonObjText(dup, 1), "i)\\\Q" name "\E$")
        DllCall("CloseHandle", "Ptr", dup)
        if !hit
            continue
        moved := 0
        if DllCall("DuplicateHandle", "Ptr", proc, "Ptr", e.handle, "Ptr", me, "Ptr*", &moved, "UInt", 0, "Int", 0, "UInt", 3) {
            DllCall("CloseHandle", "Ptr", moved)
            closed++
        } else
            err := A_LastError, stuck := true
    }
    return stuck || (tried && !copied) ? -1 : closed
}

SingletonHandles(proc, &err) {
    size := 0x10000
    loop 12 {
        buf := Buffer(size, 0), need := 0
        st := DllCall("ntdll\NtQueryInformationProcess", "Ptr", proc, "Int", 51, "Ptr", buf, "UInt", size, "UInt*", &need, "UInt")
        if st != 0xC0000004
            break
        size := Max(size * 2, need + 0x1000)
    }
    if st {
        err := Format("0x{:08X}", st)
        return 0
    }
    list := [], entry := 3 * A_PtrSize + 16
    loop NumGet(buf, 0, "UPtr") {
        p := 2 * A_PtrSize + (A_Index - 1) * entry
        list.Push({handle: NumGet(buf, p, "Ptr"), type: NumGet(buf, p + 3 * A_PtrSize + 4, "UInt")})
    }
    return list
}

SingletonObjText(h, what) {
    buf := Buffer(4096, 0)
    if DllCall("ntdll\NtQueryObject", "Ptr", h, "Int", what, "Ptr", buf, "UInt", buf.Size, "UInt*", 0, "UInt")
        return ""
    len := NumGet(buf, 0, "UShort"), p := NumGet(buf, A_PtrSize, "Ptr")
    return len && p ? StrGet(p, len // 2, "UTF-16") : ""
}
