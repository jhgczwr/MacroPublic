#Requires AutoHotkey v2.0
#SingleInstance Force
SetWorkingDir A_ScriptDir
SendMode "Event"
global splashDiagT0 := UnixMs()
SplashDiagStart()

#Include %A_ScriptDir%\Lib\Patterns.ahk
#Include %A_ScriptDir%\Lib\Engine.ahk
#Include %A_ScriptDir%\Lib\Story.ahk
#Include %A_ScriptDir%\Lib\Infinite.ahk
#Include %A_ScriptDir%\Lib\Challenge.ahk
#Include %A_ScriptDir%\Lib\Portal.ahk
#Include %A_ScriptDir%\Lib\MistyTower.ahk
#Include %A_ScriptDir%\Lib\Nightmare.ahk
#Include %A_ScriptDir%\Lib\NewDungeons.ahk
#Include %A_ScriptDir%\Lib\Order.ahk
#Include %A_ScriptDir%\Lib\Party.ahk
#Include %A_ScriptDir%\Lib\Singleton.ahk
#Include %A_ScriptDir%\Lib\MultiAcc.ahk
#Include %A_ScriptDir%\Lib\MultiFarm.ahk
#Include %A_ScriptDir%\Lib\DebugRec.ahk
#Include %A_ScriptDir%\Lib\PauseCard.ahk
#Include %A_ScriptDir%\Lib\SpotMap.ahk
#Include %A_ScriptDir%\Lib\ChestRead.ahk
#Include %A_ScriptDir%\Lib\AutoUpdate.ahk
#Include %A_ScriptDir%\Lib\Token.ahk

global APP_VER := AppVersion()

AppVersion() {
    try {
        if RegExMatch(FileRead(A_ScriptDir "\version.txt"), "\d+\.\d+\.\d+", &vm)
            return vm[0] " Classic"
    }
    return "3.0 Classic"
}
global cfgFile := A_ScriptDir "\Settings\config.ini"
global ovrFile := A_ScriptDir "\Settings\patterns.ini"
global logFile := A_ScriptDir "\Logs\log.txt"
DirCreate A_ScriptDir "\Settings"
DirCreate A_ScriptDir "\Logs"

global CURSES := ["Flying", "Wind", "Money", "Health", "Exploding", "Shielding", "Regen"]
global ELEMENTS := ["Fire", "Aqua", "Storm", "Air", "Rose", "Dark", "Light"]
global ROOM_KEYS := ["Rare_Chest", "Chest", "Hoard", "Shop", "Shrine", "Boss", "None"]
global ROOM_NAMES := ["Rare chest", "Chest", "Hoard", "Shop", "Shrine", "Boss", "(nothing)"]
global RETRIES := ["Few (quick)", "Normal", "Many", "Max (keeps trying)"]
global UP_NAMES := ["no upgrades", "upgrade each 1 time", "upgrade each 2 times", "upgrade each 3 times",
    "upgrade each 4 times", "upgrade each 5 times", "upgrade each 6 times", "upgrade each 7 times",
    "upgrade each 8 times", "upgrade each 9 times", "upgrade each 10 times", "upgrade each to max", "auto upgrade (the game's Auto)"]
global UP_VALUES := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, -1, -2]
global PATTERNS := ["Spiral", "Circle", "Grid", "Random", "Line"]
global TOLS := ["Strict (exact match)", "Normal (5% off is fine)", "Loose (10% off is fine)"]
global SPEEDS := ["Super fast (1s)", "Fast (1.5s)", "Normal (2s)", "Slow (2.5s)", "Very slow (3s)", "Toaster (4s)", "Potato (5s)", "Lightning (0.5s)"]

global cfg := DefaultConfig()
LoadConfig()
LoadShippedWalks()
LoadOverrides()

global GUI_W := 1423, GUI_H := 640
global WIDE := 0, wideWant := 0, wideShift := 0
global HOLE := [3, 33, 800, 630]
global guiH := GUI_H
global savePending := false
global wvc := 0, wv := 0, uiReady := false, uiQueue := [], logBuf := []
global splashGui := 0, splashBar := 0, splashTrack := [0, 0], splashT := 0, splashAlpha := 0, splashGoal := 255
global runState := "idle", robloxShown := -1, stepNow := ""
global splashUp := true, bootChecked := false, bootNote := ["check", ""]
global importCfg := 0
global stillGui := 0, stillPic := 0, stillGo := false
global SPLASH_LOOK := SplashLook()
global SPLASH_STILL := A_ScriptDir "\UI\img\splash_still" SPLASH_LOOK.add ".png"
global SPLASH_HOP := A_ScriptDir "\UI\img\splash_hop"
global hopFrames := [], hopPic := 0, hopE := 0, hopK := -1, hopN := 0, hopP := 1100, hopTimed := false
global hopTicks := 0, hopSwaps := 0, hopLastTick := 0, hopMaxGap := 0
global WV_HOST := "fatcobo.example"

if !A_IsCompiled && FileExist(A_ScriptDir "\Images\ui\m.ico")
    try TraySetIcon(A_ScriptDir "\Images\ui\m.ico")
global MG := Gui("+AlwaysOnTop -Caption -DPIScale", "Fatcobo")
MG.BackColor := SPLASH_LOOK.bg
MG.MarginX := 0, MG.MarginY := 0
MG.OnEvent("Close", (*) => (MultiLeave(), SaveConfig(), ExitApp()))
if FileExist(SPLASH_STILL)
    try stillPic := MG.AddPicture("x0 y0 w" GUI_W " h" GUI_H, SPLASH_STILL)
MG.Show("w" GUI_W " h" GUI_H)
SplashDiag("MG.Show done, still picture: " (stillPic ? "yes" : "no"))
SplashCover()

if !StartWebView() {
    SplashUncover()
    global splashUp := false
    SplashStart()
    AutoUpdate("jhgczwr/MacroPublic", "version.txt")
    SplashClose(), MG.Hide()
    MsgBox "This window needs Microsoft Edge WebView2, which didn't start.`nInstall the WebView2 Runtime from Microsoft and try again.", "Fatcobo", "Icon!"
    ExitApp
}
SetTimer SplashGiveUp, -20000
SplashDiag("AutoUpdate start")
AutoUpdate("jhgczwr/MacroPublic", "version.txt")
SplashDiag("AutoUpdate end")
TokenBoot()
SplashDiag("token: " tokenState)
global bootChecked := true
SplashEndIfReady()

OnExit((*) => (savePending ? SaveConfig() : 0, ReleaseKeys()))

OnError(UnhandledError)
UnhandledError(err, mode) {
    static lastKey := "", lastAt := 0
    if err is MacroStop
        return 1
    if InStr(err.File, "OCR.ahk") && InStr(err.Message, "not registered") {
        try OcrMissing(err)
        return mode = "Return" ? -1 : 1
    }
    key := err.Message "|" err.Line
    if key = lastKey && A_TickCount - lastAt < 60000
        return mode = "Return" ? -1 : 1
    lastKey := key, lastAt := A_TickCount
    try AddLog("Error: " err.Message " (line " err.Line "), skipped. If it keeps happening, send Logs\log.txt in Discord")
    return mode = "Return" ? -1 : 1
}
OnMessage(0x0232, GuiMoved)
OnMessage(0x0216, MultiMoved)
OnMessage(0x0232, MultiMoved)
MultiTick()
SetTimer MultiTick, 500
SetTimer MultiRam, 2000
SetTimer CheckRoblox, 1500
CheckRoblox()
if WinExist(RBX)
    FixWindow()
try {
    newBat := A_ScriptDir "\Lib\Update.bat.new", oldBat := A_ScriptDir "\Update.bat"
    if FileExist(newBat) && (!FileExist(oldBat) || FileRead(newBat) !== FileRead(oldBat))
        FileCopy newBat, oldBat, true
}
AddLog("Ready. Press F2 to start.")
AddLog("Game settings needed: 'Show Upgrade UI on left' ON, and the upgrade menu must pop up when you place a unit (setting 'Disable Auto-Open Upgrade UI').")
if !WinExist(RBX)
    AddLog("Open Roblox, then press F1 to snap it in.")
if A_ScreenDPI != 96
    AddLog("Windows display scale isn't 100%. Detection may miss.")
SetTimer WatchFiles, 2000

F1::FixWindowNow()
F2::StartMacro()
F3::StopMacro()
#MaxThreadsPerHotkey 2
F4::TogglePause()
#MaxThreadsPerHotkey 1
F5::RestartMacro()
F8::ShotNow()
F9::UpdateNow()

