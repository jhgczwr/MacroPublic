global pauseGui := 0, pauseCardFor := 0, pauseCardFrom := 0
global PAUSE_CARD := A_ScriptDir "\UI\img\paused_card.png", PAUSE_CARD_W := 520, PAUSE_CARD_H := 227
global PAUSE_CARD_STAY := 1000, PAUSE_CARD_FADE := 350

PauseCardShow() {
    global pauseGui, pauseCardFor
    if pauseGui || pauseCardFor = pausedAt || !FileExist(PAUSE_CARD)
        return
    pauseCardFor := pausedAt
    try {
        if !WinExist(RBX) || WinGetMinMax(RBX) = -1 || WinGetMinMax(MG) = -1
            return
        WinGetClientPos &x, &y, &w, &h, RBX
        card := Gui("-Caption +ToolWindow +AlwaysOnTop -DPIScale +Owner" MG.Hwnd " +E0x08000000")
        pauseGui := card
        card.MarginX := 0, card.MarginY := 0
        card.AddPicture("x0 y0 w" PAUSE_CARD_W " h" PAUSE_CARD_H, PAUSE_CARD).OnEvent("Click", PauseCardClick)
        card.Show("x" (x + (w - PAUSE_CARD_W) // 2) " y" (y + (h - PAUSE_CARD_H) // 2) " w" PAUSE_CARD_W " h" PAUSE_CARD_H " Hide")
        WinSetTransparent 255, card.Hwnd
        card.Show("NA")
        SetTimer PauseCardFade, -PAUSE_CARD_STAY
    } catch
        PauseCardClose()
}

PauseCardFade() {
    global pauseCardFrom := A_TickCount
    SetTimer PauseCardStep, 15
}

PauseCardStep() {
    if !pauseGui
        return SetTimer(PauseCardStep, 0)
    left := 1 - (A_TickCount - pauseCardFrom) / PAUSE_CARD_FADE
    if left <= 0
        return PauseCardClose()
    try WinSetTransparent Round(255 * left), pauseGui.Hwnd
}

PauseCardClose() {
    global pauseGui
    SetTimer PauseCardFade, 0
    SetTimer PauseCardStep, 0
    if !pauseGui
        return false
    card := pauseGui, pauseGui := 0
    try card.Destroy()
    return true
}

PauseCardClick(*) {
    if !pauseGui
        return
    CoordMode "Mouse", "Screen"
    MouseGetPos &mx, &my
    try WinGetPos &x, &y, , , pauseGui.Hwnd
    catch
        return
    mx -= x, my -= y
    if my < 120 || my > 169
        return
    if mx >= 238 && mx <= 387
        TogglePause()
    else if mx >= 396 && mx <= 483
        StopMacro()
}
