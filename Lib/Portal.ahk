global PORTAL_COLS := [223, 297, 371, 445, 520, 594]
global PORTAL_MAX_TIER := 15
global portalsStarted := 0

PortalMode() => cfg.Has("mode") && cfg["mode"] = "Portal"
PORTAL_NAME() => cfg.Has("portalName") ? Trim(cfg["portalName"]) : ""
PORTAL_TIER() => cfg.Has("portalTier") && IsInteger(cfg["portalTier"]) ? Max(1, Min(PORTAL_MAX_TIER, Integer(cfg["portalTier"]))) : 1
PortalWhat() => (PORTAL_NAME() != "" ? PORTAL_NAME() : "any portal") (PORTAL_TIER() > 1 ? " T" PORTAL_TIER() "+" : "")

ItemsSquareUp() => ColorShare(15, 274, 59, 318, (r, g, b) => g >= 170 && r <= 140 && b <= 120) >= 0.18
    && ColorShare(15, 220, 59, 259, (r, g, b) => r >= 220 && g >= 150 && b <= 90) >= 0.18

InventoryUp() => ColorShare(180, 217, 238, 231, (r, g, b) => b >= 200 && g >= 170 && r <= 120) >= 0.4
    && ColorShare(246, 217, 302, 231, (r, g, b) => r >= 220 && g >= 170 && b <= 90) >= 0.2
    && ColorShare(310, 217, 366, 231, (r, g, b) => r >= 220 && g >= 170 && b <= 90) >= 0.2

PortalTierOf(txt) {
    static fix := Map("O", "0", "o", "0", "I", "1", "l", "1", "|", "1", "!", "1", "S", "5", "s", "5", "B", "8", "Z", "2", "z", "2", "A", "4", "g", "9", "q", "9")
    if !RegExMatch(Trim(txt), "^[\[\(\{|Il1!]?\s*[Tt]\s*([0-9OoIlSsBZzAgq|!]{1,2})\s*[\]\)\}|Il1!J]?$", &m)
        return 0
    n := ""
    loop parse m[1]
        n .= IsDigit(A_LoopField) ? A_LoopField : fix.Has(A_LoopField) ? fix[A_LoopField] : ""
    if n = ""
        return 0
    v := Integer(n)
    if v > PORTAL_MAX_TIER && StrLen(n) = 2
        v := Integer(SubStr(n, 1, 1))
    return v >= 1 && v <= PORTAL_MAX_TIER ? v : 0
}

PortalColumn(x) {
    for i, cx in PORTAL_COLS
        if Abs(x - cx) <= 30
            return i
    return 0
}

PortalCards(&sig := "") {
    cards := [], sig := ""
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            res := OCR.FromRect(ox + 185, oy + 240, 455, 190, OcrLang(), tf)
            for wd in res.Words {
                wx := 185 + wd.x + wd.w / 2, wy := 240 + wd.y + wd.h / 2
                sig .= wd.Text "@" Round(wx) "," Round(wy) " "
                if !(t := PortalTierOf(wd.Text)) || !(col := PortalColumn(wx + 22))
                    continue
                cy := Round(wy + 22), dup := false
                for c in cards
                    if c.col = col && Abs(c.y - cy) < 30
                        dup := true
                if !dup
                    cards.Push({x: PORTAL_COLS[col], y: cy, col: col, tier: t})
            }
        }
    }
    i := 2
    while i <= cards.Length {
        c := cards[i], j := i - 1
        while j >= 1 && (cards[j].y - c.y > 15 || (Abs(cards[j].y - c.y) <= 15 && cards[j].x > c.x)) {
            cards[j + 1] := cards[j]
            j--
        }
        cards[j + 1] := c
        i++
    }
    return cards
}

PortalFirstCardThere() => ColorShare(197, 262, 249, 314, (r, g, b) => Max(r, g, b) >= 120) >= 0.25

PortalFindCard(&card, &seen := "") {
    want := PORTAL_TIER(), seen := "", tiers := Map()
    ScrollAt(410, 330, -15)
    Wait(700)
    prev := "~"
    loop 20 {
        Stale()
        cards := PortalCards(&sig)
        for c in cards {
            tiers[c.tier] := true
            if c.y < 262 || c.y > 400
                continue
            if c.tier >= want {
                card := c
                return true
            }
        }
        if want <= 1 && A_Index = 1 && PortalFirstCardThere() {
            card := {x: PORTAL_COLS[1], y: 287, col: 1, tier: 0}
            return true
        }
        if sig = prev
            break
        prev := sig
        if sig != ""
            ScrollAt(410, 330, 1)
        Wait(600)
    }
    for t in tiers
        seen .= (seen = "" ? "T" : ", T") t
    return false
}