ShotNow() {
    if !WinExist(RBX) {
        Notify("Roblox isn't open", "bad")
        return
    }
    SpotViewSet(false)
    try {
        DirCreate A_ScriptDir "\Logs"
        WinGetPos &wx, &wy, &ww, &wh, RBX
        file := "shot_" FormatTime(, "yyyyMMdd_HHmmss") "_" Mod(A_TickCount, 1000) ".bmp"
        FindText().SavePic(A_ScriptDir "\Logs\" file, wx, wy, wx + ww - 1, wy + wh - 1, 1)
        AddLog("F8: saved Logs\" file)
        Notify("Screenshot saved (Logs\" file ")", "good")
    } catch as err
        Notify("Couldn't save the screenshot: " err.Message, "bad")
}

StartWebView() {
    global wvc, wv
    try {
        EnvSet "WEBVIEW2_DEFAULT_BACKGROUND_COLOR", "FF" SPLASH_LOOK.bg
        dataDir := EnvGet("LOCALAPPDATA") "\Fatcobo\WebView2"
        if !DirExist(dataDir)
            loop files EnvGet("LOCALAPPDATA") "\*Dungeon Macro Classic", "D"
                if DirExist(A_LoopFileFullPath "\WebView2")
                    try DirCopy A_LoopFileFullPath "\WebView2", dataDir, 1
        DirCreate dataDir
        SplashDiag("before CreateControllerAsync")
        wvc := WebView2.CreateControllerAsync(MG.Hwnd, 0, dataDir).await2(20000)
        SplashDiag("after CreateControllerAsync")
        bgN := Integer("0x" SPLASH_LOOK.bg)
        try wvc.DefaultBackgroundColor := ((bgN & 0xFF) << 24) | ((bgN & 0xFF00) << 8) | ((bgN >> 8) & 0xFF00) | 0xFF
        try wvc.ShouldDetectMonitorScaleChanges := 0
        try wvc.RasterizationScale := 1.0
        wvc.Fill()
        wv := wvc.CoreWebView2
        st := wv.Settings
        try st.AreDevToolsEnabled := FileExist(A_ScriptDir "\Settings\devtools") ? 1 : 0
        try st.AreDefaultContextMenusEnabled := 0
        try st.IsZoomControlEnabled := 0
        try st.IsStatusBarEnabled := 0
        try st.AreBrowserAcceleratorKeysEnabled := 0
        try st.IsPinchZoomEnabled := 0
        try st.IsSwipeNavigationEnabled := 0
        try st.IsGeneralAutofillEnabled := 0
        try st.IsPasswordAutosaveEnabled := 0
        wv.add_WebMessageReceived(OnWebMessage)
        wv.SetVirtualHostNameToFolderMapping(WV_HOST, A_ScriptDir, 1)
        try wv.add_NavigationStarting(DiagNavStarting)
        try wv.add_ContentLoading(DiagContentLoading)
        try wv.add_DOMContentLoaded(DiagDomLoaded)
        try wv.add_NavigationCompleted(DiagNavCompleted)
        try wv.add_ProcessFailed(DiagProcessFailed)
        SplashDiag("before Navigate, flipbook " (hopE ? "running" : "off"))
        wv.Navigate("https://" WV_HOST "/UI/index.html?v=" VerOf(APP_VER) "&bg=" SPLASH_LOOK.bg "&ink=" SPLASH_LOOK.ink (hopE ? "&hop=" hopE : ""))
        return true
    } catch as err {
        try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  WebView2 failed: " err.Message "`n", logFile, "UTF-8")
        return false
    }
}

SplashLook() {
    static looks := Map("Paper", "FFFFFF", "Cream", "F8EFDA", "Newsprint", "DFDBD0", "Fog", "D6DBE2", "Sakura", "FCDFE8", "Mint", "D8EDDF",
        "Lavender", "E4DEF6", "Night", "1B1C22", "Ink", "000000", "Midnight", "131B36", "Plum", "29172E")
    name := cfg["lookTheme"]
    if name = "Custom" {
        name := "Paper"
        if RegExMatch(cfg["lookPaper"], "i)^#([0-9a-f]{6})$", &m) {
            n := Integer("0x" m[1])
            light := 0.2126 * ((n >> 16) / 255) ** 2.2 + 0.7152 * (((n >> 8) & 255) / 255) ** 2.2 + 0.0722 * ((n & 255) / 255) ** 2.2
            if light < 0.17
                name := "Night"
        }
    }
    add := name = "Paper" ? "" : "_" name
    if !looks.Has(name) || !FileExist(A_ScriptDir "\UI\img\splash_still" add ".png")
        name := "Paper", add := ""
    return {add: add, bg: looks[name], ink: IndexOf(["Night", "Ink", "Midnight", "Plum"], name) ? "F5F2EC" : "0C0C0F"}
}

SplashStart() {
    global splashGui, splashBar, splashTrack
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, MG.Hwnd
        splashGui := Gui("-Caption +ToolWindow -DPIScale +Owner" MG.Hwnd)
        splashGui.BackColor := SPLASH_LOOK.bg
        splashGui.MarginX := 0, splashGui.MarginY := 0
        mid := ch // 2
        splashGui.SetFont("s24 w700 c" SPLASH_LOOK.ink, "Segoe UI")
        splashGui.AddText("x0 y" (mid - 52) " w" cw " Center BackgroundTrans", "Fatcobo")
        splashGui.SetFont("s10 w400 c" SPLASH_LOOK.ink, "Segoe UI")
        splashGui.AddText("x0 y" (mid - 6) " w" cw " Center BackgroundTrans", "Public")
        bw := 180, bx := (cw - bw) // 2, by := mid + 30
        splashGui.AddText("x" bx " y" by " w" bw " h3 Background" SPLASH_LOOK.ink)
        splashBar := splashGui.AddText("x" bx " y" by " w54 h3 BackgroundFF5D8F")
        splashGui.Show("x" cx " y" cy " w" cw " h" ch " Hide")
        WinSetTransparent 0, splashGui.Hwnd
        splashGui.Show("NA")
        splashTrack := [bx, bw]
    } catch {
        splashGui := 0, splashBar := 0
        return
    }
    SetTimer SplashTick, 16
    SplashFade(255)
    SetTimer SplashStop, -20000
}

SplashTick() {
    global splashT
    if !splashBar
        return SetTimer(SplashTick, 0)
    splashT += 0.016
    t := (1 - Cos(splashT * 2.4)) / 2
    try splashBar.Move(splashTrack[1] + Round(t * (splashTrack[2] - 54)))
}

SplashFade(target) {
    global splashGoal := target
    SetTimer SplashStep, 15
}

SplashStep() {
    global splashAlpha
    if !splashGui
        return SetTimer(SplashStep, 0)
    splashAlpha += splashGoal > splashAlpha ? Min(12, splashGoal - splashAlpha) : -Min(12, splashAlpha - splashGoal)
    try WinSetTransparent splashAlpha, splashGui.Hwnd
    if splashAlpha = splashGoal {
        SetTimer SplashStep, 0
        if splashGoal = 0
            SplashClose()
    }
}

SplashStop() {
    if splashGui
        SplashFade(0)
}

SplashClose() {
    global splashGui, splashBar
    SetTimer SplashTick, 0
    try splashGui.Destroy()
    splashGui := 0, splashBar := 0
}

SplashCover() {
    global stillGui
    if !stillPic
        return
    try {
        MG.GetPos(&gx, &gy)
        stillGui := Gui("-Caption +ToolWindow -DPIScale +Owner" MG.Hwnd " +E0x08000020")
        stillGui.BackColor := SPLASH_LOOK.bg
        stillGui.MarginX := 0, stillGui.MarginY := 0
        stillGui.AddPicture("x0 y0 w" GUI_W " h" GUI_H " +0x4000000", SPLASH_STILL)
        stillGui.Show("x" gx " y" gy " w" GUI_W " h" GUI_H " Hide")
        WinSetTransparent 254, stillGui.Hwnd
        stillGui.Show("NA")
        SplashDiag("cover shown")
    } catch {
        try stillGui.Destroy()
        stillGui := 0
    }
    HopStart()
}

HopStart() {
    global hopFrames, hopPic, hopE, hopK, hopN, hopP, hopTimed, hopTicks, hopSwaps, hopLastTick, hopMaxGap
    if !stillGui || hopPic
        return
    t0 := A_TickCount, sheet := 0, sdc := 0, src := 0, dst := 0, oldS := 0
    try {
        ini := SPLASH_HOP ".ini", png := SPLASH_HOP SPLASH_LOOK.add ".png"
        if !FileExist(ini) || !FileExist(png)
            throw Error("no flipbook files")
        x := Integer(IniRead(ini, "hop", "x")), y := Integer(IniRead(ini, "hop", "y"))
        w := Integer(IniRead(ini, "hop", "w")), h := Integer(IniRead(ini, "hop", "h"))
        n := Integer(IniRead(ini, "hop", "n")), p := Integer(IniRead(ini, "hop", "period"))
        if x < 0 || y < 0 || w < 1 || h < 1 || x + w > GUI_W || y + h > GUI_H || n < 2 || n > 200 || p < 100
            throw ValueError("bad [hop] in splash_hop.ini")
        sheet := LoadPicture(png)
        if !sheet
            throw Error("splash_hop.png didn't load")
        bm := Buffer(A_PtrSize = 8 ? 32 : 24, 0)
        DllCall("GetObject", "ptr", sheet, "int", bm.Size, "ptr", bm)
        if NumGet(bm, 4, "int") != w || Abs(NumGet(bm, 8, "int")) != n * h
            throw ValueError("splash_hop.png isn't " w " x " n * h)
        sdc := DllCall("GetDC", "ptr", 0, "ptr")
        src := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr"), dst := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr")
        oldS := DllCall("SelectObject", "ptr", src, "ptr", sheet, "ptr")
        bi := Buffer(44, 0)
        NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 24, bi)
        loop n {
            hb := DllCall("CreateDIBSection", "ptr", sdc, "ptr", bi, "uint", 0, "ptr*", 0, "ptr", 0, "uint", 0, "ptr")
            if !hb
                throw Error("no memory for the flipbook")
            hopFrames.Push(hb)
            o := DllCall("SelectObject", "ptr", dst, "ptr", hb, "ptr")
            DllCall("BitBlt", "ptr", dst, "int", 0, "int", 0, "int", w, "int", h, "ptr", src, "int", 0, "int", (A_Index - 1) * h, "uint", 0x00CC0020)
            DllCall("SelectObject", "ptr", dst, "ptr", o)
        }
        hopPic := stillGui.AddPicture("x" x " y" y " w" w " h" h " 0xE +0x4000000")
        old := DllCall("SendMessage", "ptr", hopPic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", hopFrames[1], "ptr")
        if old && !HopOurs(old)
            DllCall("DeleteObject", "ptr", old)
        DllCall("SetWindowPos", "ptr", hopPic.Hwnd, "ptr", 0, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
        if !hopTimed
            hopTimed := !DllCall("winmm\timeBeginPeriod", "uint", 1)
        hopN := n, hopP := p, hopK := 0, hopTicks := 0, hopSwaps := 0, hopLastTick := 0, hopMaxGap := 0
        hopE := UnixMs()
        SetTimer HopTick, 15
        SplashDiag("flipbook: " n " frames of " w "x" h " loaded in " (A_TickCount - t0) " ms, hopE " hopE)
    } catch as err {
        SplashDiag("flipbook off: " err.Message)
        HopStop()
    } finally {
        if oldS
            DllCall("SelectObject", "ptr", src, "ptr", oldS)
        if src
            DllCall("DeleteDC", "ptr", src)
        if dst
            DllCall("DeleteDC", "ptr", dst)
        if sdc
            DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
        if sheet
            DllCall("DeleteObject", "ptr", sheet)
    }
}

HopTick() {
    global hopK, hopTicks, hopSwaps, hopLastTick, hopMaxGap
    if !hopPic || !hopFrames.Length
        return SetTimer(HopTick, 0)
    t := UnixMs()
    if hopLastTick
        hopMaxGap := Max(hopMaxGap, t - hopLastTick)
    hopLastTick := t, hopTicks++
    k := HopFrame(t - hopE)
    if k = hopK
        return
    hopK := k
    try {
        old := DllCall("SendMessage", "ptr", hopPic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", hopFrames[k + 1], "ptr")
        if old && !HopOurs(old)
            DllCall("DeleteObject", "ptr", old)
        hopSwaps++
    }
}

HopStop() {
    global hopFrames, hopPic, hopE, hopK, hopN, hopP, hopTimed
    SetTimer HopTick, 0
    if hopTimed
        DllCall("winmm\timeEndPeriod", "uint", 1)
    hopTimed := false
    if hopPic && stillGui {
        try {
            old := DllCall("SendMessage", "ptr", hopPic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", 0, "ptr")
            if old && !HopOurs(old)
                DllCall("DeleteObject", "ptr", old)
            hopPic.Visible := false
        }
    }
    for hb in hopFrames
        DllCall("DeleteObject", "ptr", hb)
    hopFrames := [], hopPic := 0, hopE := 0, hopK := -1, hopN := 0, hopP := 1100
}

HopOurs(hb) {
    for f in hopFrames
        if f = hb
            return true
    return false
}

HopFrame(ms) => Mod(Round(Mod(Mod(ms, hopP) + hopP, hopP) * hopN / hopP), hopN)

HopUncoverWait(phase) {
    if phase < 0
        return 0
    phase := Mod(phase, 1100)
    if (phase >= 330 && phase <= 470) || phase >= 1030 || phase <= 40
        return 0
    return Min(600, Round((phase < 330 ? 330 : 1030) - phase))
}

UnixMs() {
    DllCall("GetSystemTimePreciseAsFileTime", "int64*", &ft := 0)
    return (ft - 116444736000000000) // 10000
}

SplashDiagStart() {
    try DirCreate(A_ScriptDir "\Logs")
    try FileOpen(A_ScriptDir "\Logs\splash_debug.txt", "w", "UTF-8").Write("=== splash diag " FormatTime(, "yyyy-MM-dd HH:mm:ss") "  Windows " A_OSVersion "  AHK " A_AhkVersion "`n")
}
SplashDiag(text) {
    try t := UnixMs(), FileAppend(t "  +" (t - splashDiagT0) "  " text "`n", A_ScriptDir "\Logs\splash_debug.txt", "UTF-8")
}
DiagNavStarting(sender, args) {
    try SplashDiag("NavigationStarting " args.Uri)
}
DiagContentLoading(sender, args) => SplashDiag("ContentLoading")
DiagDomLoaded(sender, args) => SplashDiag("DOMContentLoaded")
DiagNavCompleted(sender, args) {
    try SplashDiag("NavigationCompleted IsSuccess " args.IsSuccess " WebErrorStatus " args.WebErrorStatus)
}
DiagProcessFailed(sender, args) {
    try SplashDiag("ProcessFailed kind " args.ProcessFailedKind)
}

SplashUncover() {
    global stillGui, stillPic, stillGo
    SetTimer SplashUncover, 0
    if stillGui || hopE
        SplashDiag("SplashUncover at phase " (hopE ? Mod(UnixMs() - hopE, hopP) : "-") ", flipbook ticks " hopTicks ", frames swapped " hopSwaps ", longest tick gap " hopMaxGap " ms")
    try stillGui.Destroy()
    stillGui := 0
    HopStop()
    try stillPic.Visible := false
    stillPic := 0
    if stillGo || !wv
        return
    stillGo := true
    try wv.ExecuteScriptAsync("window.splash&&splash.go()")
}

SplashNote(state, ver := "") {
    global bootNote := [state, ver]
    SplashPush()
    if state = "found"
        Sleep 700
}

SplashPush() {
    if wv
        try wv.ExecuteScriptAsync("window.splash&&splash.note(" ToJson(bootNote[1]) "," ToJson(bootNote[2]) ")")
}

SplashEndIfReady() {
    if uiReady && bootChecked && wv
        try wv.ExecuteScriptAsync("window.splash&&splash.end()")
}

SplashGiveUp() {
    if wv
        try wv.ExecuteScriptAsync("window.splash&&splash.end(1)")
    SplashGone()
}

SplashGone() {
    global splashUp
    SplashUncover()
    if !splashUp
        return
    splashUp := false
    SetTimer SplashGiveUp, 0
    StripApply()
    if wideWant
        WideApply()
    CheckRoblox()
}

UI(fn, args*) {
    js := "ui." fn "("
    for i, a in args
        js .= (i > 1 ? "," : "") ToJson(a)
    js .= ")"
    if !uiReady {
        uiQueue.Push(js)
        return
    }
    try wv.ExecuteScriptAsync(js)
}

ToJson(v) {
    if IsObject(v) {
        out := ""
        if v is Array {
            for x in v
                out .= (out = "" ? "" : ",") ToJson(x)
            return "[" out "]"
        }
        if v is Map {
            for k, x in v
                out .= (out = "" ? "" : ",") ToJson(String(k)) ":" ToJson(x)
        } else {
            for k, x in v.OwnProps()
                out .= (out = "" ? "" : ",") ToJson(String(k)) ":" ToJson(x)
        }
        return "{" out "}"
    }
    if v is Number
        return String(v)
    v := StrReplace(v, "\", "\\"), v := StrReplace(v, '"', '\"')
    v := StrReplace(v, "`n", "\n"), v := StrReplace(v, "`r", "\r"), v := StrReplace(v, "`t", "\t")
    v := StrReplace(v, Chr(0x2028), " "), v := StrReplace(v, Chr(0x2029), " ")
    return '"' v '"'
}

OnWebMessage(sender, args) {
    try msg := args.TryGetWebMessageAsString()
    catch
        return
    if RegExMatch(msg, '^\{"cmd":"(splash(?!Diag)\w*|ready)"', &dm)
        SplashDiag("web message " dm[1])
    if RegExMatch(msg, '^\{"cmd":"(start|spotPick|recordWalk|pickWalk|testWalk|dbg)"')
        SetTimer HandleMessage.Bind(msg), -1
    else
        HandleMessage(msg)
}

HandleMessage(msg) {
    try m := JSON.parse(msg)
    catch
        return
    if !(m is Map)
        return
    if !TokenAllowed(m.Get("cmd", ""))
        return
    mp := m.Get("map", "")
    if multiRunning && multiAlts.Count && (m.Get("cmd", "") = "order" || m.Get("cmd", "") = "set" && m.Get("key", "") = "mode") {
        Notify("Stop the macro first: it's farming with several accounts", "bad")
        return
    }
    if multiRunning && multiAlts.Count && IndexOf(["slot", "build", "team", "teamAdd", "teamDel", "teamSet", "multiTeam"], m.Get("cmd", "")) {
        Notify("Stop the macro first: it's farming with all accounts", "bad")
        return
    }
    switch m.Get("cmd", "") {
        case "ready": PageReady()
        case "splash": SplashPush()
        case "splashGone": SplashGone()
        case "splashShown":
            wait := hopE ? HopUncoverWait(Mod(UnixMs() + 40 - hopE, hopP)) : 0
            SplashDiag("splashShown: uncover in " (40 + wait) " ms")
            SetTimer SplashUncover, -(40 + wait)
        case "splashDiag": SplashDiag("page " msg)
        case "set":
            SetCfg(m.Get("key", ""), m.Get("value", ""))
            if IndexOf(["mode", "icHard"], m.Get("key", ""))
                UpdateMapLabel(), UpdateStats()
        case "order":
            SetOrder(m.Get("list", []), ["Dungeon", "NewDungeons", "Legend", "Infinite", "Raid", "Infinity Castle", "Fool's Hunt", "Portal", "Misty Tower", "Nightmare"])
            UI("refresh", UiState())
        case "slot":
            i := m.Get("i", 0), prop := m.Get("prop", "")
            if IsInteger(i) && i >= 1 && i <= 6 && IndexOf(["on", "count", "prio", "up", "limit", "hill", "farm"], prop) && IsInteger(m.Get("value", "")) {
                cfg["slots"][i].%prop% := prop = "count" ? ClampInt(m["value"], 1, MaxCount(), 1) : Integer(m["value"])
                SaveSoon()
            }
        case "route":
            i := m.Get("i", 0), key := m.Get("key", "")
            if IsInteger(i) && i >= 1 && i <= cfg["route"].Length && IndexOf(ROOM_KEYS, key)
                cfg["route"][i] := key, SaveConfig()
        case "curses":
            list := m.Get("list", [])
            ok := list is Array && list.Length = CURSES.Length
            if ok
                for c in CURSES
                    ok := ok && IndexOf(list, c)
            if ok {
                cfg["curseRank"] := []
                for c in list
                    cfg["curseRank"].Push(c)
                SaveConfig()
            }
        case "deny":
            name := m.Get("name", "")
            if cfg["denyShrine"].Has(name)
                cfg["denyShrine"][name] := m.Get("value", 0) ? 1 : 0, SaveConfig()
        case "build": SetBuild(m.Get("steps", []))
        case "shopRank":
            list := m.Get("list", [])
            ok := list is Array && list.Length = SHOP_ITEMS().Length
            if ok
                for v in SHOP_ITEMS()
                    ok := ok && IndexOf(list, v)
            if ok {
                cfg["shopRank"] := []
                for v in list
                    cfg["shopRank"].Push(v)
                SaveConfig()
            }
        case "shopOff":
            name := m.Get("name", "")
            if IndexOf(SHOP_ITEMS(), name)
                cfg["shopOff"][name] := m.Get("value", 0) ? 1 : 0, SaveConfig()
        case "foolCards":
            list := m.Get("list", [])
            ok := list is Array && list.Length = FOOL_CARDS().Length
            if ok
                for v in FOOL_CARDS()
                    ok := ok && IndexOf(list, v)
            if ok {
                cfg["foolCards"] := []
                for v in list
                    cfg["foolCards"].Push(v)
                SaveConfig()
            }
        case "team": UseTeam(IsInteger(v := m.Get("i", 1)) ? Integer(v) : 1)
        case "teamAdd": AddTeam()
        case "teamDel": DelTeam(IsInteger(v := m.Get("i", 0)) ? Integer(v) : 0)
        case "teamSet": SetTeam(IsInteger(v := m.Get("i", 0)) ? Integer(v) : 0, m.Get("key", ""), m.Get("value", ""))
        case "jsError": AddLog("The window had a problem drawing part of a page (" SubStr(m.Get("msg", ""), 1, 120) "). Send this line in Discord")
        case "spots": SendSpots(mp)
        case "spotPick": SpotPick(mp)
        case "spotEdit": SpotEdit(mp, m.Get("i", 0), m.Get("a", ""))
        case "spotMove": SpotMove(mp, m.Get("from", 0), m.Get("to", 0))
        case "spotClear": SpotClear(mp)
        case "spotAdd": SpotAdd(mp, m.Get("x", ""), m.Get("y", ""))
        case "spotSet": SpotSet(mp, m.Get("i", 0), m.Get("x", ""), m.Get("y", ""))
        case "spotBox": SpotBox(mp, m.Get("i", 0), m.Get("x", ""), m.Get("y", ""), m.Get("x2", ""), m.Get("y2", ""))
        case "spotView": SpotViewSet(m.Get("on", 0))
        case "spotDetect": SpotDetect(m.Get("fresh", 0))
        case "shotClear": SpotShotClear(mp)
        case "recordPlace": RecordPlacement(mp)
        case "recordWalk": RecordWalk(mp)
        case "pickWalk": PickWalk(mp)
        case "testWalk": TestWalk(mp)
        case "clearWalk": ClearWalk(mp)
        case "dbg": CamTestRun(m.Get("what", ""), m.Get("steps", []), m.Get("gap", 0), m.Get("item", ""))
        case "start": StartMacro()
        case "stop": StopMacro()
        case "pause": TogglePause()
        case "fix": FixWindowNow()
        case "update": UpdateNow()
        case "restart": SetTimer(RestartMacro, -10)
        case "testHook": TestWebhook()
        case "testChestHook": TestChestHook()
        case "partyCheck": PartyCheckWindows()
        case "singleton": CloseSingletonNow()
        case "multiLeech": MultiLeechSet(m.Get("n", 0), m.Get("on", 0))
        case "multiMain": SetTimer(MultiChoose.Bind(m.Get("id", 0)), -1)
        case "multiOrder": SetTimer(MultiReorder.Bind(m.Get("ids", 0)), -1)
        case "multiTeam": MultiPickSet(m.Get("n", 0), m.Get("i", 0))
        case "openFolder": Run A_ScriptDir
        case "ndWide": SetTimer(WideSet.Bind(m.Get("on", 0)), -1)
        case "ndElemDetect": SetTimer(NdElemDetect, -1)
        case "openNdShots":
            DirCreate ND_DIR()
            Run ND_DIR()
        case "tokenTry": SetTimer(TokenTry.Bind(SubStr(String(m.Get("text", "")), 1, 100)), -1)
        case "discord": Run "https://discord.gg/rMU5AGkJhR"
        case "openLog": FileExist(logFile) ? Run(logFile) : Notify("No log yet")
        case "shot": SaveShot()
        case "gridShot": GridShot()
        case "importPick": ImportPick()
        case "importDo": ImportDo(m.Get("parts", []))
        case "backup": BackupConfig()
        case "copyText": A_Clipboard := m.Get("text", "")
        case "pasteBuild": UI("pasteBuild", A_Clipboard)
        case "pasteSpots": UI("pasteSpots", A_Clipboard)
        case "drag": DragWindow()
        case "min": MultiMinimize()
        case "close": MultiLeave(), SaveConfig(), ExitApp()
    }
}

PageReady() {
    global uiReady
    SplashDiag("PageReady start")
    uiReady := true
    UI("init", UiState())
    SpotViewSet(false)
    UI("strip", STRIP ? 1 : 0)
    for js in uiQueue
        if InStr(js, "ui.toast(") = 1
            try wv.ExecuteScriptAsync(js)
    uiQueue.Length := 0
    UpdateMapLabel()
    if stepNow != ""
        UI("step", stepNow)
    SplashDiag("PageReady end")
    SplashEndIfReady()
}

UiState() {
    c := Map()
    for k in ScalarKeys()
        c[k] := cfg[k]
    for k in ["route", "curseRank", "denyShrine", "slots", "build", "shopRank", "shopOff", "order"]
        c[k] := cfg[k]
    c["foolCards"] := cfg.Has("foolCards") ? cfg["foolCards"] : FOOL_CARDS()
    return Map("version", APP_VER, "token", tokenState, "maps", MapNames(), "patterns", PATTERNS,
        "roomKeys", ROOM_KEYS, "roomNames", ROOM_NAMES, "curses", CURSES, "speeds", SPEEDS,
        "upNames", UP_NAMES, "upValues", UP_VALUES, "hasRoblox", WinExist(RBX) ? 1 : 0, "maxCount", MaxCount(),
        "run", runState, "stats", StatsMap(), "loot", LootList(), "remnantsAll", AllTimeRemnants(), "pearls", PearlsMap(), "nmLoot", NmLootMap(), "logs", logBuf, "cfg", c,
        "teams", TeamsInfo(), "gridBg", GridBgUrl(), "elements", ELEMENTS, "legendWorlds", LEGEND_WORLDS(), "raidWorlds", RAID_WORLDS(), "infMaps", INF_MAPS())
}

SetCfg(key, value) {
    if !IndexOf(ScalarKeys(), key)
        return
    if cfg[key] is Integer {
        if !IsNumber(value)
            return
        value := Integer(value)
    } else
        value := String(value)
    if key = "keyboard" && !IndexOf(["Auto", "QWERTY", "AZERTY", "QWERTZ", "Non-Latin"], value)
        return
    if key = "mode" && !IndexOf(["Dungeon", "NewDungeons", "Legend", "Infinite", "Raid", "Infinity Castle", "Fool's Hunt", "Portal", "Misty Tower", "Nightmare"], value)
        return
    if key = "dmgType" && !IndexOf(["Magic", "Physical", "Both"], value)
        return
    if key = "ndShopMin" || key = "shopMinCoins" || key = "hoardMaxCoins"
        value := ClampInt(value, 0, 99999, 0)
    if key = "placeBox"
        value := PlaceBoxText(value)
    if key = "placeCut"
        value := PlaceCutText(value)
    if key = "farmSpot"
        value := FarmSpotText(value)
    if key = "farmBox"
        value := FarmBoxText(value)
    if key = "placeBoxSaves"
        value := PlaceBoxSaves(value)
    if key = "nmPathBox"
        value := NmPathBoxText(value)
    if key = "nmPathCut"
        value := NmPathCutText(value)
    if key = "nmSpots"
        value := NmSpotsText(value)
    if key = "multiView"
        value := ClampInt(value, 0, 2, 0)
    if key = "multiAreas" || key = "multiSpots"
        value := RegExReplace(value, "[\r\n]")
    if key = "nmSpotSaves"
        value := NmSpotSaves(value)
    if key = "camFineTol"
        value := ClampInt(value, 0, 30, 5)
    if key = "nmWalkMs"
        value := ClampInt(value, 0, 10000, 0)
    if key = "mtWalkMs"
        value := ClampInt(value, 500, 10000, 2500)
    if key = "camClickX"
        value := ClampInt(value, 10, 805, 300)
    if key = "camClickY" || key = "camDragY"
        value := ClampInt(value, 40, 627, key = "camClickY" ? 300 : 400)
    if key = "lookAheadIgnore"
        value := IgnoreList(value)
    if key = "infMap" && !IndexOf(INF_MAPS(), value)
        return
    if key = "infStopWave"
        value := ClampInt(value, 0, 999, 0)
    if key = "portalTier"
        value := ClampInt(value, 1, PORTAL_MAX_TIER, 1)
    if key = "ndRooms"
        value := NdRoomsText(value)
    if key = "ndRunPick"
        value := ClampInt(value, 0, 2, 0)
    if key = "ndKeyMin"
        value := ClampInt(value, 1, 20, 1)
    if key = "ndKeyRooms"
        value := NdKeyRoomsText(value)
    if key = "ndVault"
        value := NdVaultText(value)
    if key = "ndShop"
        value := NdShopText(value)
    if key = "ndCurseReject" || key = "ndCurseAvoid" || key = "ndHave"
        value := NdCurseText(value)
    if key = "ndSummonSlots" || key = "ndIsoSlots"
        value := NdSummonText(value)
    if key = "ndSlotElems"
        value := NdElemText(value)
    if key = "ndItemsOff"
        value := NdItemsText(value)
    if key = "portalName"
        value := SubStr(Trim(value), 1, 40)
    if key = "partyRole" && !IndexOf(["Host", "Member"], value)
        return
    if key = "partyName"
        value := SubStr(Trim(value), 1, 40)
    if key = "partyDir"
        value := SubStr(Trim(value), 1, 200)
    cfg[key] := value
    SaveConfig()
    if key = "lookStrip"
        StripApply(true)
}

StripWidth() => cfg["lookStrip"] && A_ScreenWidth >= 1709 ? 286 : 0

StripApply(tell := false) {
    global STRIP, GUI_W, HOLE, robloxShown
    w := StripWidth()
    if tell && cfg["lookStrip"] && !w
        Notify("Your screen is too small for the bird panel", "bad")
    if w = STRIP
        return
    MG.GetPos(&gx, &gy)
    x := gx + STRIP - w, mid := gx + GUI_W // 2
    loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        if mid >= ml && mid < mr && gy + 15 >= mt && gy + 15 < mb
            x := Max(ml, Min(x, mr - 1423 - w - WIDE))
    }
    Critical "On"
    STRIP := w, GUI_W := 1423 + w + WIDE, HOLE := [w + 3, 33, w + 800, 630]
    DllCall("SetWindowRgn", "Ptr", MG.Hwnd, "Ptr", 0, "Int", 0)
    MG.Move(x, gy, GUI_W, GUI_H)
    Critical "Off"
    try wvc.Fill()
    UI("strip", w ? 1 : 0)
    robloxShown := -1
    DockGui()
    CheckRoblox()
}

WideRoom(on, busy, gx, base, ml, mr, shift, &x) {
    x := gx
    if !on {
        if shift && !busy
            x := Max(ml, Min(gx + shift, mr - base))
        return 0
    }
    add := Min(460, busy ? mr - gx - base : mr - ml - base)
    if add < 300
        return 0
    if !busy
        x := Max(ml, Min(gx, mr - base - add))
    return add
}

WideSet(on) {
    global wideWant := on ? 1 : 0
    if !splashUp
        WideApply()
}

WideApply() {
    global WIDE, GUI_W, wideShift, robloxShown
    if !wideWant = !WIDE {
        UI("wide", WIDE)
        return
    }
    MG.GetPos(&gx, &gy)
    base := 1423 + STRIP, add := 0, x := gx, mid := gx + base // 2
    loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        if mid >= ml && mid < mr && gy + 15 >= mt && gy + 15 < mb
            add := WideRoom(wideWant, running, gx, base, ml, mr, wideShift, &x)
    }
    if add != WIDE {
        wideShift := add ? gx - x : 0
        Critical "On"
        WIDE := add, GUI_W := base + add
        DllCall("SetWindowRgn", "Ptr", MG.Hwnd, "Ptr", 0, "Int", 0)
        MG.Move(x, gy, GUI_W, GUI_H)
        Critical "Off"
        try wvc.Fill()
        robloxShown := -1
        DockGui()
        CheckRoblox()
    }
    UI("wide", WIDE)
}

SetBuild(steps) {
    if !(steps is Array)
        return
    list := []
    for st in steps {
        if !(st is Map)
            continue
        kind := st.Get("kind", ""), slot := st.Get("slot", 0), count := st.Get("count", 1), up := st.Get("up", 0), units := st.Get("units", 0)
        if (kind = "place" || kind = "upgrade") && IsInteger(slot) && IsInteger(count) && IsInteger(up) && !(kind = "upgrade" && up = 0)
            list.Push({kind: kind, slot: ClampInt(slot, 1, 6, 1), count: ClampInt(count, 1, MaxCount(), 1), up: ClampInt(up, -2, 10, 0),
                units: kind = "upgrade" && IsInteger(units) ? ClampInt(units, 0, 20, 0) : 0,
                hill: kind = "place" && st.Get("hill", 0) ? 1 : 0, farm: kind = "place" && st.Get("farm", 0) ? 1 : 0,
                near: kind = "place" && IsInteger(st.Get("near", 0)) ? ClampInt(st.Get("near", 0), 0, 6, 0) : 0,
                nearUnit: kind = "place" && IsInteger(st.Get("nearUnit", 1)) ? ClampInt(st.Get("nearUnit", 1), 1, 20, 1) : 1})
        else if kind = "auto" && IsInteger(slot)
            list.Push(AutoStepOf(slot, count, units, st.Get("manual", 0), st.Get("rep", 0), st.Get("repSecs", 30), st.Get("onSlot", 0), st.Get("onUnit", 1), st.Get("onAcc", 0)))
        else if kind = "prio" && IsInteger(slot)
            list.Push(PrioStepOf(slot, st.Get("prio", count), units))
        else if kind = "wait" && IsInteger(count)
            list.Push({kind: "wait", slot: 1, count: ClampInt(count, 1, 3600, 5), up: 0, units: 0, hill: 0, farm: 0})
        else if kind = "hordes" && IsInteger(count)
            list.Push(HordesStepOf(count))
        else if kind = "charm" && IsInteger(slot)
            list.Push(CharmStepOf(slot, count, st.Get("rep", 0)))
        else if kind = "walls" && IsInteger(count)
            list.Push(WallsStepOf(count, st.Get("rep", 0)))
    }
    cfg["build"] := list
    SaveSoon()
}

DragWindow() {
    PauseCardClose()
    CoordMode "Mouse", "Screen"
    MouseGetPos &mx0, &my0
    MG.GetPos(&gx, &gy)
    carry := []
    try {
        if front := WinExist(RBX) {
            WinGetPos &rx, &ry, , , "ahk_id " front
            if Abs(rx - (gx + STRIP + CAP_X)) <= 1 && Abs(ry - (gy + CAP_Y)) <= 1
                carry.Push(front)
        }
    }
    lastX := mx0, lastY := my0
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        if mx != lastX || my != lastY {
            nx := gx + mx - mx0, ny := gy + my - my0
            MG.Move(nx, ny)
            for h in carry
                DllCall("SetWindowPos", "Ptr", h, "Ptr", 0, "Int", nx + STRIP + CAP_X, "Int", ny + CAP_Y, "Int", 0, "Int", 0, "UInt", 0x4015)
            MultiCarry()
            lastX := mx, lastY := my
        }
        Sleep 10
    }
    if lastX != mx0 || lastY != my0 {
        DockGui()
        MultiReattach()
    }
}

GuiMoved(wParam, lParam, msg, hwnd) {
    if hwnd = MG.Hwnd && WinExist(RBX)
        DockGui()
}

CheckRoblox() {
    global robloxShown, spotHole
    if splashUp
        return
    on := WinExist(RBX) ? 1 : 0, seeThru := on && !spotView ? 1 : 0
    if on = robloxShown && seeThru = spotHole
        return
    robloxShown := on, spotHole := seeThru
    if seeThru {
        rgn := DllCall("CreateRectRgn", "Int", 0, "Int", 0, "Int", GUI_W, "Int", guiH, "Ptr")
        cut := DllCall("CreateRectRgn", "Int", HOLE[1], "Int", HOLE[2], "Int", HOLE[3], "Int", HOLE[4], "Ptr")
        DllCall("CombineRgn", "Ptr", rgn, "Ptr", rgn, "Ptr", cut, "Int", 4)
        DllCall("DeleteObject", "Ptr", cut)
        DllCall("SetWindowRgn", "Ptr", MG.Hwnd, "Ptr", rgn, "Int", 1)
    } else
        DllCall("SetWindowRgn", "Ptr", MG.Hwnd, "Ptr", 0, "Int", 1)
    UI("roblox", on)
}

WatchFiles() {
    static stamps := ""
    now := ""
    for f in [A_ScriptFullPath, A_ScriptDir "\Lib\Engine.ahk"]
        try now .= FileGetTime(f) "|"
    pageStamp := ""
    loop files A_ScriptDir "\UI\*.*"
        pageStamp .= A_LoopFileTimeModified "|"
    if stamps = "" {
        stamps := now "#" pageStamp
        return
    }
    if stamps = now "#" pageStamp || running || manualRun
        return
    old := StrSplit(stamps, "#")[1]
    stamps := now "#" pageStamp
    if old != now {
        SaveConfig()
        Reload
    }
    global uiReady
    uiReady := false
    try wv.Reload()
}

AddLog(msg) {
    msg := MultiTag() msg
    t := FormatTime(, "HH:mm:ss")
    logBuf.Push([t, msg])
    if logBuf.Length > 120
        logBuf.RemoveAt(1)
    if uiReady
        UI("log", t, msg)
    try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " msg "`n", logFile, "UTF-8")
    try DbgNote("log", msg)
}

global stepAt := 0
Step(text) {
    global stepNow, stepAt
    text := MultiTag() text
    if text = stepNow
        return
    stepNow := text, stepAt := A_TickCount
    try DbgNote("step", text)
    UI("step", text)
}

SetRun(state) {
    global runState
    runState := state
    UI("status", state)
}

RunTime() {
    if !stat.startTick
        return 0
    ms := A_TickCount - stat.startTick - (pauseTotal - (stat.HasOwnProp("pause0") ? stat.pause0 : 0))
    if paused && pausedAt
        ms -= A_TickCount - pausedAt
    return Max(0, ms)
}

StatsMap() {
    hrs := RunTime() / 3600000
    return Map("runs", stat.runs, "wins", stat.wins, "losses", stat.losses, "rooms", stat.rooms,
        "chests", stat.chests, "dungeons", stat.dungeons, "ic", ICMode() ? 1 : 0, "floors", icFloors,
        "ndNormal", NdChestTotal("NormalChests"), "ndRare", NdChestTotal("RareChests"), "inf", InfMode() ? 1 : 0, "infBest", infBest, "infRuns", infRuns,
        "perHour", hrs > 0.05 ? String(Round(stat.runs / hrs, 1)) : "–",
        "elapsed", stat.startTick ? FmtTime(RunTime()) : "")
}

UpdateStats() => UI("stats", StatsMap())
LootChanged() => (UI("loot", LootList()), UI("remnants", AllTimeRemnants()))
NmLootChanged() => UI("nmLoot", NmLootMap())
NmLootMap() => Map("candy", AllTimeNm("Candy"), "ticket", AllTimeNm("Tickets"), "sCandy", stat.candy, "sTicket", stat.tickets)
PearlsChanged() => UI("pearls", PearlsMap())

PearlsMap() => Map("session", stat.pearls, "last", stat.lastPearls, "rounds", stat.pearlRounds, "missed", stat.pearlMissed,
    "all", AllTimePearls())

UpdateMapLabel() {
    SpotMapSeen(curMap)
    if ICMode()
        UI("map", curMap, 0, dungeonTotal, icFloor, icFloors, "", cfg["icHard"] ? "Hard" : "Normal")
    else if InfRound()
        UI("map", curMap, 0, dungeonTotal, "", "", InfLabel())
    else
        UI("map", curMap, IsInteger(curDepth) ? Integer(curDepth) : 0, dungeonTotal)
}

Notify(msg, kind := "") => UI("toast", msg, kind)

GridShot() {
    if !WinExist(RBX)
        return Notify("Open Roblox first (F1 snaps it in), then take the picture", "bad")
    SpotViewSet(false)
    if CaptureGamePng(A_ScriptDir "\Settings\grid_bg.png")
        UI("gridBg", GridBgUrl())
    else
        Notify("Couldn't take the picture", "bad")
}
GridBgUrl() => FileExist(A_ScriptDir "\Settings\grid_bg.png") ? "https://" WV_HOST "/Settings/grid_bg.png?t=" A_TickCount : ""

StartMacro(*) {
    global running, paused, chestLoot, dungeonLoot, defeatStreak
    if running || manualRun || !TokenOk()
        return
    if !WinExist(RBX) {
        Notify("Open Roblox first")
        return
    }
    SpotViewSet(false)
    SaveConfig()
    running := true, paused := false
    stat.runs := 0, stat.wins := 0, stat.losses := 0, stat.rooms := 0, stat.chests := 0, stat.dungeons := 0
    stat.pearls := 0, stat.pearlRounds := 0, stat.pearlMissed := 0, stat.lastPearls := -1
    stat.candy := 0, stat.tickets := 0, stat.lastCandy := -1, stat.lastTickets := -1, stat.nmRounds := 0, stat.nmMissed := 0
    stat.startTick := A_TickCount, stat.pause0 := pauseTotal
    chestLoot := Map(), dungeonLoot := Map(), defeatStreak := 0
    UpdateStats(), LootChanged(), PearlsChanged(), NmLootChanged()
    SetRun("running")
    SetTimer ClockTick, 1000
    AddLog("Macro started (v" APP_VER ")")
    OrderStart()
    PartyStart()
    if FollowCamera()
        Notify("Set Roblox's Camera Mode to Classic (Esc > Settings). Follow makes the walks go the wrong way", "bad")
    if cfg["fixOnStart"]
        FixWindow()
    try WinActivate RBX
    Sleep 300
    MultiFarmBegin()
    EngineRun()
    MultiFarmEnd()
    running := false
    PartyStop()
    NightmareCharmStop("the macro stopped")
    SetTimer ClockTick, 0
    ClockTick()
    SetRun("stopped")
    Step("stopped")
    AddLog("Macro stopped.  " stat.runs " run(s), " stat.wins " win(s)" (stat.pearlRounds ? ", " Commas(stat.pearls) " Summer Pearls" : "")
        . (stat.nmRounds ? ", " Commas(stat.candy) " Candy, " Commas(stat.tickets) " Tickets" : ""))
    PearlsStopHook()
    NmStopHook()
}

RestartMacro(*) {
    global running
    running := false
    try ReleaseKeys()
    try MultiLeave()
    try SaveConfig()
    try AddLog("Restarting the macro (F5)")
    Reload
}

StopMacro(*) {
    global running, paused, cancelManual
    if manualRun && !running {
        cancelManual := true
        return
    }
    if !running
        return
    running := false
    SetRun("stopping")
    paused := false
}

TogglePause(*) {
    global paused, pauseTotal, pausedAt
    if !running
        return
    if paused && multiAlts.Count && WinGetMinMax(MG) = -1 {
        MG.Restore()
        Sleep 300
        MultiTick()
        Sleep 700
        MultiTick()
    }
    paused := !paused
    if paused {
        pausedAt := A_TickCount
        ReleaseKeys()
    } else
        pauseTotal += A_TickCount - pausedAt, pausedAt := 0
    SetRun(paused ? "paused" : "running")
    AddLog(paused ? "Paused. F4 to carry on" : "Resumed")
    UpdateStats()
}

FixWindowNow(*) {
    SpotViewSet(false)
    MultiTakeMain()
    if !WinExist(RBX)
        return Notify("Open Roblox first")
    MultiSnapAll(&good, &bad)
    FixWindow()
    try WinActivate RBX
    if WindowOk() && bad.Length
        Notify("The main Roblox snapped in, but not " Join(bad, ", ") ". Is there room on the screen for its window?", "bad")
    else if WindowOk()
        Notify("Roblox snapped in" (good.Length ? ", and " Join(good, ", ") : ""), "good")
    else
        Notify("Roblox didn't snap in. Press F11 in Roblox to leave fullscreen, then F1", "bad")
}

ClockTick() {
    UpdateStats()
    if running
        KeepAwake()
}

DockGui() {
    if !WinExist(RBX)
        return
    try {
        MG.GetPos(&gx, &gy)
        WinGetPos &mx, &my, , , RBX
        WinMove gx + STRIP + CAP_X, gy + CAP_Y, , , RBX
    }
    Stale()
    CheckRoblox()
}

TestWebhook(*) {
    SaveConfig()
    urls := WebhookUrls()
    if !urls.Length
        return Notify("Paste a webhook URL first")
    ok := 0
    for u in urls
        ok += SendWebhookTo(u, "Webhook connected", "Stage results will show up here.", 0x7DD3FC) ? 1 : 0
    if urls.Length = 1
        Notify(ok ? "Test message sent. Check your Discord channel" : "That didn't work. Check the link", ok ? "good" : "bad")
    else
        Notify("Test message sent to " ok " of " urls.Length " links" (ok < urls.Length ? ". Check the ones that didn't get it" : ""), ok = urls.Length ? "good" : "bad")
}

TestChestHook(*) {
    SaveConfig()
    if Trim(cfg["chestHook"]) = ""
        return Notify("Paste a webhook URL first")
    if (u := ChestHookUrl()) = ""
        return Notify("That isn't a Discord webhook link", "bad")
    ok := SendWebhookTo(u, "Chest webhook connected", "A picture of the chests will show up here right before they're opened.", 0xA855F7)
    Notify(ok ? "Test message sent. Check your Discord channel" : "That didn't work. Check the link", ok ? "good" : "bad")
}

DungeonSlots() => cfg["slots"]
DungeonBuild() => cfg["build"]

SyncTeam() {
    EnsureTeams()
    t := cfg["teams"][cfg["team"]]
    t.slots := DungeonSlots(), t.build := DungeonBuild()
}

EnsureTeams() {
    if !cfg["teams"].Length {
        cfg["teams"].Push({name: "Team 1", element: "", game: 1, slots: DungeonSlots(), build: DungeonBuild()})
        cfg["team"] := 1, cfg["teamDefault"] := 1
    }
    cfg["team"] := Min(Max(cfg["team"], 1), cfg["teams"].Length)
    cfg["teamDefault"] := Min(Max(cfg["teamDefault"], 1), cfg["teams"].Length)
}

TeamsInfo() {
    EnsureTeams()
    list := []
    for t in cfg["teams"]
        list.Push(Map("name", t.name, "element", t.element, "game", t.game))
    return Map("list", list, "active", cfg["team"], "def", cfg["teamDefault"])
}

SendTeams() {
    UI("units", cfg["slots"], cfg["build"], MaxCount())
    UI("teams", TeamsInfo())
}

UseTeam(i, quiet := false) {
    global cfg
    if i < 1 || i > cfg["teams"].Length || i = cfg["team"] {
        SendTeams()
        return
    }
    SyncTeam()
    t := cfg["teams"][i]
    if !t.slots.Length
        t.slots := CopySlots(DungeonSlots())
    cfg["slots"] := t.slots, cfg["build"] := t.build
    cfg["team"] := i
    quiet ? SaveSoon() : SaveConfig()
    SendTeams()
}

AddTeam() {
    if running
        return Notify("Stop the macro first")
    if cfg["teams"].Length >= 8
        return Notify("8 teams is the most")
    SyncTeam()
    n := cfg["teams"].Length + 1
    cfg["teams"].Push({name: "Team " n, element: "", game: n, slots: CopySlots(DungeonSlots()), build: []})
    UseTeam(n)
    Notify("Team " n " added. Give it a name, then add its steps", "good")
}

DelTeam(i) {
    if running
        return Notify("Stop the macro first")
    if i <= 1 || i > cfg["teams"].Length
        return
    MG.Opt("+OwnDialogs")
    if MsgBox("Remove " cfg["teams"][i].name " with its units and build order?", "Remove team", "YesNo Icon!") != "Yes"
        return
    if cfg["team"] = i
        UseTeam(i - 1, true)
    SyncTeam()
    MultiPicksGone(i)
    cfg["teams"].RemoveAt(i)
    for k, t in cfg["teams"]
        if RegExMatch(t.name, "^Team \d+$")
            t.name := "Team " k
    if cfg["team"] > i
        cfg["team"]--
    cfg["teamDefault"] := cfg["teamDefault"] = i ? 1 : cfg["teamDefault"] > i ? cfg["teamDefault"] - 1 : cfg["teamDefault"]
    SaveConfig()
    SendTeams()
}

SetTeam(i, key, value) {
    if i < 1 || i > cfg["teams"].Length
        return
    t := cfg["teams"][i]
    switch key {
        case "element": t.element := IndexOf(ELEMENTS, value) ? String(value) : ""
        case "name":
            v := Trim(RegExReplace(String(value), "[\r\n=\[\]]", ""))
            if v = ""
                return
            t.name := SubStr(v, 1, 20)
        case "game": t.game := ClampInt(value, 1, 20, t.game)
        case "default": cfg["teamDefault"] := i
        default: return
    }
    SaveConfig()
    UI("teams", TeamsInfo())
}

SpotsOf(name) {
    key := PlaceKey(name)
    if !cfg["spots"].Has(key)
        cfg["spots"][key] := []
    return cfg["spots"][key]
}

SendSpots(name) {
    if name = ""
        return
    if cfg["lastSpotMap"] != name {
        cfg["lastSpotMap"] := name
        SaveConfig()
    }
    pts := []
    for p in SpotsOf(name)
        pts.Push(SpotIsBox(p) ? [p.x, p.y, p.x2, p.y2] : [p.x, p.y])
    key := PlaceKey(name)
    if cfg["walks"].Has(key) && RegExMatch(cfg["walks"][key], "^click:(\d+),(\d+)", &cm) {
        kind := "recorded", text := "Walks by clicking (Click to Move) to x " cm[1] ", y " cm[2] ". Roblox finds the way"
    } else if cfg["walks"].Has(key) {
        parts := StrSplit(cfg["walks"][key], ","), presses := 0
        for pt in parts
            presses += RegExMatch(pt, "^\w+\+\d+$") ? 1 : 0
        secs := RegExMatch(parts[parts.Length], "(\d+)$", &m) ? m[1] / 1000 : 0
        f := RouteFace(cfg["walks"][key])
        kind := "recorded", text := "Your recorded walk: " presses " key presses, " Round(secs, 1) " seconds" (f >= 0 ? ", camera facing " FaceName(f) : "")
    } else if HasBuiltInWalk(name) {
        kind := "builtin", text := "Using the built-in walk for " name ". Record your own to replace it."
    } else
        kind := "none", text := "No walk. Units are placed from where you spawn."
    UI("spots", name, pts, kind, text, SpotShotUrl(name))
}

SpotPick(name) {
    if running
        return Notify("Stop the macro first")
    if name = "" || name = "Unknown"
        return Notify("Pick the map first")
    SpotViewSet(false)
    if p := PickPoint() {
        SpotsOf(name).Push(p)
        SaveConfig()
        Notify("Spot " SpotsOf(name).Length " saved for " name, "good")
    }
    SendSpots(name)
}

SpotEdit(name, i, action) {
    list := SpotsOf(name)
    if !IsInteger(i) || i < 1 || i > list.Length
        return
    if action = "del"
        list.RemoveAt(i)
    else {
        j := action = "up" ? i - 1 : i + 1
        if j < 1 || j > list.Length
            return
        tmp := list[i], list[i] := list[j], list[j] := tmp
    }
    SaveConfig()
    SendSpots(name)
}

SpotMove(name, from, to) {
    list := SpotsOf(name)
    if IsInteger(from) && IsInteger(to) && from >= 1 && to >= 1 && from <= list.Length && to <= list.Length && from != to {
        p := list.RemoveAt(from)
        list.InsertAt(to, p)
        SaveConfig()
    }
    SendSpots(name)
}

SpotClear(name) {
    if !SpotsOf(name).Length
        return Notify("No spots on " name)
    MG.Opt("+OwnDialogs")
    if MsgBox("Remove all placement spots for " name "?", "Clear placement units", "YesNo Icon!") != "Yes"
        return
    cfg["spots"][PlaceKey(name)] := []
    SaveConfig()
    SendSpots(name)
}

WalkBusy() => Notify(manualRun ? "A walk is already going, wait for it to finish" : "Stop the macro first (F3), then try the walk again")

RecordWalk(name) {
    global manualRun, cancelManual
    if running || manualRun
        return WalkBusy()
    if name = "Unknown"
        return Notify("Pick the map first")
    if !WinExist(RBX)
        return Notify("Open Roblox and load into " name " first")
    SpotViewSet(false)
    manualRun := true, cancelManual := false
    az := cfg.Has("keyboard") && cfg["keyboard"] = "AZERTY"
    keysWatched := az ? ["z", "q", "s", "d", "Space"] : ["w", "a", "s", "d", "Space"]
    try {
        AddLog("Recording a walk for " name)
        FocusRoblox()
        GoToSpot(name, false, true)
        face := MiniFacing()
        ToolTip("RECORDING  -  walk to the spot with " (az ? "Z Q S D" : "W A S D") "`nPress F6 when you're there   (F3 cancels)", 10, 10)
        events := [], down := Map(), t0 := A_TickCount, result := ""
        for k in keysWatched
            down[k] := false
        loop {
            if cancelManual || A_TickCount - t0 > 120000
                break
            if GetKeyState("F6", "P") {
                result := "ok"
                break
            }
            now := A_TickCount - t0
            for k in keysWatched {
                st := GetKeyState(StrLen(k) = 1 ? "vk" Format("{:02X}", Ord(StrUpper(k))) : k, "P")
                if st != down[k] {
                    down[k] := st
                    events.Push({k: az && k = "z" ? "w" : az && k = "q" ? "a" : k, d: st, t: now})
                }
            }
            Sleep 10
        }
        ToolTip()
        now := A_TickCount - t0
        for k in keysWatched
            if down[k]
                events.Push({k: az && k = "z" ? "w" : az && k = "q" ? "a" : k, d: false, t: now})
        if result != "ok" {
            AddLog("Walk recording cancelled")
        } else if !events.Length {
            Notify("No keys were pressed, nothing saved")
        } else {
            first := events[1].t, route := ""
            for ev in events
                route .= (route = "" ? "" : ",") ev.k (ev.d ? "+" : "-") (ev.t - first)
            if face = 180
                route := TurnRoute(route, 180), face := 0
            cfg["walks"][PlaceKey(name)] := (face >= 0 ? "face:" face "," : "") route
            SaveConfig()
            AddLog("Saved a walk for " PlaceKey(name) (face >= 0 ? " (camera facing " FaceName(face) " on the minimap)" : ""))
            SpotShotDrop(name)
            Notify("Walk saved for " PlaceKey(name))
        }
    } catch as err {
        ToolTip()
        AddLog("Recording stopped: " err.Message)
    }
    ReleaseKeys()
    manualRun := false
    SendSpots(name)
}

