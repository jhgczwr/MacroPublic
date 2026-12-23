AutoUpdate(repo, file) {
    for a in MacroArgs()
        if a = "--updated"
            return UpdateStatus(IniRead(A_ScriptDir "\Settings\update.ini", "Update", "Tried", "") = VerOf(APP_VER) ? "updated" : "restarted")
    UpdateStatus("check")
    newest := VerOf(NewestVersion(repo, file))
    if newest = ""
        return UpdateStatus("offline")
    if !VerNewer(newest, VerOf(APP_VER))
        return UpdateStatus("latest")
    tried := A_ScriptDir "\Settings\update.ini"
    if IniRead(tried, "Update", "Tried", "") = newest
        return UpdateStatus("skipped", newest)
    try {
        DirCreate A_ScriptDir "\Settings"
        IniWrite newest, tried, "Update", "Tried"
    }
    UpdateStatus("found", newest)
    if StartUpdater() = false
        UpdateStatus("failed", newest)
}

UpdateStatus(state, ver := "") {
    try %"SplashNote"%(state, ver)
}

MacroArgs() => A_Args

NewestVersion(repo, file) {
    urls := ["https://raw.githubusercontent.com/" repo "/main/" file, "https://cdn.jsdelivr.net/gh/" repo "@main/" file]
    for url in urls {
        try {
            req := ComObject("WinHttp.WinHttpRequest.5.1")
            req.SetTimeouts(2500, 2500, 2500, 2500)
            req.Open("GET", url, true)
            req.Send()
            end := A_TickCount + 6000
            while !UpdateAnswered(req) {
                if A_TickCount > end {
                    try req.Abort()
                    throw Error("timeout")
                }
                Sleep 25
            }
            if req.Status = 200
                return req.ResponseText
        }
    }
    return ""
}

UpdateAnswered(req) {
    if req.WaitForResponse(0)
        return true
    try {
        req.Status
        return true
    }
    return false
}

StartUpdater(now := false) {
    try {
        Run 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' A_ScriptDir '\Lib\Updater.ps1" -Auto' (now ? ' -Now' : '') ' -Ahk "'
            . (A_IsCompiled ? A_ScriptFullPath '"' : A_AhkPath '" -Script "' A_ScriptFullPath '"'), A_ScriptDir, "Hide"
        ExitApp
    }
    return false
}

UpdateNow() {
    if FileExist(A_ScriptDir "\.dev") {
        Notify("This is a test folder (it has a .dev file): not updated", "bad")
        return
    }
    try ReleaseKeys()
    try SaveConfig()
    if StartUpdater(true) = false
        Notify("Couldn't start the updater (PowerShell). Close the macro and run Update.bat", "bad")
}

VerOf(t) => RegExMatch(t, "\d+\.\d+\.\d+", &m) ? m[0] : ""

VerNewer(a, b) {
    if a = "" || b = ""
        return false
    pa := StrSplit(a, "."), pb := StrSplit(b, ".")
    loop 3
        if Integer(pa[A_Index]) != Integer(pb[A_Index])
            return Integer(pa[A_Index]) > Integer(pb[A_Index])
    return false
}