PortalMenuButton(kind, &bx := 0, &by := 0) {
    use := kind = "Use"
    try {
        WinGetClientPos &ox, &oy, , , RBX
        Fresh()
        scr := FindText()
        xs := [], ys := []
        py := use ? 110 : 240
        while py <= 560 {
            from := 0, last := -99, n := 0, bestW := 0, bestX := 0, bestN := 0
            px := 120
            while px <= 704 {
                hit := false
                if px <= 700 {
                    col := scr.GetColor(ox + px, oy + py, 0) & 0xFFFFFF
                    r := (col >> 16) & 0xFF, g := (col >> 8) & 0xFF, b := col & 0xFF
                    hit := use ? (g >= 180 && r <= 140 && b <= 90) : (b >= 190 && r <= 100 && g >= 95 && g <= 190)
                }
                if hit {
                    if px - last > 30
                        from := px, n := 0
                    last := px, n++
                } else if last > 0 && px - last > 30 && from {
                    if last - from > bestW
                        bestW := last - from, bestX := (from + last) // 2, bestN := n
                    from := 0
                }
                px += 2
            }
            if bestW >= 90 && bestW <= 150 && bestN * 4 >= bestW && (!use || PortalRedBelow(scr, ox, oy, bestX, py))
                xs.Push(bestX), ys.Push(py)
            py += 2
        }
        if xs.Length < 4
            return false
        bx := MiddleOf(xs), by := MiddleOf(ys) + 2
        return true
    }
    return false
}

PortalRedBelow(scr, ox, oy, x, y) {
    k := 16
    while k <= 34 {
        for d in [-30, 0, 30] {
            col := scr.GetColor(ox + x + d, oy + y + k, 0) & 0xFFFFFF
            if ((col >> 16) & 0xFF) >= 180 && ((col >> 8) & 0xFF) <= 60 && (col & 0xFF) <= 60
                return true
        }
        k += 2
    }
    return false
}

PortalMenuClick(prefer) {
    other := prefer = "Use" ? "Select" : "Use"
    for kind in [prefer, other]
        if PortalMenuButton(kind, &bx, &by) {
            Clk(bx, by)
            return kind
        }
    for kind in [prefer, other]
        if OcrFindWord(120, 100, 580, 480, kind = "Use" ? "i)^use$" : "i)^se[l1I]ect$", &bx, &by) {
            Clk(bx, by)
            return kind
        }
    for kind in [prefer, other]
        if FT(&bx, &by, 120, 100, 700, 580, 0.1, 0.1, kind = "Use" ? UsePortal : SelectPortal) {
            Clk(bx, by)
            return kind
        }
    return ""
}

PortalsTab() {
    Step("portals: Portals tab")
    if OcrFindWord(240, 210, 335, 28, "i)^p[o0]r[t+]a[l1I]", &tx, &ty)
        Clk(tx, ty)
    else
        Clk(536, 223)
    Wait(700)
    Stale()
}

PortalSearch(text) {
    Step("portals: searching " (text != "" ? "'" text "'" : "(all portals)"))
    Clk(496, 186)
    Wait(400)
    Keys("^a{BackSpace}")
    Keys("{End}{BackSpace 40}")
    Wait(200)
    loop parse text {
        SendText A_LoopField
        Sleep 80
    }
    Wait(300)
    Keys("{Enter}")
    Wait(900)
    Stale()
}

PortalCloseInventory() {
    if InventoryUp() {
        Clk(664, 190)
        Wait(600)
    }
}

PortalStartButton(&sx := 0, &sy := 0) {
    if OcrFindWord(150, 120, 500, 420, "i)^start$", &sx, &sy)
        && ColorShare(sx - 32, sy - 9, sx + 32, sy + 9, (r, g, b) => g >= 170 && r <= 150 && b <= 120) >= 0.2
        return true
    if SummerStartUp() {
        sx := 401, sy := 462
        return true
    }
    return false
}

StartPortal() {
    Step("lobby: opening Items")
    AddLog("In the lobby, opening a portal: " PortalWhat())
    CloseChat()
    ClosePopups()
    loop 3 {
        if InventoryUp()
            break
        Clk(37, 296)
        WaitFor(() => InventoryUp(), 3000, 250)
    }
    if !InventoryUp() {
        AddLog("Portals: the Items window didn't open. Send Logs\portal_items_....bmp in Discord")
        SaveDebugShot("portal_items")
        Wait(3000)
        return false
    }
    return PortalChoose("Use")
}