PickWalk(name) {
    global manualRun, cancelManual
    if running || manualRun
        return WalkBusy()
    if name = "" || name = "Unknown"
        return Notify("Pick the map first")
    if !WinExist(RBX)
        return Notify("Open Roblox and load into " name " first")
    SpotViewSet(false)
    manualRun := true, cancelManual := false
    try {
        FocusRoblox()
        GoToSpot(name, false, true)
        AddLog("Pick where to walk on " name ": click the spot in Roblox (Esc cancels)")
        if p := PickPoint() {
            cfg["walks"][PlaceKey(name)] := "click:" p.x "," p.y
            SaveConfig()
            AddLog("Saved a Click to Move walk for " PlaceKey(name))
            SpotShotDrop(name)
            Notify("Walk saved: it clicks there with Click to Move", "good")
        }
    } catch as err
        AddLog("Picking the walk stopped: " err.Message)
    ReleaseKeys()
    manualRun := false
    SendSpots(name)
}

TestWalk(name) {
    global manualRun, cancelManual
    if running || manualRun
        return WalkBusy()
    if !WinExist(RBX)
        return Notify("Open Roblox first")
    SpotViewSet(false)
    manualRun := true, cancelManual := false
    try {
        FocusRoblox()
        GoToSpot(name, true, true)
        SpotShotAuto(name, true)
    } catch as err {
        AddLog("Test walk failed: " err.Message)
    }
    ReleaseKeys()
    manualRun := false
}

