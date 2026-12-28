global tokenState := "check", tokenBusy := false
global TOKEN_REPO := "jhgczwr/MacroPublic", TOKEN_SAVED := A_ScriptDir "\Settings\token.txt"

TokenBoot() {
    saved := ""
    try saved := TokenClean(FileRead(TOKEN_SAVED))
    if TokenMatch(saved, &got) || !got && saved != ""
        return TokenSet("ok")
    TokenSet(!got ? "offline" : saved != "" ? "changed" : "ask")
}

TokenSet(state) {
    global tokenState := state
    UI("token", state)
}

TokenOk() {
    if tokenState = "ok"
        return true
    Notify("Enter the token first. You get it in the Discord", "bad")
    return false
}

TokenAllowed(cmd) => tokenState = "ok" || IndexOf(["ready", "splash", "splashGone", "splashShown", "splashDiag", "jsError", "spots", "fix", "update", "restart", "drag", "min", "close", "start", "discord", "tokenTry"], cmd) > 0

TokenTry(text) {
    global tokenBusy
    if tokenBusy || tokenState = "ok"
        return
    tokenBusy := true
    try {
        TokenSet("busy")
        h := TokenHash(text)
        if h = ""
            return TokenSet("wrong")
        if !TokenMatch(h, &got)
            return TokenSet(got ? "wrong" : "offline")
        try {
            DirCreate A_ScriptDir "\Settings"
            FileOpen(TOKEN_SAVED, "w").Write(h)
        }
        TokenSet("ok")
        AddLog("Token accepted")
    } catch as err {
        TokenSet("offline")
        AddLog("Couldn't check the token: " err.Message)
    } finally
        tokenBusy := false
}

TokenMatch(h, &got) {
    got := false
    loop 2 {
        want := TokenFrom(A_Index)
        if want = ""
            continue
        got := true
        if want = "off" || want = h
            return true
    }
    return false
}

TokenFrom(i) {
    url := i = 1 ? "https://raw.githubusercontent.com/" TOKEN_REPO "/main/token.txt" : "https://api.github.com/repos/" TOKEN_REPO "/contents/token.txt?ref=main"
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(2500, 2500, 2500, 2500)
        req.Open("GET", url, true)
        req.SetRequestHeader("User-Agent", "Fatcobo")
        if i = 2
            req.SetRequestHeader("Accept", "application/vnd.github.raw")
        req.Send()
        end := A_TickCount + 4000
        while !UpdateAnswered(req) {
            if A_TickCount > end {
                try req.Abort()
                return ""
            }
            Sleep 25
        }
        if req.Status = 200
            return TokenClean(req.ResponseText)
        if req.Status = 404
            return TokenClean(FileRead(A_ScriptDir "\token.txt"))
    }
    return ""
}

TokenClean(t) {
    t := StrLower(Trim(t, " `t`r`n"))
    return t = "off" || RegExMatch(t, "^[0-9a-f]{64}$") ? t : ""
}

TokenHash(text) {
    text := StrUpper(RegExReplace(text, "[^A-Za-z0-9]"))
    if StrLen(text) < 4
        return ""
    text := "fatcobo-public:" text, n := StrLen(text)
    data := Buffer(n + 1), out := Buffer(32), alg := 0
    StrPut(text, data, "UTF-8")
    if DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &alg, "Str", "SHA256", "Ptr", 0, "UInt", 0, "UInt")
        throw Error("Windows couldn't start SHA256")
    bad := DllCall("bcrypt\BCryptHash", "Ptr", alg, "Ptr", 0, "UInt", 0, "Ptr", data, "UInt", n, "Ptr", out, "UInt", 32, "UInt")
    DllCall("bcrypt\BCryptCloseAlgorithmProvider", "Ptr", alg, "UInt", 0)
    if bad
        throw Error("Windows couldn't make the hash")
    h := ""
    loop 32
        h .= Format("{:02x}", NumGet(out, A_Index - 1, "UChar"))
    return h
}