PortalChoose(want) {
    global portalsStarted
    PortalsTab()
    PortalSearch(PORTAL_NAME())
    got := ""
    loop 2 {
        Step("portals: looking for " PortalWhat())
        if !PortalFindCard(&card, &seen)
            return PortalNoneLeft(seen)
        Clk(card.x, card.y)
        Wait(800)
        Stale()
        if (got := PortalMenuClick(want)) != ""
            break
        if A_Index = 2 {
            AddLog("Portals: the portal's menu didn't show a " want " button. Send Logs\portal_menu_....bmp in Discord")
            SaveDebugShot("portal_menu")
            PortalCloseInventory()
            return false
        }
        AddLog("Portals: no " want " button after clicking the portal, trying again")
        PortalsTab()
    }
    portalsStarted++
    AddLog("Portals: " got " on " (card.tier ? "T" card.tier : "the first") " " (PORTAL_NAME() != "" ? PORTAL_NAME() : "portal")
        . " (" portalsStarted " this session)")
    Wait(800)
    Stale()
    return got = "Use" ? PortalOpenAndStart() : PortalAfterSelect()
}

PortalOpenAndStart() {
    Step("portals: Open (Friends Only)")
    t0 := A_TickCount
    while A_TickCount - t0 < 5000 && !OpenPortalRow() {
        Wait(250)
        Stale()
    }
    if !OpenPortalFriends()
        AddLog("Portals: no 'Open Portal?' window after Use, looking for Start")
    return PortalStart()
}

PortalStart() {
    Step("portals: Start")
    t0 := A_TickCount, away := 0
    while A_TickCount - t0 < 60000 {
        Stale()
        if OpenPortalFriends()
            continue
        if FoolJoinUp() {
            PlayHere()
            Wait(1000)
            continue
        }
        if PortalStartButton(&sx, &sy) {
            Clk(sx, sy)
            away := 0
            Wait(1500)
            continue
        }
        if !ItemsSquareUp() && !InventoryUp() {
            if ++away >= 2
                break
        } else
            away := 0
        Wait(400)
    }
    if away < 2 {
        AddLog("Portals: the portal didn't start within a minute. Send Logs\portal_start_....bmp in Discord")
        SaveDebugShot("portal_start")
        PortalCloseInventory()
        return false
    }
    AddLog("Portal started: " PortalWhat())
    LoadStage()
    return true
}

PortalNext() {
    if ChallengeLeave()
        return
    if InventoryUp()
        return PortalChoose("Select")
    Step("portals: Pick Next Portal")
    loop 3 {
        Stale()
        if FindOpenDungeon(&bx, &by)
            Clk(bx, by)
        else if OcrFindWord(380, 85, 220, 50, "i)^pick$", &bx, &by)
            Clk(bx + 40, by)
        else
            Clk(490, 113)
        if WaitFor(() => InventoryUp(), 5000, 250)
            return PortalChoose("Select")
    }
    AddLog("Portals: the Items window didn't open after Pick Next Portal. Send Logs\portal_next_....bmp in Discord")
    SaveDebugShot("portal_next")
}

PortalAfterSelect() {
    Step("portals: waiting for the next portal")
    t0 := A_TickCount, gone := 0, closed := false
    while A_TickCount - t0 < 90000 {
        Stale()
        if OpenPortalFriends()
            continue
        if PortalStartButton(&sx, &sy) {
            Clk(sx, sy)
            gone := 0
            Wait(1500)
            continue
        }
        inv := InventoryUp()
        if inv && !closed && A_TickCount - t0 > 8000 {
            closed := true
            PortalCloseInventory()
            continue
        }
        if inv || FindOpenDungeon(&bx, &by) {
            gone := 0
            Wait(500)
            continue
        }
        if ++gone >= 2
            break
        Wait(300)
    }
    if gone < 2 {
        AddLog("Portals: the next portal didn't start within 1.5 minutes. Send Logs\portal_select_....bmp in Discord")
        SaveDebugShot("portal_select")
        return false
    }
    AddLog("Next portal started: " PortalWhat())
    LoadStage()
    return true
}

PortalNoneLeft(seen) {
    what := PortalWhat()
    why := seen != "" ? " (tiers seen: " seen ")" : " (no tier tags could be read: if there are portals, send Logs\portal_none_....bmp in Discord)"
    AddLog("Portals: no " what " left in your items" why ". Stopping")
    SaveDebugShot("portal_none")
    SendWebhook("Portals: none left", "No " what " left in your items. " Summary(), 0xF59E0B)
    Notify("No " what " left", "bad")
    PortalCloseInventory()
    StopMacro()
    Chk()
    return false
}

PortalTick() {
    global idleSince
    if !PortalMode()
        return false
    if InventoryUp() {
        idleSince := 0
        PortalChoose(ItemsSquareUp() ? "Use" : "Select")
        return true
    }
    if !ItemsSquareUp()
        return false
    idleSince := 0
    if OpenPortalRow() || PortalStartButton() {
        PortalStart()
        return true
    }
    if ChallengeLobby()
        StartChallenge()
    else
        StartPortal()
    return true
}