CamTestSteps() => ["Focus Roblox", "Zoom all the way in", "Click the middle", "Read the minimap arrow", "Turn to face up",
    "Straighten exactly", "Tilt down (drag down)", "Zoom back out", "Clean up"]

CamTestRun(what, steps, gap, item := "") {
    global manualRun, cancelManual
    if running || manualRun
        return Notify(manualRun ? "A test is already going. Wait for it, or press F3 to stop it" : "Stop the macro first (F3), then test", "bad")
    if !WinExist(RBX)
        return Notify("Open Roblox first (F1 snaps it in)", "bad")
    gap := IsNumber(gap) ? Max(0, Min(5000, Integer(gap))) : 0
    names := CamTestSteps(), list := []
    if what = "steps" {
        for n in (steps is Array ? steps : [])
            if IsInteger(n) && n >= 1 && n <= names.Length
                list.Push(Integer(n))
        if !list.Length
            return
    } else if !IndexOf(["lineup", "tp", "tplineup", "prioread", "prioset"], what)
        return
    SpotViewSet(false)
    manualRun := true, cancelManual := false
    UI("dbgBusy", 1)
    cur := 0
    try {
        FocusRoblox()
        if what = "steps" {
            AddLog("DeBug: " (list.Length = 1 ? "step " list[1] " (" names[list[1]] ")" : "camera steps " list[1] "-" list[list.Length]))
            prev := 0
            for i, n in list {
                if i > 1 && gap
                    Wait(gap)
                cur := n
                UI("dbgStep", n, "run", "")
                t0 := A_TickCount
                r := CamTestStep(n, prev = n - 1 && prev)
                UI("dbgStep", n, r[1] ? "ok" : "bad", r[2] " (" Round((A_TickCount - t0) / 1000, 1) " s)")
                AddLog("DeBug " n ". " names[n] ": " r[2])
                prev := n
            }
        } else if what = "prioread" || what = "prioset" {
            cur := what
            UI("dbgWhole", what, "run", "")
            AddLog("DeBug: unit targeting, " (what = "prioset" ? "set to " item : "read the button and its list"))
            r := PrioDebug(what, item)
            UI("dbgWhole", what, r[1] ? "ok" : "bad", r[2])
            AddLog("DeBug: " r[2])
        } else {
            cur := what
            UI("dbgWhole", what, "run", "")
            t0 := A_TickCount
            if what != "lineup" {
                AddLog("DeBug: Teleport to spawn")
                tp := TeleportToSpawn()
            }
            if what != "tp" {
                AddLog("DeBug: camera line-up, as the macro does it")
                f := CamLineUp(0)
                a := ArrowAngle()
            }
            secs := " (" Round((A_TickCount - t0) / 1000, 1) " s)"
            if what = "tp"
                ok := tp, txt := tp ? "Teleported" : "Couldn't find Teleport to Spawn"
            else
                ok := f = 0 && (what = "lineup" || tp), txt := (what = "tplineup" ? (tp ? "Teleported, " : "Teleport failed, ") : "")
                    . (f < 0 ? "couldn't see the minimap arrow" : "faces " FaceName(f)) . (a != "" ? ", arrow " CamTestDeg(a) : "")
            UI("dbgWhole", what, ok ? "ok" : "bad", txt secs)
            AddLog("DeBug: " txt)
        }
    } catch as err {
        msg := err is MacroStop ? "Stopped (F3)" : "Error: " err.Message
        if IsInteger(cur) && cur
            UI("dbgStep", cur, "bad", msg)
        else if !IsInteger(cur)
            UI("dbgWhole", cur, "bad", msg)
        AddLog("DeBug: " msg)
    }
    global camBusy := false, camFineBusy := false
    ReleaseKeys()
    manualRun := false
    UI("dbgBusy", 0)
}

CamTestStep(n, after) {
    global camBusy
    FocusRoblox()
    if !after && n != 1 && n != 7 && !CamTestPointerOnGame()
        MouseMove CamPt().x, CamPt().y
    camBusy := n >= 2 && n <= 8
    try {
        switch n {
            case 1:
                CamStepFocus()
                return WinActive(RBX) ? [true, "Roblox is in front, pointer at " CamPt().x ", " CamPt().y] : [false, "Roblox didn't come to the front"]
            case 2:
                CamStepZoomIn()
                return [true, "25 wheel notches in"]
            case 3:
                c := CamStepClick()
                return [true, "Clicked" (c ? ", closed a player's profile it opened" : "")]
            case 4:
                f := MiniFacingRead(), a := ArrowAngle()
                if f < 0 {
                    SaveDebugShot("debug_arrow")
                    return [false, "Couldn't see your arrow on the minimap (saved Logs\debug_arrow_....bmp)"]
                }
                return [f = 0, "Faces " FaceName(f) (a != "" ? ", arrow " CamTestDeg(a) : ", exact angle not read")]
            case 5:
                ok := TurnCamera(0)
                return [ok, ok ? "Faces up" : "Couldn't turn it to face up (see the log)"]
            case 6:
                if camKeysWork = 0
                    return [false, "Skipped: the arrow keys don't turn the camera on this account (the mouse does)"]
                a0 := ArrowAngle()
                FineCamera(0)
                a := ArrowAngle()
                if a = ""
                    return [false, "Couldn't read the arrow's exact angle"]
                return [Abs(AngDiff(a, 0)) <= CamFineTol(), (a0 != "" ? "Was " CamTestDeg(a0) ", now " : "Now ") CamTestDeg(a) " (close enough: " CamFineTol() "°)"]
            case 7:
                CamStepTiltDown()
                return [true, "Pointer moved to " CamPt().x ", " CamPt().dy]
            case 8:
                CamStepZoomOut()
                return [true, "40 wheel notches out, pointer back at " CamPt().x ", " CamPt().y]
            case 9:
                m := CamStepCleanup()
                return [true, m ? "Closed a unit's menu the click opened" : "Nothing in the way"]
        }
    } finally camBusy := false
    return [false, "Unknown step"]
}

CamTestPointerOnGame() {
    try {
        WinGetClientPos &rx, &ry, &rw, &rh, RBX
        old := A_CoordModeMouse
        CoordMode "Mouse", "Screen"
        MouseGetPos &mx, &my
        CoordMode "Mouse", old
        return mx >= rx && my >= ry && mx < rx + rw && my < ry + rh
    }
    return false
}

CamTestDeg(a) {
    d := AngDiff(a, 0)
    return Abs(d) < 0.05 ? "straight up (0°)" : Round(Abs(d), 1) "° " (d > 0 ? "right" : "left") " of up (" Round(a, 1) "°)"
}

ClearWalk(name) {
    if cfg["walks"].Has(PlaceKey(name)) {
        SpotShotDrop(name)
        cfg["walks"].Delete(PlaceKey(name))
        SaveConfig()
        Notify("Walk cleared for " name)
    }
    SendSpots(name)
}

PickPoint() {
    if !WinExist(RBX) {
        Notify("Open Roblox first")
        return 0
    }
    WinActivate RBX
    Sleep 250
    loop {
        MouseGetPos &mx, &my
        ToolTip "Click where the unit should go   (Esc to cancel)", mx + 20, my + 20
        if GetKeyState("Escape", "P") {
            ToolTip()
            return 0
        }
        if GetKeyState("LButton", "P") {
            KeyWait "LButton"
            ToolTip()
            if !WinActive(RBX)
                return 0
            return {x: mx, y: my}
        }
        Sleep 20
    }
}

ImportPick() {
    global importCfg
    if running || manualRun
        return Notify("Stop the macro first")
    MG.Opt("+OwnDialogs")
    f := FileSelect(1, A_Desktop, "Pick config.ini in the other macro's Settings folder", "Macro settings (*.ini)")
    if f = ""
        return
    if f = cfgFile
        return Notify("That's this macro's own settings file. Pick the other one", "bad")
    try sections := "`n" IniRead(f) "`n"
    catch
        return Notify("Couldn't read that file", "bad")
    has := (name) => InStr(sections, "`n" name "`n")
    theirs := ReadConfigFile(f)
    parts := []
    add := (id, label, detail, on := true) => parts.Push(Map("id", id, "label", label, "detail", detail, "on", on))
    if has("Build")
        add("build", "Build order", theirs["build"].Length " step" (theirs["build"].Length = 1 ? "" : "s")
            . (theirs["useBuild"] ? ", turned on" : ", turned off"))
    if has("Slot1") {
        on := 0
        for s in theirs["slots"]
            on += s.on
        add("units", "Units", on " of 6 slots on, " theirs["pattern"] " pattern")
    }
    if has("Route") || has("Curses") || has("DenyShrine")
        add("dungeon", "Dungeon", "Room priority, curse ranking and shrines")
    if has("Spots") || has("Walks") {
        nSpots := 0, nWalks := 0
        for name, list in theirs["spots"]
            nSpots += list.Length ? 1 : 0
        for name in theirs["walks"]
            nWalks++
        add("spots", "Spots and walks", nSpots " map" (nSpots = 1 ? "" : "s") " with spots, " nWalks " recorded walk" (nWalks = 1 ? "" : "s")
            . ". Only those maps change")
    }
    if has("General") {
        add("general", "Other settings", "Placement speed, camera, teleport and similar")
        if theirs["webhook"] != "" || theirs["psLink"] != ""
            add("links", "Discord webhook and private server link", "Off by default: these are personal", false)
    }
    if !parts.Length
        return Notify("No macro settings in that file", "bad")
    importCfg := theirs
    SplitPath f, , &dir
    UI("importAsk", dir, parts)
}

ImportDo(parts) {
    global importCfg
    if !IsObject(importCfg) || !(parts is Array)
        return
    theirs := importCfg, done := []
    copyKeys := (names) => ForEachKey(names, theirs)
    for p in parts {
        switch p {
            case "build":
                cfg["build"] := theirs["build"], copyKeys(["useBuild"]), done.Push("build order")
            case "units":
                cfg["slots"] := theirs["slots"], copyKeys(["pattern", "retries", "saveForTop", "autoAbility"]), done.Push("units")
            case "dungeon":
                for k in ["route", "curseRank", "denyShrine", "avoid"]
                    cfg[k] := theirs[k]
                copyKeys(["skipWorst", "saveChests", "buyShop", "stopAfterDefeat", "stopDefeats", "denyAllShrines", "denyUnknownShrine"])
                done.Push("dungeon choices")
            case "spots":
                for name, list in theirs["spots"]
                    if list.Length
                        cfg["spots"][name] := list
                for name, route in theirs["walks"]
                    cfg["walks"][name] := route
                if n := UpgradeOldWalks()
                    AddLog(n " of the imported walks were old ones the macro has replaced: the new ones are used")
                LoadShippedWalks(true)
                copyKeys(["useSpots"]), done.Push("spots and walks")
            case "general":
                copyKeys(["placeSpeed", "placeTurbo", "zoom", "tpSpawn", "fixOnStart", "tolerance", "hookRuns"]), done.Push("other settings")
            case "links":
                copyKeys(["webhook", "webhookMore", "chestHook", "psLink"]), done.Push("webhook and server link")
        }
    }
    importCfg := 0
    if !done.Length
        return
    SaveConfig()
    UI("refresh", UiState())
    list := ""
    for i, d in done
        list .= (i = 1 ? "" : i = done.Length ? " and " : ", ") d
    AddLog("Imported " list)
    Notify("Imported " list, "good")
}

ForEachKey(names, theirs) {
    for k in names
        if theirs.Has(k)
            cfg[k] := theirs[k]
}

ReadConfigFile(f) {
    global cfg, cfgFile
    Critical "On"
    mine := cfg, myFile := cfgFile
    cfg := DefaultConfig(), cfgFile := f
    try LoadConfig()
    theirs := cfg
    cfg := mine, cfgFile := myFile
    Critical "Off"
    return theirs
}

BackupConfig() {
    SaveConfig()
    MG.Opt("+OwnDialogs")
    f := FileSelect("S16", A_Desktop "\Fatcobo's Dungeon settings " FormatTime(, "yyyy-MM-dd") ".ini", "Save a copy of your settings", "Settings (*.ini)")
    if f = ""
        return
    if !RegExMatch(f, "i)\.ini$")
        f .= ".ini"
    try {
        FileCopy cfgFile, f, true
        SplitPath f, &fname
        Notify("Saved " fname ". Import it here or in any copy of the macro", "good")
    } catch as err
        Notify("Couldn't save: " err.Message, "bad")
}

SaveShot(*) {
    if !WinExist(RBX)
        return Notify("Open Roblox first")
    SpotViewSet(false)
    Snap()
    WinGetPos &wx, &wy, &ww, &wh, RBX
    file := A_ScriptDir "\Logs\screen_" FormatTime(, "yyyyMMdd_HHmmss") ".bmp"
    try {
        FindText().SavePic(file, wx, wy, wx + ww - 1, wy + wh - 1, 0)
        AddLog("Screenshot saved: Logs\" SubStr(file, InStr(file, "screen_")))
        Notify("Screenshot saved in the Logs folder")
    } catch as err {
        Notify("Couldn't save: " err.Message)
    }
}

UpgradeOldWalks() {
    file := A_ScriptDir "\Lib\defaults.ini", n := 0
    if !FileExist(file)
        return 0
    try sec := IniRead(file, "OldWalks")
    catch
        sec := ""
    for line in StrSplit(sec, "`n", "`r") {
        if !(eq := InStr(line, "="))
            continue
        name := SubStr(line, 1, eq - 1)
        for old in StrSplit(SubStr(line, eq + 1), "|")
            if cfg["walks"].Has(name) && cfg["walks"][name] == old && (now := IniRead(file, "Walks", name, "")) != ""
                cfg["walks"][name] := now, n++
    }
    return n
}

LoadShippedWalks(overwrite := false) {
    file := A_ScriptDir "\Lib\defaults.ini"
    if !FileExist(file)
        return
    rv := IniRead(file, "Reset", "Walks", "")
    if rv != "" && cfg.Get("walksReset", "") != rv {
        cfg["walks"] := Map(), cfg["spots"] := Map(), cfg["walksReset"] := rv
        try SaveConfig()
    }
    try sec := IniRead(file, "Walks")
    catch
        sec := ""
    for line in StrSplit(sec, "`n", "`r")
        if (eq := InStr(line, "=")) && SubStr(line, eq + 1) != "" && (overwrite || !cfg["walks"].Has(SubStr(line, 1, eq - 1)))
            cfg["walks"][SubStr(line, 1, eq - 1)] := SubStr(line, eq + 1)
    UpgradeOldWalks()
    try sec := IniRead(file, "Spots")
    catch
        sec := ""
    for line in StrSplit(sec, "`n", "`r") {
        if !(eq := InStr(line, "=")) || (!overwrite && cfg["spots"].Has(SubStr(line, 1, eq - 1)))
            continue
        list := SpotsParse(SubStr(line, eq + 1))
        if list.Length
            cfg["spots"][SubStr(line, 1, eq - 1)] := list
    }
}

LoadOverrides() {
    if !FileExist(ovrFile)
        return
    try section := IniRead(ovrFile, "Patterns")
    catch
        return
    for line in StrSplit(section, "`n", "`r") {
        if !(eq := InStr(line, "="))
            continue
        name := SubStr(line, 1, eq - 1), text := SubStr(line, eq + 1)
        box := ""
        b := StrSplit(IniRead(ovrFile, "Boxes", name, ""), ",")
        if b.Length = 4 && IsInteger(b[1]) && IsInteger(b[2]) && IsInteger(b[3]) && IsInteger(b[4])
            box := [Integer(b[1]), Integer(b[2]), Integer(b[3]), Integer(b[4])]
        if !DetDefs().Has(name) || !InStr(text, "$")
            continue
        SetDetCustom(name, text, box)
    }
}

SaveOverrides() {
    try {
        try IniDelete ovrFile, "Patterns"
        try IniDelete ovrFile, "Boxes"
        for name, o in DetDefs() {
            if o.custom = ""
                continue
            IniWrite o.custom, ovrFile, "Patterns", name
            if IsObject(o.box)
                IniWrite o.box[1] "," o.box[2] "," o.box[3] "," o.box[4], ovrFile, "Boxes", name
        }
    } catch as err {
        AddLog("Couldn't save detections: " err.Message)
    }
}

IndexOf(arr, val) {
    for i, v in arr
        if v = val
            return i
    return 0
}

DefaultConfig() {
    return Map(
        "pattern", "Spiral", "useSpots", 1, "saveForTop", 0, "autoAbility", 1,
        "zoom", 1, "camFine", 0, "camFineTol", 5, "camQuick", 0, "dgNoStraight", 0, "foolNoStraight", 0, "camClickX", 300, "camClickY", 300, "camDragY", 400, "moreRoom", 1, "fastPlace", 1, "placeBox", "", "placeCut", "", "farmSpot", "", "farmBox", "", "placeBoxSaves", "", "nmPathBox", "", "nmPathCut", "", "nmMySpots", 0, "nmSpots", "", "nmSpotSaves", "", "tpSpawn", 1, "saveChests", 1, "buyShop", 1,
        "denyAllShrines", 0, "denyUnknownShrine", 1, "stopAfterDefeat", 0, "stopDefeats", 1,
        "placeSpeed", 1, "placeTurbo", 0, "webhook", "", "webhookMore", "", "chestHook", "", "hookRuns", 1, "psLink", "", "partyOn", 0, "partyRole", "Member", "partyName", "", "partyDir", "", "multiFrames", 1, "multiApart", 1, "multiTeams", "", "multiOrder", "", "multiLabels", "", "multiFarm", 0, "multiLeech", "", "multiView", 0, "multiAreas", "", "multiSpots", "", "fixOnStart", 1, "tolerance", 2, "retries", 3, "useBuild", 0,
        "accent", "Petal", "lookTheme", "Paper", "lookPaper", "#efe3c8", "lookAcc", "#ff8a3d", "lookCorner", 0, "lookLine", 1, "lookFont", 0, "lookDots", 0, "lookStrip", 0,
        "lastSpotMap", "", "elemTeams", 0, "keyboard", "Auto", "mode", "Dungeon", "legendWorld", "Magic Hills (Elf Invasion)", "legendStage", 1, "infMap", "Planet Greenie", "infStopWave", 0, "raidWorld", "Sacred Planet", "raidAct", 1, "raidMatch", 0, "autoChallenge", 0, "orderOn", 0, "orderRepeat", 1, "autoRec", 1, "order", [], "challengeSlot", 0, "icHard", 0, "icStopFloors", 0, "foolCoins", 0, "foolSafe", 0, "walksReset", "", "foolMatch", 0, "foolImg", 0, "portalName", "Sky Portal", "portalTier", 1, "mtLobby", 0, "mtWalkMs", 2500, "ndRooms", "", "ndOnlyWanted", 0, "ndShrineSkip", 0, "ndCurseSkip", 0, "ndVaultAny", 0, "ndLossLobby", 1, "ndRunPick", 0, "ndShopHidden", 1, "ndSlotElems", "", "ndCurseUnits", 0, "ndSummonSlots", "", "ndIsoUnits", 0, "ndIsoSlots", "", "ndHave", "", "ndItemsOff", "", "ndKeyMin", 1, "ndKeyRooms", "", "ndShop", "", "ndVault", "", "ndCurseReject", "Curse of Banishment,Curse of Warding,Curse of Chaos,Curse of Exhaustion,Curse of Vitality,Curse of Purity,Curse of Eruption,Curse of Vampirism,Curse of the Rift,Curse of Vampire,Curse of Sky,Curse of Thief", "ndCurseAvoid", "Curse of Isolation,Curse of the Summoner,Curse of Adaptation,Curse of Burst,Curse of Solitude,Curse of Shielding,Curse of Flying,Curse of Misfortune,Curse of Poverty,Curse of the Lost,Curse of Confusion,Curse of Undeath,Curse of Repulsion,Curse of Armor,Curse of Health", "ndCurseSeen", "Curse of Isolation", "ndShots", 1, "nightmareKind", 0, "nmWall", 0, "nmWallFunnel", 0, "nmDecoy", 0, "nmDecoyRandom", 0, "nmDecoyAllRandom", 0, "nmMine", 0, "nmCannon", 0, "nmGummy", 0, "nmSniper", 0, "nmUnitsPath", 0, "nmExtra", 0, "nmWallN", 2, "nmDecoyN", 1, "nmMineN", 3, "nmCannonN", 1, "nmGummyN", 1, "nmAskStart", 0, "nmNoStraight", 0, "nmWalkMs", 0, "foolCards", FOOL_CARDS(), "team", 1, "teamDefault", 1, "teams", [],
        "route", ["Rare_Chest", "Chest", "Shop", "Hoard", "Shrine", "Boss"],
        "avoid", Map("Flying", 1, "Wind", 0, "Money", 1, "Health", 1, "Exploding", 0, "Shielding", 1, "Regen", 1),
        "curseRank", ["Flying", "Money", "Health", "Shielding", "Regen", "Wind", "Exploding"], "skipWorst", 5,
        "denyShrine", Map("Burst", 0, "Armor", 0, "Chaos", 0, "Vamparism", 0, "Frenzy", 0, "Eruption", 0, "Vitality", 0),
        "dmgType", "Both", "shopRank", SHOP_ITEMS(), "shopOff", Map(), "lookAhead", 0, "lookAheadExp", 0, "lookAheadIgnore", "Hoard,Shop,Boss", "roomShot", 0, "shopShot", 0,
        "shopMinCoins", 0, "hoardMaxCoins", 0, "ndShopMin", 200,
        "usePanel", 0,
        "slots", [
            {on: 1, count: 2, prio: 3, up: 0, limit: 0, hill: 0, farm: 0},
            {on: 1, count: 1, prio: 1, up: 1, limit: 0, hill: 0, farm: 0},
            {on: 1, count: 3, prio: 4, up: 0, limit: 0, hill: 0, farm: 0},
            {on: 1, count: 4, prio: 5, up: 0, limit: 0, hill: 0, farm: 0},
            {on: 1, count: 1, prio: 2, up: 0, limit: 0, hill: 0, farm: 0},
            {on: 0, count: 1, prio: 6, up: 0, limit: 0, hill: 0, farm: 0}
        ],
        "spots", Map(),
        "walks", Map(),
        "build", []
    )
}

MaxCount() => 6

CopySlots(list) {
    out := []
    for s in list
        out.Push({on: s.on, count: s.count, prio: s.prio, up: s.up, limit: s.limit, hill: s.HasOwnProp("hill") ? s.hill : 0, farm: s.HasOwnProp("farm") ? s.farm : 0})
    return out
}

ReadSlots(prefix, base, most) {
    list := CopySlots(base)
    loop 6 {
        s := list[A_Index], sec := prefix A_Index
        s.on := ClampInt(IniRead(cfgFile, sec, "On", s.on), 0, 1, s.on)
        s.count := ClampInt(IniRead(cfgFile, sec, "Count", s.count), 1, most, Min(s.count, most))
        s.prio := ClampInt(IniRead(cfgFile, sec, "Priority", s.prio), 1, 6, s.prio)
        s.up := ClampInt(IniRead(cfgFile, sec, "Upgrade", s.up), 0, 1, s.up)
        s.limit := ClampInt(IniRead(cfgFile, sec, "Limit", s.limit), 0, 9, s.limit)
        s.hill := ClampInt(IniRead(cfgFile, sec, "Hill", s.hill), 0, 1, s.hill)
        s.farm := ClampInt(IniRead(cfgFile, sec, "Farm", s.farm), 0, 1, s.farm)
    }
    return list
}

ReadBuild(sec, most) {
    list := []
    loop ClampInt(IniRead(cfgFile, sec, "Count", 0), 0, 100, 0) {
        f := StrSplit(IniRead(cfgFile, sec, "S" A_Index, ""), ",", " `t")
        if f.Length >= 4 && (f[1] = "place" || f[1] = "upgrade") && IsInteger(f[2]) && IsInteger(f[3]) && IsInteger(f[4])
            && !(f[1] = "upgrade" && f[4] = 0)
            list.Push({kind: f[1], slot: ClampInt(f[2], 1, 6, 1), count: ClampInt(f[3], 1, most, 1), up: ClampInt(f[4], -2, 10, 0),
                units: f[1] = "upgrade" && f.Length >= 5 ? ClampInt(f[5], 0, 20, 0) : 0,
                hill: f[1] = "place" && BuildFlag(f, 6), farm: f[1] = "place" && BuildFlag(f, 7),
                near: f[1] = "place" && f.Length >= 8 && IsInteger(f[8]) ? ClampInt(f[8], 0, 6, 0) : 0,
                nearUnit: f.Length >= 9 && IsInteger(f[9]) ? ClampInt(f[9], 1, 20, 1) : 1})
        else if f.Length >= 4 && f[1] = "auto" && IsInteger(f[2])
            list.Push(AutoStepOf(f[2], f[3], f.Length >= 5 ? f[5] : 0, BuildFlag(f, 6), BuildFlag(f, 7), f.Length >= 8 ? f[8] : 30, f.Length >= 9 ? f[9] : 0, f.Length >= 10 ? f[10] : 1, f.Length >= 11 ? f[11] : 0))
        else if f.Length >= 4 && f[1] = "prio" && IsInteger(f[2])
            list.Push(PrioStepOf(f[2], f[3], f.Length >= 5 ? f[5] : 0))
        else if f.Length >= 4 && f[1] = "wait" && IsInteger(f[3])
            list.Push({kind: "wait", slot: 1, count: ClampInt(f[3], 1, 3600, 5), up: 0, units: 0, hill: 0, farm: 0})
        else if f.Length >= 4 && f[1] = "hordes" && IsInteger(f[3])
            list.Push(HordesStepOf(f[3]))
        else if f.Length >= 4 && f[1] = "charm" && IsInteger(f[2])
            list.Push(CharmStepOf(f[2], f[3], BuildFlag(f, 5)))
        else if f.Length >= 4 && f[1] = "walls" && IsInteger(f[3])
            list.Push(WallsStepOf(f[3], BuildFlag(f, 5)))
    }
    return list
}
HordesStepOf(count) => {kind: "hordes", slot: 1, count: Integer(count) = 3 ? 3 : 1, up: 0, units: 0, hill: 0, farm: 0}
CharmStepOf(slot, secs, rep) {
    return {kind: "charm", slot: ClampInt(slot, 1, 3, 1), count: ClampInt(secs, 1, 3600, 30), up: 0, units: 0, rep: rep ? 1 : 0, hill: 0, farm: 0}
}
WallsStepOf(secs, rep) {
    return {kind: "walls", slot: 1, count: ClampInt(secs, 1, 3600, 30), up: 0, units: 0, rep: rep ? 1 : 0, hill: 0, farm: 0}
}
AutoStepOf(slot, count, units, manual, rep := 0, repSecs := 30, onSlot := 0, onUnit := 1, onAcc := 0) {
    m := manual ? 1 : 0, r := m && rep ? 1 : 0
    return {kind: "auto", slot: ClampInt(slot, 1, 6, 1), count: m && IsInteger(count) ? ClampInt(count, 1, 999, 1) : 1, up: 0,
        units: IsInteger(units) ? ClampInt(units, 0, 20, 0) : 0, manual: m, rep: r, repSecs: IsInteger(repSecs) ? ClampInt(repSecs, 1, 3600, 30) : 30,
        onSlot: m && IsInteger(onSlot) ? ClampInt(onSlot, 0, 6, 0) : 0, onUnit: IsInteger(onUnit) ? ClampInt(onUnit, 1, 20, 1) : 1,
        onAcc: m && IsInteger(onSlot) && onSlot > 0 && IsInteger(onAcc) ? ClampInt(onAcc, 0, 99, 0) : 0, hill: 0, farm: 0}
}
PrioStepOf(slot, prio, units) {
    p := IsInteger(prio) ? ClampInt(prio, 1, PRIO_NAMES().Length, 1) : 1
    return {kind: "prio", slot: ClampInt(slot, 1, 6, 1), count: p, prio: p, up: 0, units: IsInteger(units) ? ClampInt(units, 0, 20, 0) : 0, hill: 0, farm: 0}
}
BuildFlag(f, i) => f.Length >= i && IsInteger(f[i]) && Integer(f[i]) = 1 ? 1 : 0

WriteSlots(ini, prefix, list) {
    for i, s in list {
        sec := prefix i
        ini.Set(sec, "On", s.on), ini.Set(sec, "Count", s.count), ini.Set(sec, "Priority", s.prio)
        ini.Set(sec, "Upgrade", s.up), ini.Set(sec, "Limit", s.limit), ini.Set(sec, "Hill", s.HasOwnProp("hill") ? s.hill : 0), ini.Set(sec, "Farm", s.HasOwnProp("farm") ? s.farm : 0)
    }
}

WriteBuild(ini, sec, list) {
    ini.Drop(sec)
    ini.Set(sec, "Count", list.Length)
    for i, st in list {
        units := st.HasOwnProp("units") && st.units ? st.units : 0
        hill := st.kind = "place" && st.HasOwnProp("hill") && st.hill ? 1 : 0
        farm := st.kind = "place" && st.HasOwnProp("farm") && st.farm ? 1 : 0
        manual := st.kind = "auto" && st.HasOwnProp("manual") && st.manual ? 1 : 0
        line := st.kind "," st.slot "," st.count "," st.up
        near := st.kind = "place" && st.HasOwnProp("near") && st.near ? st.near : 0
        if st.kind = "charm" || st.kind = "walls"
            line .= "," (st.HasOwnProp("rep") && st.rep ? 1 : 0)
        else if manual && st.HasOwnProp("onSlot") && st.onSlot
            line .= "," units ",1," (st.rep ? 1 : 0) "," st.repSecs "," st.onSlot "," st.onUnit (st.HasOwnProp("onAcc") && st.onAcc ? "," st.onAcc : "")
        else if manual
            line .= "," units ",1" (st.HasOwnProp("rep") && st.rep ? ",1," st.repSecs : "")
        else if near
            line .= "," units "," hill "," farm "," near "," (st.HasOwnProp("nearUnit") && st.nearUnit ? st.nearUnit : 1)
        else if farm
            line .= "," units "," hill ",1"
        else if hill
            line .= "," units ",1"
        else if units
            line .= "," units
        ini.Set(sec, "S" i, line)
    }
}

class IniDoc {
    __New(path) {
        this.path := path, this.names := [], this.secs := Map()
        this.secs.CaseSense := "Off"
        txt := ""
        try txt := FileRead(path)
        cur := ""
        for line in StrSplit(txt, "`n", "`r") {
            if RegExMatch(line, "^\s*\[(.*)\]\s*$", &m)
                cur := this.Sec(m[1])
            else if IsObject(cur) && SubStr(LTrim(line), 1, 1) != ";" && (eq := InStr(line, "="))
                cur[Trim(SubStr(line, 1, eq - 1))] := SubStr(line, eq + 1)
        }
    }
    Sec(name) {
        if !this.secs.Has(name) {
            keys := Map()
            keys.CaseSense := "Off"
            this.secs[name] := keys, this.names.Push(name)
        }
        return this.secs[name]
    }
    Set(sec, key, value) => (this.Sec(sec)[key] := value)
    Drop(sec) {
        if this.secs.Has(sec)
            this.secs[sec] := Map(), this.secs[sec].CaseSense := "Off"
    }
    Save() {
        out := ""
        for name in this.names {
            keys := this.secs[name]
            if !keys.Count
                continue
            out .= "[" name "]`r`n"
            for k, v in keys
                out .= k "=" v "`r`n"
        }
        tmp := this.path ".tmp"
        f := FileOpen(tmp, "w", "UTF-16")
        f.Write(out)
        f.Close()
        loop 5 {
            try {
                FileMove tmp, this.path, 1
                return
            }
            Sleep 60
        }
        FileMove tmp, this.path, 1
    }
}

ScalarKeys() => ["pattern", "useSpots", "saveForTop", "autoAbility", "zoom", "camFine", "camFineTol", "camQuick", "dgNoStraight", "foolNoStraight", "camClickX", "camClickY", "camDragY", "moreRoom", "fastPlace", "placeBox", "placeCut", "farmSpot", "farmBox", "placeBoxSaves", "nmPathBox", "nmPathCut", "nmMySpots", "nmSpots", "nmSpotSaves", "tpSpawn", "saveChests", "buyShop",
    "denyAllShrines", "denyUnknownShrine", "stopAfterDefeat", "stopDefeats", "placeSpeed", "placeTurbo", "webhook", "webhookMore", "chestHook", "hookRuns", "psLink", "partyOn", "partyRole", "partyName", "partyDir", "multiFrames", "multiApart", "multiTeams", "multiOrder", "multiLabels", "multiFarm", "multiLeech", "multiView", "multiAreas", "multiSpots", "fixOnStart", "tolerance", "skipWorst", "retries", "useBuild",
    "accent", "lookTheme", "lookPaper", "lookAcc", "lookCorner", "lookLine", "lookFont", "lookDots", "lookStrip", "lastSpotMap", "elemTeams", "keyboard", "mode", "legendWorld", "legendStage", "infMap", "infStopWave", "raidWorld", "raidAct", "raidMatch", "autoChallenge", "challengeSlot", "orderOn", "orderRepeat", "autoRec", "icHard", "icStopFloors", "foolCoins", "foolSafe", "foolMatch", "foolImg", "walksReset", "portalName", "portalTier", "mtLobby", "mtWalkMs", "ndRooms", "ndOnlyWanted", "ndShrineSkip", "ndCurseSkip", "ndVaultAny", "ndLossLobby", "ndRunPick", "ndShopHidden", "ndSlotElems", "ndCurseUnits", "ndSummonSlots", "ndIsoUnits", "ndIsoSlots", "ndHave", "ndItemsOff", "ndKeyMin", "ndKeyRooms", "ndShop", "ndVault", "ndCurseReject", "ndCurseAvoid", "ndCurseSeen", "ndShots", "nightmareKind", "nmWall", "nmWallFunnel", "nmDecoy", "nmDecoyRandom", "nmDecoyAllRandom", "nmMine", "nmCannon", "nmGummy", "nmSniper", "nmUnitsPath", "nmExtra", "nmWallN", "nmDecoyN", "nmMineN", "nmCannonN", "nmGummyN", "nmAskStart", "nmNoStraight", "nmWalkMs",
    "dmgType", "ndShopMin", "shopMinCoins", "hoardMaxCoins", "lookAhead", "lookAheadExp", "lookAheadIgnore", "roomShot", "shopShot"]

FOOL_CARDS() => ["health3", "speed3", "randomcurse2", "resistant3", "regen3", "shield3", "explosive3", "health2", "regen2", "shield2", "speed2", "explosive2", "plated2",
    "randomcurse1", "resistant2", "boss", "health1", "regen1", "shield1", "speed1", "explosive1", "plated1", "resistant1",
    "spellproof1", "activecd2", "attack3", "attack2", "attack1", "cooldown3", "cooldown2", "cooldown1", "doubleatk", "range2",
    "range1", "yen2", "yen1", "whiteout", "frostbite", "hailstorm", "permafrost", "bonfire", "icebreaker", "tsunami",
    "risingtide", "tidalsurge", "lowtide", "salvage", "phoenix", "heatwave", "scorch", "cinders", "firebreak", "arcanestorm",
    "arcaneward", "manashield", "dispel", "leyline", "manasurge", "torrent", "flashflood", "washout", "mud", "rainbarrel",
    "haboob", "dustdevil", "sandarmor", "buriedtreasure", "clearskies", "sandblast", "doomsday", "cosmicrays", "starforged", "stardust",
    "wishingstar", "supercell", "squall", "thunderhead", "conductor", "eyestorm", "lightningrod", "cyclone", "crosswind", "gale",
    "updraft", "grounded"]

FOOL_LEGACY() => Map("shield", ["shield3", "shield2", "shield1"], "regen", ["regen3", "regen2", "regen1"], "health", ["health3", "health2", "health1"],
    "speed", ["speed3", "speed2", "speed1"], "yen", ["yen2", "yen1"], "range", ["range2", "range1"], "cooldown", ["cooldown3", "cooldown2", "cooldown1"],
    "attack", ["attack3", "attack2", "attack1"], "grounded", ["grounded"], "slow", ["firebreak"], "explosive", ["explosive3", "explosive2", "explosive1"],
    "resistant", ["resistant3", "resistant2", "resistant1"], "spellproof", ["spellproof1"], "plated", ["plated2", "plated1"],
    "gale", ["gale"], "updraft", ["updraft"], "boss", ["boss"])

LoadConfig() {
    if !FileExist(cfgFile)
        return
    for k in ScalarKeys() {
        v := IniRead(cfgFile, "General", k, "~missing~")
        if v == "~missing~"
            continue
        if cfg[k] is Integer
            cfg[k] := IsInteger(v) ? Integer(v) : cfg[k]
        else
            cfg[k] := v
    }
    loop 6 {
        v := IniRead(cfgFile, "Route", "Room" A_Index, "")
        if IndexOf(ROOM_KEYS, v)
            cfg["route"][A_Index] := v
    }
    for name in ["Flying", "Wind", "Money", "Health", "Exploding", "Shielding", "Regen"]
        cfg["avoid"][name] := IniRead(cfgFile, "Avoid", name, cfg["avoid"][name]) = 1 ? 1 : 0
    for name in ["Burst", "Armor", "Chaos", "Vamparism", "Frenzy", "Eruption", "Vitality"]
        cfg["denyShrine"][name] := IniRead(cfgFile, "DenyShrine", name, cfg["denyShrine"][name]) = 1 ? 1 : 0
    if IndexOf(CURSES, IniRead(cfgFile, "Curses", "Rank1", "")) {
        loop CURSES.Length {
            v := IniRead(cfgFile, "Curses", "Rank" A_Index, "")
            if IndexOf(CURSES, v)
                cfg["curseRank"][A_Index] := v
        }
    } else {
        rank := [], skipped := 0
        for name in CURSES
            if cfg["avoid"][name]
                rank.Push(name), skipped++
        for name in CURSES
            if !cfg["avoid"][name]
                rank.Push(name)
        cfg["curseRank"] := rank, cfg["skipWorst"] := skipped
    }
    cfg["skipWorst"] := ClampInt(cfg["skipWorst"], 0, 7, 5)
    cfg["stopDefeats"] := ClampInt(cfg["stopDefeats"], 1, 99, 1)
    cfg["slots"] := ReadSlots("Slot", cfg["slots"], 6)
    cfg["placeSpeed"] := ClampInt(cfg["placeSpeed"], 1, SPEEDS.Length, 1)
    cfg["tolerance"] := ClampInt(cfg["tolerance"], 1, 3, 2)
    cfg["retries"] := ClampInt(cfg["retries"], 1, RETRIES.Length, 3)
    cfg["lookAheadIgnore"] := IgnoreList(cfg["lookAheadIgnore"])
    cfg["camFineTol"] := ClampInt(cfg["camFineTol"], 0, 30, 5)
    cfg["nmWalkMs"] := ClampInt(cfg["nmWalkMs"], 0, 10000, 0)
    cfg["mtWalkMs"] := ClampInt(cfg["mtWalkMs"], 500, 10000, 2500)
    cfg["camClickX"] := ClampInt(cfg["camClickX"], 10, 805, 300)
    cfg["camClickY"] := ClampInt(cfg["camClickY"], 40, 627, 300)
    cfg["camDragY"] := ClampInt(cfg["camDragY"], 40, 627, 400)
    cfg["infStopWave"] := InfStopWave(), cfg["infMap"] := INF_MAP()
    cfg["portalTier"] := ClampInt(cfg["portalTier"], 1, PORTAL_MAX_TIER, 1)
    cfg["ndRooms"] := NdRoomsText(cfg["ndRooms"]), cfg["ndItemsOff"] := NdItemsText(cfg["ndItemsOff"]), cfg["ndKeyMin"] := ClampInt(cfg["ndKeyMin"], 1, 20, 1), cfg["ndRunPick"] := ClampInt(cfg["ndRunPick"], 0, 2, 0), cfg["ndKeyRooms"] := NdKeyRoomsText(cfg["ndKeyRooms"]), cfg["ndShop"] := NdShopText(cfg["ndShop"]), cfg["ndVault"] := NdVaultText(cfg["ndVault"]), cfg["ndCurseReject"] := NdCurseText(cfg["ndCurseReject"]), cfg["ndCurseAvoid"] := NdCurseText(cfg["ndCurseAvoid"]), cfg["ndCurseSeen"] := NdCurseText(cfg["ndCurseSeen"]), cfg["ndSummonSlots"] := NdSummonText(cfg["ndSummonSlots"]), cfg["ndIsoSlots"] := NdSummonText(cfg["ndIsoSlots"]), cfg["ndSlotElems"] := NdElemText(cfg["ndSlotElems"]), cfg["ndHave"] := NdCurseText(cfg["ndHave"]), NdCurseMerge()
    cfg["portalName"] := SubStr(Trim(cfg["portalName"]), 1, 40)
    cfg["build"] := ReadBuild("Build", 6)
    cfg["order"] := ReadOrder(["Dungeon", "NewDungeons", "Legend", "Infinite", "Raid", "Infinity Castle", "Fool's Hunt", "Portal", "Misty Tower", "Nightmare"])
    n := ClampInt(IniRead(cfgFile, "Teams", "Count", 1), 1, 8, 1), teams := []
    loop n {
        k := A_Index, el := IniRead(cfgFile, "Teams", "Element" k, ""), nm := Trim(IniRead(cfgFile, "Teams", "Name" k, ""))
        teams.Push({name: nm != "" ? SubStr(nm, 1, 20) : "Team " k, element: IndexOf(ELEMENTS, el) ? el : "", game: ClampInt(IniRead(cfgFile, "Teams", "Game" k, k), 1, 20, k),
            slots: k = 1 ? cfg["slots"] : ReadSlots("T" k "Slot", cfg["slots"], 6), build: k = 1 ? cfg["build"] : ReadBuild("T" k "Build", 6)})
    }
    cfg["teams"] := teams
    cfg["team"] := ClampInt(IniRead(cfgFile, "Teams", "Active", 1), 1, n, 1)
    cfg["teamDefault"] := ClampInt(IniRead(cfgFile, "Teams", "Default", 1), 1, n, 1)
    cfg["slots"] := teams[cfg["team"]].slots, cfg["build"] := teams[cfg["team"]].build
    try walkSec := IniRead(cfgFile, "Walks")
    catch
        walkSec := ""
    for line in StrSplit(walkSec, "`n", "`r")
        if (eq := InStr(line, "=")) && SubStr(line, eq + 1) != ""
            cfg["walks"][SubStr(line, 1, eq - 1)] := SubStr(line, eq + 1)
    if !IndexOf(PATTERNS, cfg["pattern"])
        cfg["pattern"] := "Spiral"
    try section := IniRead(cfgFile, "Spots")
    catch
        section := ""
    for line in StrSplit(section, "`n", "`r") {
        if !(eq := InStr(line, "="))
            continue
        name := SubStr(line, 1, eq - 1), list := SpotsParse(SubStr(line, eq + 1))
        if list.Length
            cfg["spots"][name] := list
    }
    for name in [cfg["spots"]*]
        if InStr(name, "(Fool's Hunt)")
            cfg["spots"].Delete(name)
    if !IndexOf(["Dungeon", "NewDungeons", "Legend", "Infinite", "Raid", "Infinity Castle", "Fool's Hunt", "Portal", "Misty Tower", "Nightmare"], cfg["mode"])
        cfg["mode"] := "Dungeon"
    fc := []
    legacy := FOOL_LEGACY()
    loop FOOL_CARDS().Length {
        v := IniRead(cfgFile, "Fool", "Card" A_Index, "")
        if IndexOf(FOOL_CARDS(), v) {
            if !IndexOf(fc, v)
                fc.Push(v)
        } else if legacy.Has(v) {
            for nv in legacy[v]
                if !IndexOf(fc, nv)
                    fc.Push(nv)
        }
    }
    for v in FOOL_CARDS()
        if !IndexOf(fc, v)
            fc.Push(v)
    cfg["foolCards"] := fc
    if !IndexOf(["Magic", "Physical", "Both"], cfg["dmgType"])
        cfg["dmgType"] := "Both"
    sr := []
    loop SHOP_ITEMS().Length {
        v := IniRead(cfgFile, "ShopRank", "Item" A_Index, "")
        if IndexOf(SHOP_ITEMS(), v) && !IndexOf(sr, v)
            sr.Push(v)
    }
    for v in SHOP_ITEMS()
        if !IndexOf(sr, v)
            sr.Push(v)
    cfg["shopRank"] := sr
    off := Map()
    for v in SHOP_ITEMS()
        if IniRead(cfgFile, "ShopOff", v, 0) = 1
            off[v] := 1
    cfg["shopOff"] := off
}

SaveSoon() {
    global savePending := true
    SetTimer SaveNow, -250
}
SaveNow() {
    global savePending := false
    SaveConfig()
}

SaveConfig(*) {
    try {
        ini := IniDoc(cfgFile)
        for k in ScalarKeys()
            ini.Set("General", k, cfg[k])
        for i, v in cfg["route"]
            ini.Set("Route", "Room" i, v)
        for name, v in cfg["avoid"]
            ini.Set("Avoid", name, v)
        for name, v in cfg["denyShrine"]
            ini.Set("DenyShrine", name, v)
        for i, name in cfg["curseRank"]
            ini.Set("Curses", "Rank" i, name)
        SyncTeam()
        ini.Drop("Teams")
        ini.Set("Teams", "Count", cfg["teams"].Length), ini.Set("Teams", "Active", cfg["team"]), ini.Set("Teams", "Default", cfg["teamDefault"])
        for k, t in cfg["teams"] {
            ini.Set("Teams", "Element" k, t.element), ini.Set("Teams", "Game" k, t.game), ini.Set("Teams", "Name" k, t.name)
            WriteSlots(ini, k = 1 ? "Slot" : "T" k "Slot", t.slots)
            WriteBuild(ini, k = 1 ? "Build" : "T" k "Build", t.build)
        }
        ini.Drop("Spots")
        for name, list in cfg["spots"] {
            if !list.Length
                continue
            ini.Set("Spots", name, SpotsText(list))
        }
        ini.Drop("Fool")
        for i, v in cfg["foolCards"]
            ini.Set("Fool", "Card" i, v)
        ini.Drop("ShopRank")
        for i, v in cfg["shopRank"]
            ini.Set("ShopRank", "Item" i, v)
        ini.Drop("ShopOff")
        for name, v in cfg["shopOff"]
            if v
                ini.Set("ShopOff", name, 1)
        ini.Drop("Walks")
        for name, route in cfg["walks"]
            ini.Set("Walks", name, route)
        ini.Drop("Order")
        WriteOrder(ini)
        ini.Save()
    } catch as err {
        AddLog("Couldn't save settings: " err.Message)
    }
}

ClampInt(v, lo, hi, dflt) => IsInteger(v) ? Min(hi, Max(lo, Integer(v))) : dflt

#Include %A_ScriptDir%\Lib\FindText.ahk
#Include %A_ScriptDir%\Lib\OCR.ahk
#Include %A_ScriptDir%\Lib\JSON.ahk
#Include %A_ScriptDir%\Lib\WebView2\WebView2.ahk
