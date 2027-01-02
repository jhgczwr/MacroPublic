#Requires AutoHotkey v2.0

global ND_VIEW := [154, 188, 484, 386]
global ndIntro := true, ndBack := false, ndLostAt := 0, ndLosses := 0, ndKeys := "", ndCoins := "", ndShopped := false, ndShrined := false
global ndMark := "", ndTook := "", ndBlind := false, ndGave := []

NewDungeonsMode() => cfg.Has("mode") && cfg["mode"] = "NewDungeons"
ND_ROOMS() => ["Normal Chest Room", "Battle Room", "Shrine", "Floor Boss", "Vault", "Key Room", "Treasure Room", "Coin Room", "Star Room", "Lotus Garden", "Secret Room", "Forge", "Cursed Room", "Shop"]

NdRoomsText(v) {
    out := "", have := Map()
    for part in StrSplit(v, ",", " ") {
        off := SubStr(part, 1, 1) = "-", name := off ? SubStr(part, 2) : part
        if name != "" && !IndexOf(ND_ROOMS(), name)
            return NdRoomsText("")
        if name != "" && !have.Has(name)
            have[name] := true, out .= (out = "" ? "" : ",") (off ? "-" : "") name
    }
    for name in ND_ROOMS()
        if !have.Has(name)
            out .= (out = "" ? "" : ",") name
    return out
}

NdRank(name, &off := false) {
    if name = "Hidden Room"
        name := "Battle Room"
    for i, part in StrSplit(NdRoomsText(cfg.Get("ndRooms", "")), ",") {
        off := SubStr(part, 1, 1) = "-"
        if (off ? SubStr(part, 2) : part) = name
            return i
    }
    off := false
    return ND_ROOMS().Length + 1
}

NdRoomOf(txt) {
    static words := [["Treasure Room", "tr?eas|reasur"], ["Vault", "vau[l1i]|[ \]]ault"], ["Star Room", "\bstar +r"], ["Rare Chest Room", "rare *ches"], ["Normal Chest Room", "(normal *)?ches[t+]"], ["Key Room", "\bke[yv] *r"],
        ["Lotus Garden", "lotus|garden"], ["Secret Room", "secret"], ["Forge", "\bforge"], ["Coin Room", "\bc[o0][il1]n"], ["Floor Boss", "\bboss"],
        ["Battle Room", "batt|attle"], ["Cursed Room", "\bcurse"], ["Shrine", "shr[il1]n"], ["Shop", "\bsh[o0]p"], ["Crossroads", "cross|roads"],
        ["Locked Path", "lock\w* *path"], ["Empty Room", "emp[t+]y"], ["Unknown Room", "unknow"], ["Select a Room", "select"], ["Start", "\bstart"]]
    if RegExMatch(txt, "i)hidd[eo]|[il1]dden|of *the *l[o0]st")
        return "Hidden Room"
    best := "", at := 9999
    for w in words
        if (p := RegExMatch(txt, "i)" w[2])) && p < at
            best := w[1], at := p
    return best
}

NdItemList(file := "newdungeon_items.txt") {
    static lists := Map()
    if lists.Has(file)
        return lists[file]
    list := lists[file] := []
    try loop read A_ScriptDir "\Lib\" file {
        f := StrSplit(A_LoopReadLine, "|", " `r")
        if f.Length < 3 || StrLen(f[3]) != 900
            continue
        dots := []
        loop 150
            dots.Push(Integer("0x" SubStr(f[3], A_Index * 6 - 5, 6)))
        list.Push({id: f[1], name: f[2], dots: dots})
    }
    return list
}

NdItemAt(file := "newdungeon_items.txt", x := 548, y := 252, tries := 70, least := 25, sizes := 0) {
    best := 0
    try {
        scr := NdPixels(&ox, &oy)
        for size in sizes ? sizes : [1]
        for item in NdItemList(file)
            loop tries {
                mx := x + Mod(A_Index - 1, 5) - 2, my := y + (A_Index - 1) // 5 - 2, sum := 0
                for i, want in item.dots {
                    NdRgb(scr, ox + mx + Round(Mod(i - 1, 15) * 2 * size), oy + my + Round((i - 1) // 15 * 2 * size), &r, &g, &b)
                    sum += Abs(r - (want >> 16 & 0xFF)) + Abs(g - (want >> 8 & 0xFF)) + Abs(b - (want & 0xFF))
                    if sum > least * 450
                        break
                }
                if sum / 450 < least
                    best := item, least := sum / 450
            }
    }
    return best
}

NdItemsText(v) => SubStr(RegExReplace(v, "[^a-z0-9_,]"), 1, 2000)
NdItemOff(id) => InStr("," cfg.Get("ndItemsOff", "") ",", "," id ",") ? true : false
NdUseless(id) => id = "great_tomb_ring" && cfg.Get("ndCurseUnits", 0) && IndexOf(NdHaveList(), "Curse of the Summoner") ? true : false
NdNotWanted(c) => c.name = "Treasure Room" && c.HasOwnProp("item") && IsObject(c.item) && (NdUseless(c.item.id) || cfg.Get("ndOnlyWanted", 0) && NdItemOff(c.item.id))

NdUnsure(c) => cfg.Get("ndOnlyWanted", 0) && (c.name = "Hidden Room" || c.name = "Treasure Room" && (!c.HasOwnProp("item") || !IsObject(c.item) || c.item.id = "unknown" || c.item.id = "hidden_treasure"))

NdKeyMin() => ClampInt(cfg.Get("ndKeyMin", 1), 1, 20, 1)
NdKeyRoomsText(v) {
    out := ""
    for name in ND_ROOMS()
        if InStr("," v ",", "," name ",")
            out .= (out = "" ? "" : ",") name
    return out
}
NdKeyAlways(name) => InStr("," cfg.Get("ndKeyRooms", "") ",", "," name ",") ? true : false
NdFreeKey(by) {
    static shape := "..#..........................#...#...#####....................#..#...#####.....................##....#.....#.##...##.....##....##....####..####.##.##..##.##...##....####..##...#####..#####...##....#.....#....##.....#.......##....#.....#....###.#..##......##....#.....#......##....###....#.#.............................#.#............................#...#..........................#.."
    on := Map(), right := 0, top := 999
    try {
        scr := NdPixels(&ox, &oy)
        loop 25 {
            y := by - 13 + A_Index
            loop 100 {
                x := 511 + A_Index
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                if Min(r, g, b) >= 200
                    on[y * 1000 + x] := 1, right := Max(right, x), top := Min(top, y)
            }
        }
    }
    if on.Count < 20
        return false
    loop 9 {
        dx := Mod(A_Index - 1, 3) - 1, dy := (A_Index - 1) // 3 - 1, off := 0, all := 0
        loop parse shape {
            p := A_LoopField = "#", q := on.Has((top + dy + (A_Index - 1) // 32) * 1000 + right - 31 + dx + Mod(A_Index - 1, 32))
            off += p != q, all += p || q
        }
        if off / all <= 0.3
            return true
    }
    return false
}
NdIsFree(c) => c.HasOwnProp("free") && c.free
NdLastFloor() {
    marks := [Map(), Map()], left := [999, 999]
    try {
        scr := NdPixels(&ox, &oy)
        loop 16 {
            y := 157 + A_Index
            for i, from in [224, 241]
                loop i = 1 ? 9 : 10 {
                    x := from - 1 + A_Index
                    NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                    if Min(r, g, b) >= 150
                        marks[i][y * 1000 + x] := 1, left[i] := Min(left[i], x)
                }
        }
    }
    if marks[1].Count < 12 || marks[2].Count < 12
        return false
    same := 0
    for p in marks[1]
        same += marks[2].Has(p - left[1] + left[2])
    all := marks[1].Count + marks[2].Count - same
    return (all - same) / all <= 0.32
}
NdSpendKeys(rooms, kept) {
    out := [], bossAt := NdRank("Floor Boss")
    for c in rooms {
        rank := NdRank(c.name, &off)
        if off || NdNotWanted(c)
            continue
        if c.what != "Unlock" {
            if c.name != "Floor Boss" && rank < bossAt && !(c.name = "Shop" && NdShopPoor())
                return []
        } else if c.name = "Vault"
            return []
        else
            out.Push(c)
    }
    for c in kept {
        NdRank(c.name, &off)
        if !off && !NdNotWanted(c)
            out.Push(c)
    }
    have := IsInteger(ndKeys) ? Integer(ndKeys) : 0, can := []
    for c in out
        if NdIsFree(c) || have >= (c.HasOwnProp("locks") && c.locks = 2 ? 2 : 1)
            can.Push(c)
    return can
}
NdLastWay(rooms) {
    out := []
    for c in rooms {
        NdRank(c.name, &off)
        if !off && !NdNotWanted(c) && (NdIsFree(c) || IsInteger(ndKeys) && ndKeys >= NdKeyMin())
            out.Push(c)
    }
    return out
}
NdMayUnlock(c) {
    if c.HasOwnProp("lastWay")
        return true
    if NdNotWanted(c) || NdUnsure(c)
        return false
    if NdKeyAlways(c.name)
        return true
    NdRank(c.name, &off)
    return !off && (NdKeyMin() <= 1 || IsInteger(ndKeys) && ndKeys >= NdKeyMin())
}

NdKeyFirst(rooms) {
    always := false, out := []
    for c in rooms
        always := always || c.what = "Unlock" && NdKeyAlways(c.name)
    for c in rooms
        if !always || c.what != "Unlock" || NdKeyAlways(c.name)
            out.Push(c)
    return out
}

NdUnlock(c, known) {
    loop 2 {
        AddLog("NewDungeons: " (NdIsFree(c) ? "unlocking for free: the " : "using a Room Key on the ") NdName(c))
        Clk(c.bx, c.by)
        RbxMove(565, 200)
        if WaitFor(() => (Stale(), (b := NdButton()) != "" && b != "Unlock"), 4000, 250)
            break
        if NdButton() != "Unlock"
            break
    }
    Wait(500)
    Stale()
    if NdButton() = "Unlock" {
        NdStop("unlock", "the " NdName(c) " didn't unlock")
        return false
    }
    NdRead(c)
    NdReadKeys()
    for , o in known
        if o.HasOwnProp("what") && o.what = "Unlock"
            o.DeleteProp("what")
    return true
}

NdBanGold(r, g, b) => r >= 170 && g >= 120 && b <= 120
NdWordAt(shape, w, x0, y0, up, down) {
    h := StrLen(shape) // w, on := Map(), rows := Map()
    try {
        scr := NdPixels(&ox, &oy)
        loop up + down + h {
            y := y0 - up - 1 + A_Index
            loop w + 4 {
                x := x0 - 3 + A_Index
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                if NdBanGold(r, g, b)
                    on[y * 1000 + x] := 1, rows[y] := rows.Get(y, 0) + 1
            }
        }
        want := 0
        loop parse shape
            want += A_LoopField = "#"
        loop (up + down + 1) * 5 {
            dx := Mod(A_Index - 1, 5) - 2, dy := (A_Index - 1) // 5 - up, off := 0, all := 0, near := 0
            loop h
                near += rows.Get(y0 + dy + A_Index - 1, 0)
            if near < want // 2
                continue
            loop parse shape {
                p := A_LoopField = "#", q := on.Has((y0 + dy + (A_Index - 1) // w) * 1000 + x0 + dx + Mod(A_Index - 1, w))
                off += p != q, all += p || q
            }
            if off / all <= 0.45
                return true
        }
    }
    return false
}
NdVaultTitle() => NdWordAt("###....##...........................###.........##...###....##............................##.........##...##.....##............................##.........##...##.....##....######...##.....##......##......##########.....##.........##..##.....##......##.........##.....##..##..........##..##.....##......##.........##.....######.....#######..##.....##......##.........##......####....##.....##..##.....##......##.........##......####......#....##...#.....##......##.........##.......#........#######...########...########......##...", 53, 535, 206, 12, 16)
global ndBanList := [], ndBanMiss := false
NdBanSlash(r, g, b) => r >= 170 && g <= 110 && b >= 40 && b <= 125 && r - Max(g, b) >= 75

NdBans() {
    global ndBanMiss := false
    out := [], px := Map(), red := Map(), gold := Map(), spots := []
    try {
        scr := NdPixels(&ox, &oy)
        loop 92 {
            x := 548 + A_Index
            loop 92 {
                y := 274 + A_Index
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                px[x * 1000 + y] := [r, g, b]
                if NdBanSlash(r, g, b)
                    red[x * 1000 + y] := 1
            }
        }
        for at in red {
            x := at // 1000, y := Mod(at, 1000), k := 0, side := 0
            if x < 552 || x > 625 || y < 286 || y > 349
                continue
            while k < 18 && (red.Has(at + k * 1001) || red.Has(at + k * 1001 - 1) || red.Has(at + k * 1001 + 1))
                side += red.Has(at + k * 1001 + 5000) || red.Has(at + k * 1001 - 5000), k++
            if k < 10 || side > 2
                continue
            cx := x + k // 2, cy := y + k // 2
            if !gold.Has(cy)
                gold[cy] := NdBanWord(scr, ox, oy, cy)
            if !gold[cy]
                continue
            for one in spots
                if Abs(one.x - cx) <= 7 {
                    if k > one.k
                        one.x := cx, one.y := cy, one.k := k
                    continue 2
                }
            spots.Push({x: cx, y: cy, k: k})
        }
    }
    for one in spots
        if (name := NdBanElement(px, red, one.x, one.y)) = ""
            ndBanMiss := true
        else if !IndexOf(out, name)
            out.Push(name)
    return out
}

NdBanWord(scr, ox, oy, cy) {
    word := 0, past := 0
    loop 61 {
        x := 497 + A_Index
        loop 13 {
            NdRgb(scr, ox + x, oy + cy - 7 + A_Index, &r, &g, &b)
            if NdBanGold(r, g, b)
                word += x < 546, past += x > 548
        }
    }
    return word >= 40 && past < 4
}

NdBanElement(px, red, cx, cy) {
    n := 0, dim := 0, rs := 0, gs := 0, bs := 0
    loop 289 {
        x := cx - 8 + Mod(A_Index - 1, 17), y := cy - 8 + (A_Index - 1) // 17
        if !px.Has(x * 1000 + y)
            continue
        c := px[x * 1000 + y], near := false
        dim += Abs(x - cx - y + cy) > 2 && (x - cx) ** 2 + (y - cy) ** 2 <= 72 && c[3] >= 48 && c[3] < 150 && c[3] - c[2] >= 14 && c[3] >= c[1] + 8 && Abs(c[1] - c[2]) <= 22
        if Max(c*) < 105 || Max(c*) - Min(c*) < 35
            continue
        loop 9
            near := near || red.Has((x + Mod(A_Index - 1, 3) - 1) * 1000 + y + (A_Index - 1) // 3 - 1)
        if !near
            n++, rs += c[1], gs += c[2], bs += c[3]
    }
    if n < 25 && dim >= 25
        return "Dark"
    return n < 8 ? "" : NdElementOf(rs / n, gs / n, bs / n)
}

NdElementOf(r, g, b) {
    hi := Max(r, g, b), lo := Min(r, g, b), d := hi - lo
    if d <= 0
        return ""
    h := hi = r ? 60 * (g - b) / d : hi = g ? 120 + 60 * (b - r) / d : 240 + 60 * (r - g) / d
    h := h < 0 ? h + 360 : h
    if h >= 300 && h < 345
        return "Rose"
    if h < 45 || h >= 345
        return "Fire"
    if h < 75
        return "Light"
    if h < 165
        return "Air"
    if h < 228
        return h < 198 || d / hi < 0.7 ? "Storm" : "Aqua"
    return "Dark"
}

NdElemText(v) {
    out := "", part := StrSplit(v, ",")
    loop 6
        out .= (A_Index = 1 ? "" : ",") (part.Has(A_Index) && IndexOf(ELEMENTS, Trim(part[A_Index])) ? Trim(part[A_Index]) : "")
    return out
}

NdElemIcons() {
    static list := 0
    if IsObject(list)
        return list
    list := []
    try loop read A_ScriptDir "\Lib\newdungeon_elemicons.txt" {
        f := StrSplit(A_LoopReadLine, "|", " `r")
        if f.Length < 3 || StrLen(f[2]) != 289 || StrLen(f[3]) != 289
            continue
        one := {name: f[1], on: [], off: []}
        loop 289 {
            if SubStr(f[2], A_Index, 1) = "1"
                one.on.Push(A_Index)
            if SubStr(f[3], A_Index, 1) = "1"
                one.off.Push(A_Index)
        }
        list.Push(one)
    }
    return list
}

NdCardLook(px, w) {
    out := []
    loop 6 {
        cx := 10 + (A_Index - 1) * 64, gold := 0, hue := []
        loop 11 {
            row := 17 + A_Index
            loop 28 {
                c := NumGet(px, (row * w + cx - 9 + A_Index) * 4, "UInt")
                gold += (c >> 16 & 0xFF) > 190 && (c >> 8 & 0xFF) > 140 && (c & 0xFF) < 90
            }
        }
        if gold < 12 {
            out.Push("?")
            continue
        }
        loop 289 {
            c := NumGet(px, ((1 + (A_Index - 1) // 17) * w + cx + 2 + Mod(A_Index - 1, 17)) * 4, "UInt")
            r := c >> 16 & 0xFF, g := c >> 8 & 0xFF, b := c & 0xFF, hi := Max(r, g, b)
            hue.Push(hi >= 85 && hi - Min(r, g, b) >= 40 ? NdElementOf(r, g, b) : "")
        }
        best := "", most := 0.45
        for one in NdElemIcons() {
            hit := 0, miss := 0
            for i in one.on
                hit += hue[i] = one.name
            for i in one.off
                miss += hue[i] = one.name
            like := hit / one.on.Length - miss / one.off.Length
            if like >= most
                most := like, best := one.name
        }
        out.Push(best)
    }
    return out
}

NdElemRead(looks := 20) {
    votes := [], seen := [0, 0, 0, 0, 0, 0], cards := 0
    loop 6
        votes.Push(Map())
    loop looks {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            for i, el in NdCardLook(ChestGrab(ox + 240, oy + 530, 350, 30), 350)
                if el != "?" {
                    seen[i]++
                    if el != ""
                        votes[i][el] := votes[i].Get(el, 0) + 1
                }
        }
        Sleep 120
    }
    for n in seen
        cards += n >= looks / 2
    return {cards: cards, text: NdElemVote(votes, seen)}
}

NdElemVote(votes, seen) {
    out := ""
    for i, vote in votes {
        best := "", most := Max(2, seen[i] * 0.25)
        for el, n in vote
            if n >= most
                best := el, most := n + 0.5
        out .= (i = 1 ? "" : ",") best
    }
    return out
}

NdElemDetect() {
    static busy := false
    if busy
        return
    if !WindowOk() {
        Notify("Press F1 first, so Roblox is in the macro's window", "bad")
        return
    }
    busy := true
    try got := NdElemRead()
    finally
        busy := false
    if !got.cards {
        Notify("Couldn't see your unit bar. Close any window that covers it, then try again", "bad")
        return
    }
    cfg["ndSlotElems"] := NdElemText(got.text), list := ""
    for i, el in StrSplit(cfg["ndSlotElems"], ",")
        list .= (list = "" ? "" : ", ") i " " (el = "" ? "none" : el)
    SaveConfig()
    UI("ndElems", cfg["ndSlotElems"])
    AddLog("NewDungeons: Team Element found on your unit cards: " list)
    Notify("Found: " list, "ok")
}

NdSlotBan(slot) {
    if !ndBanList.Length || !IsInteger(slot) || slot < 1 || slot > 6
        return ""
    el := StrSplit(NdElemText(cfg.Get("ndSlotElems", "")), ",")[slot]
    return el != "" && IndexOf(ndBanList, el) ? el " is banned here" : ""
}

NdReadBans() {
    global ndBanList := NdBans()
    if ndBanMiss || IndexOf(ndBanList, "Fire") || IndexOf(ndBanList, "Storm") || IndexOf(ndBanList, "Dark")
        NdScreen("banned")
    if ndBanMiss
        AddLog("NewDungeons: couldn't read one of the banned elements")
    if !ndBanList.Length
        return
    list := "", skip := ""
    for el in ndBanList
        list .= (list = "" ? "" : ", ") el
    loop 6
        if NdSlotBan(A_Index) != ""
            skip .= (skip = "" ? "" : ", ") A_Index
    AddLog("NewDungeons: banned here: " list (skip = "" ? "" : ". Skipping slot " skip))
}

NdBanned() {
    if NdWordAt("####....##..#...#.#...#.#####.####.....#...#..#.#..#...#.#...#.#.....#..#....##...#.#...#.###.#.###.#.#.....#...#....##..#.#...#.#####.#####.####..#...#....#...#.#####.#..##.#..##.#.....#..#....#####..#...#.#...#.#...#.#####.####.....", 39, 499, 329, 40, 12)
        return true
    for tf in [{scale: 4, grayscale: true}, {scale: 3}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            if RegExMatch(OCR.FromRect(ox + 494, oy + 290, 60, 56, OcrLang(), tf).Text, "i)bann|anned")
                return true
        }
    }
    return false
}

NdTitle() {
    if NdItemAt("newdungeon_titles.txt", 501, 204, 115, 14)
        return "Hidden Room"
    if NdVaultTitle()
        return "Vault"
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}, {scale: 2}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 492, oy + 186, 144, 62, OcrLang(), tf).Text
            if (name := NdRoomOf(RegExReplace(txt, "\s+", " "))) != ""
                return name
        }
    }
    for tf in [{scale: 4, grayscale: true}, {scale: 4, grayscale: true, invertcolors: true}, {scale: 3}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 492, oy + 202, 144, 20, OcrLang(), tf).Text
            if (name := NdRoomOf(RegExReplace(txt, "\s+", " "))) != ""
                return name
        }
    }
    return ""
}

NdRed(r, g, b) => r >= 130 && g <= 50 && b <= 60
NdYellow(r, g, b) => r >= 190 && g >= 150 && b <= 70
NdCyan(r, g, b) => r <= 110 && g >= 170 && b >= 170
NdGreen(r, g, b) => g >= 170 && r <= 130 && b <= 80
NdPurple(r, g, b) => b >= 180 && r >= 90 && r <= 200 && g <= 130

NdMapUp() => ColorShare(300, 429, 388, 435, NdRed) >= 0.5 && ColorShare(412, 429, 500, 435, NdYellow) >= 0.5
NdMenuUp() => ColorShare(240, 431, 320, 449, NdCyan) >= 0.3 && ColorShare(348, 429, 452, 453, NdGreen) >= 0.1
    && ColorShare(480, 431, 560, 449, NdPurple) >= 0.3

NdLeaveAsk(&by := 0) => NdShopUp() && NdAskUp(&by, NdRed)
NdSecretUp(&by := 0) => NdAskUp(&by, NdRed, 400, 430)
NdAskUp(&by := 0, second := NdCyan, from := 290, to := 410) {
    try {
        scr := NdPixels(&ox, &oy)
        rows := 0, y := from
        while y <= to {
            left := 0, right := 0
            loop 17 {
                NdRgb(scr, ox + 250 + A_Index * 8, oy + y, &r, &g, &b)
                left += NdGreen(r, g, b)
            }
            if left >= 12
                loop 17 {
                    NdRgb(scr, ox + 404 + A_Index * 8, oy + y, &r, &g, &b)
                    right += second(r, g, b)
                }
            rows := left >= 12 && right >= 12 ? rows + 1 : 0
            if rows = 3 {
                by := y + 12
                return true
            }
            y += 2
        }
    }
    return false
}

ND_PANEL() => [13, 275, 190, 480]
NdViewUp() => ColorShare(60, 455, 144, 461, NdYellow) >= 0.8

NdOrange(r, g, b) => r >= 190 && g >= 70 && g <= 165 && b <= 70

NdDimGreen(r, g, b) => g >= 45 && g <= 150 && g >= r + 35 && g >= b + 35

NdButtonGreen(r, g, b) => g >= 140 && g >= r + 70 && g >= b + 90

NdButton(&bx := 0, &by := 0) {
    battle := 0, green := 0, dim := 0, sum := 0, first := 999, last := 0
    try {
        scr := NdPixels(&ox, &oy)
        y := 330
        while y <= 400 {
            o := 0, n := 0, d := 0, x := 496
            while x <= 630 {
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                o += NdOrange(r, g, b), n += NdButtonGreen(r, g, b), d += NdDimGreen(r, g, b), x += 4
            }
            if Max(o, n) >= 10 {
                battle += o >= n, green += n > o, sum += y
                if n > o
                    first := Min(first, y), last := Max(last, y)
            } else if d >= 10
                dim++
            y += 3
        }
        if battle + green >= 4 {
            bx := 562, by := Round(sum / (battle + green))
            if battle >= green
                return "Battle"
            left := 999, right := 0, y := first + 3
            while y <= last - 3 {
                x := 518
                while x <= 606 {
                    NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                    if Min(r, g, b) >= 190
                        left := Min(left, x), right := Max(right, x)
                    x++
                }
                y++
            }
            wl := 999, wr := 0, x := 496
            while x <= 630 {
                NdRgb(scr, ox + x, oy + first, &r, &g, &b)
                if NdButtonGreen(r, g, b)
                    wl := Min(wl, x), wr := Max(wr, x)
                x++
            }
            part := (right - left) / Max(wr - wl, 1)
            return part >= 0.6 ? "Unlock" : part >= 0.44 ? "Reveal" : "Enter"
        }
    }
    return dim >= 4 ? "Dim" : ""
}

NdOverUp() => ColorShare(236, 105, 388, 111, NdGreen) >= 0.8 && ColorShare(408, 105, 564, 111, NdYellow) >= 0.8

NdRetryUp() => ColorShare(156, 105, 292, 111, (r, g, b) => r <= 60 && g >= 190 && b >= 210) >= 0.8 && ColorShare(332, 105, 476, 111, NdGreen) >= 0.8
    && ColorShare(504, 105, 648, 111, NdYellow) >= 0.8

NdNextUp() => ColorShare(276, 379, 366, 385, NdGreen) >= 0.7 && ColorShare(180, 379, 252, 409, IsDarkish) >= 0.7
    && ColorShare(392, 379, 480, 409, IsDarkish) >= 0.7

NdMidGreen() => ColorShare(356, 426, 444, 432, NdGreen) >= 0.7
NdDepthsUp() => NdMenuUp() && ColorShare(332, 372, 372, 396, NdGreen) >= 0.7 && ColorShare(428, 372, 468, 396, NdGreen) >= 0.7
NdNewUp() {
    if !NdMenuUp()
        return false
    top := 0, low := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 57 {
            x := 342 + A_Index * 2
            loop 5 {
                NdRgb(scr, ox + x, oy + 429 + A_Index, &r, &g, &b), top += Min(r, g, b) >= 200
                NdRgb(scr, ox + x, oy + 444 + A_Index, &r, &g, &b), low += Min(r, g, b) >= 200
            }
        }
    }
    return top >= 35 && low >= 35
}
NdEndUp() => NdMidGreen() && ColorShare(476, 426, 564, 432, NdYellow) >= 0.6 && ColorShare(244, 426, 332, 432, NdRed) < 0.2
NdRunUp() => ColorShare(224, 426, 328, 432, NdCyan) >= 0.8 && ColorShare(472, 426, 576, 432, NdGreen) >= 0.8 && ColorShare(348, 426, 452, 432, NdGreen) < 0.2
NdTitleGold(r, g, b) => r >= 200 && g >= 150 && b <= 130
NdLastRow() {
    lines := 0
    loop 30 {
        y := 232 + A_Index * 3
        if ColorShare(540, y, 588, y, NdPurple) >= 0.4
            lines++
        else {
            if lines >= 3
                return y - 2 - lines * 3 // 2
            lines := 0
        }
    }
    return 0
}
NdLastUp() => !NdMidGreen() && !NdOverUp() && ColorShare(184, 180, 364, 202, NdTitleGold) >= 0.15 && NdLastRow() > 0
NdFloorUp() => NdMidGreen() && ColorShare(244, 426, 332, 432, NdRed) >= 0.6 && ColorShare(476, 426, 564, 432, NdYellow) >= 0.6
NdChestsUp() {
    if !NdMidGreen() || ColorShare(244, 426, 332, 432, NdRed) >= 0.2 || ColorShare(244, 426, 332, 432, NdCyan) >= 0.2 || ColorShare(468, 426, 556, 432, NdCyan) >= 0.2 || ColorShare(476, 426, 564, 432, NdYellow) >= 0.2
        return false
    rows := 0
    loop 45
        rows += ColorShare(536, 226 + A_Index * 4, 584, 226 + A_Index * 4, NdPurple) >= 0.6
    return rows >= 2
}

NdShrineUp() => ColorShare(300, 437, 388, 443, NdYellow) >= 0.6 && ColorShare(412, 437, 500, 443, NdRed) >= 0.6
    && ColorShare(520, 331, 552, 335, NdGreen) >= 0.5

NdShopUp() => ColorShare(300, 424, 380, 430, NdGreen) >= 0.7 && ColorShare(412, 424, 492, 430, NdCyan) >= 0.7

NdBright(r, g, b) => Min(r, g, b) >= 225
NdPopupUp() => NdOverUp() && ColorShare(240, 240, 312, 360, NdBright) >= 0.7 && ColorShare(496, 240, 552, 360, NdBright) >= 0.7

NdTick() {
    global idleSince := 0, ndLostAt
    if NdShopUp() {
        ndLostAt := 0
        NdLeaveAsk() ? NdLeaveShop() : NdShop()
        return
    }
    if NdFloorUp() {
        ndLostAt := 0
        NdNextFloor()
        return
    }
    if NdChestsUp() {
        ndLostAt := 0
        NdChests()
        return
    }
    if NdLastUp() {
        ndLostAt := 0
        NdOpenChests()
        return
    }
    if NdEndUp() || NdRunUp() {
        ndLostAt := 0
        NdFinish()
        return
    }
    if NdShrineUp() {
        ndLostAt := 0
        NdShrine()
        return
    }
    if NdVaultUp() {
        ndLostAt := 0
        NdVault()
        return
    }
    if NdSecretUp() && NdSecretAsk() {
        ndLostAt := 0
        NdSecret()
        return
    }
    if NdPopupUp() {
        ndLostAt := 0
        Clk(250, 400)
        Wait(1000)
        return
    }
    if NdAskUp() {
        ndLostAt := 0
        NdHiddenAsk() ? NdHidden() : NdBattle("")
        return
    }
    if NdMapUp() && NdAskUp(&by, NdRed) && NdShopAsk() {
        ndLostAt := 0
        Clk(480, by)
        RbxMove(565, 200)
        Wait(1000)
        return
    }
    if NdMapUp() && NdAskUp(, NdRed) && NdBossAsk() {
        ndLostAt := 0
        NdBattle("")
        return
    }
    if NdMapUp() {
        ndLostAt := 0
        NdMap()
        return
    }
    if NdMenuUp() {
        ndLostAt := 0
        NdMenu()
        return
    }
    if Det("Lobby") {
        ndLostAt := 0
        if !OrderNext()
            NdOpen()
        return
    }
    if stageActive || IsLoaded() || NdOverUp() || NdNextUp() || NdRetryUp() {
        ndLostAt := 0
        if NdOverUp() || NdNextUp() || NdRetryUp() || StageOver()
            NdEnd()
        else {
            if !stageActive
                NdCurseHud()
            PlayStage()
        }
        return
    }
    if !ndLostAt
        ndLostAt := A_TickCount
    Step("NewDungeons: looking for the lobby or the dungeon map")
    static looked := 0
    if A_TickCount - ndLostAt > 2500 && A_TickCount - looked > 5000 {
        looked := A_TickCount
        NdScreen("screen")
    }
    if A_TickCount - ndLostAt > 60000 {
        ndLostAt := 0
        NdStop("unknown", "this isn't the lobby, the dungeon menu or the map")
        return
    }
    Wait(300)
}

NdNewDungeon() {
    Step("NewDungeons: New Dungeon")
    Wait(1200)
    oks := 0, clicks := 0, last := 0, asked := 0, other := 0
    loop 400 {
        Stale()
        other := NdMenuUp() && !NdNewUp() ? other + 1 : 0
        if CheckConnection()
            return
        if NdDepthsUp() {
            if ++oks > 4
                break
            AddLog("NewDungeons: Depths Unlocked, pressing OK")
            Clk(400, 384)
            RbxMove(565, 200)
            Wait(800)
            continue
        }
        if NdAskUp(&by, NdRed) {
            NdScreen("new_dungeon")
            if ++asked > 2 || !NdDealAsk("lobby|leave|return|new|sure", true, "enter +(the +)?depth|chest")
                break
            Clk(322, by)
            Wait(1200)
            continue
        }
        if NdNewUp() {
            if A_Index - last >= 24 || !last {
                if ++clicks > 3
                    break
                last := A_Index
                NdHaveClear()
                AddLog("NewDungeons: New Dungeon, going back to the lobby")
                Clk(400, 440)
                RbxMove(565, 200)
            }
        } else if NdMapUp() || other >= (clicks ? 16 : 4)
            return
        else if Det("Lobby") {
            Wait(2000)
            return
        }
        Wait(250)
    }
    NdStop("new", "New Dungeon didn't get back to the lobby")
}

NdOpen() {
    Step("lobby: opening NewDungeons")
    AddLog("NewDungeons: in the lobby, opening the dungeon menu")
    CloseChat()
    loop 3 {
        Clk(34, 401)
        if WaitFor(() => (Stale(), NdMenuUp() || NdMapUp()), 4000, 250) {
            Wait(500)
            Stale()
            return true
        }
        Clk(660, 123)
        Wait(600)
    }
    NdStop("menu", "the dungeon menu didn't open")
    return false
}

NdNoKeysText(txt) => RegExMatch(txt, "(?<![0-9OoQD])[0OoQD]\s*/\s*[1Il|]") ? true : false

NdNoKeys() {
    loop 2 {
        txt := ""
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 548, oy + 126, 96, 24, OcrLang(), {scale: 3, grayscale: true}).Text
        }
        if !NdNoKeysText(txt)
            return false
        Wait(400)
        Stale()
    }
    return true
}

NdMenu() {
    global ndBack
    back := ndBack, ndBack := false
    if !back && NdNoKeys() {
        AddLog("NewDungeons: no Dungeon Keys left. Stopping")
        SendWebhook("NewDungeons: no keys left", "You're out of Dungeon Keys. " Summary(), 0xF59E0B)
        Notify("No Dungeon Keys left", "bad")
        StopMacro()
        Chk()
        return
    }
    global ndIntro := true
    if NdDepthsUp() || NdNewUp() {
        NdNewDungeon()
        return
    }
    Step("NewDungeons: Enter Dungeon")
    loop 3 {
        Clk(400, 440)
        if WaitFor(() => (Stale(), NdMapUp()), 6000, 250) {
            AddLog("NewDungeons: the dungeon map is open")
            Wait(500)
            Stale()
            if NdMapUp() && !NdBagCursed()
                NdHaveClear("it's a new dungeon")
            return
        }
        if !NdMenuUp()
            break
    }
    NdStop("enter", "Enter Dungeon didn't open the map")
}

NdPixels(&ox, &oy) {
    WinGetClientPos &ox, &oy, , , RBX
    Fresh()
    return FindText()
}

NdRgb(scr, x, y, &r, &g, &b) {
    c := scr.GetColor(x, y, 0) & 0xFFFFFF
    r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
}

NdWhite(scr, x, y) {
    NdRgb(scr, x, y, &r, &g, &b)
    return Min(r, g, b) >= 200 && Max(r, g, b) - Min(r, g, b) <= 45
}

NdStretch(white, a, b, dir, stop) {
    end := b, solid := 0, gap := 0, run := 0, b += dir
    while dir > 0 ? b <= stop : b >= stop {
        if white(a, b) {
            run++
            if !gap || run >= 4
                solid += gap ? run : 1, end := b, gap := 0
        } else {
            gap += run + 1, run := 0
            if gap > 14
                break
        }
        b += dir
    }
    return [end, solid]
}

NdLines(scr, ox, oy, down) {
    lines := [], a0 := ND_VIEW[down ? 1 : 2], a1 := ND_VIEW[down ? 3 : 4], b0 := ND_VIEW[down ? 2 : 1], b1 := ND_VIEW[down ? 4 : 3]
    low := down ? 17 : 24, high := down ? 57 : 74
    white := down ? (a, b) => NdWhite(scr, ox + a, oy + b) : (a, b) => NdWhite(scr, ox + b, oy + a)
    a := a0
    while a <= a1 {
        b := b0
        while b <= b1 {
            if white(a, b) {
                back := NdStretch(white, a, b, -1, b0 - 4), on := NdStretch(white, a, b, 1, b1 + 4)
                size := on[1] - back[1] + 1
                if size >= low && size <= high && (back[2] + on[2] + 1) / size >= 0.5
                    lines.Push([a, back[1], on[1]])
                b := on[1]
            }
            b += 5
        }
        a++
    }
    return lines
}

NdOutline(&at) {
    best := 0, tall := [], wide := []
    try {
        scr := NdPixels(&ox, &oy)
        tall := NdLines(scr, ox, oy, true), wide := NdLines(scr, ox, oy, false)
    }
    for i, a in tall {
        for j, b in tall
            if j > i && Abs(a[2] - b[2]) <= 3 && Abs(a[3] - b[3]) <= 3
                NdBox(&best, a[1], b[1], Min(a[2], b[2]), Max(a[3], b[3]))
        for c in wide
            if (Abs(a[1] - c[2]) <= 2 || Abs(a[1] - c[3]) <= 2) && (Abs(c[1] - a[2]) <= 2 || Abs(c[1] - a[3]) <= 2)
                NdBox(&best, c[2], c[3], a[2], a[3])
    }
    for i, a in wide
        for j, b in wide
            if j > i && Abs(a[2] - b[2]) <= 3 && Abs(a[3] - b[3]) <= 3
                NdBox(&best, Min(a[2], b[2]), Max(a[3], b[3]), a[1], b[1])
    if !best
        return false
    at := best
    return true
}

NdBox(&best, left, right, top, bot) {
    w := right - left + 1, shape := (bot - top + 1) / w
    if w < 28 || w > 74 || shape < 0.6 || shape > 0.82 || best && w <= best.w
        return
    best := {w: w, x: (left + right) / 2, y: (top + bot) / 2, k: w / 32}
}

NdFrame(scr, ox, oy, cx, cy, k, side, &r, &g, &b) {
    best := -1, r := 0, g := 0, b := 0
    for d in [12, 13, 14, 15] {
        sr := 0, sg := 0, sb := 0, n := 0, v := -7
        while v <= 7 {
            NdRgb(scr, ox + Round(cx + side * d * k), oy + Round(cy + v * k), &pr, &pg, &pb)
            sr += pr, sg += pg, sb += pb, n++, v += 2
        }
        if Min(sr, sg, sb) / n >= 190
            continue
        if (sr + sg + sb) / n / 3 > best
            best := (sr + sg + sb) / n / 3, r := sr / n, g := sg / n, b := sb / n
    }
    return best
}

NdTickGreen(r, g, b) => g >= 205 && r <= 150 && b <= 60

NdDoneAt(at) {
    try {
        scr := NdPixels(&ox, &oy)
        return NdCell(scr, ox, oy, at.x, at.y, at.k) = "done"
    }
    return false
}

NdCell(scr, ox, oy, cx, cy, k) {
    black := 0, icon := 0, warm := 0, red := 0, tick := 0, color := 0, n := 0, u := -8
    while u <= 8 {
        v := -5
        while v <= 5 {
            NdRgb(scr, ox + Round(cx + u * k), oy + Round(cy + v * k), &r, &g, &b)
            m := Max(r, g, b)
            black += m <= 16, icon += m >= 70, color += m >= 100 && m - Min(r, g, b) >= 60, warm += r >= 25 && r >= b + 12, tick += NdTickGreen(r, g, b), red += r >= 55 && g <= 26 && r >= g + 35, n++, v += 2
        }
        u += 2
    }
    if cx >= 205 && black / n >= 0.5 && color / n >= 0.1
        return "secret"
    if tick / n >= 0.05
        return "done"
    if black / n >= 0.5
        return ""
    mid := 0, cnt := 0
    for side in [-1, 1]
        for d in [9, 10] {
            v := -7
            while v <= 7 {
                NdRgb(scr, ox + Round(cx + side * d * k), oy + Round(cy + v * k), &r, &g, &b)
                mid += (r + g + b) / 3, cnt++, v += 2
            }
        }
    mid /= cnt
    left := NdFrame(scr, ox, oy, cx, cy, k, -1, &r1, &g1, &b1)
    right := NdFrame(scr, ox, oy, cx, cy, k, 1, &r2, &g2, &b2)
    edge := cx < 235 && icon / n >= 0.07 && Min(left, right) - mid >= 4 && Max(left, right) - mid >= 40
    if !edge && !(black / n < 0.1 && icon / n >= 0.2 && Min(left, right) - mid >= 12 && Max(left, right) - mid >= 19) && (Min(left, right) - mid < 15 || Max(left, right) - mid < 19)
        return ""
    r := (r1 + r2) / 2, g := (g1 + g2) / 2, b := (b1 + b2) / 2
    if red / n >= 0.2 || r >= 90 && r >= g + 60 && r >= b + 25
        return "boss"
    if icon / n < 0.1
        return "hall"
    return warm / n >= 0.4 ? "treasure" : "room"
}

NdLocks(scr, ox, oy, cx, cy, k) {
    best := 0
    for v in [-11, -10, -9] {
        locks := 0, n := 0, u := Round(-11 * k)
        while u <= 11 * k {
            NdRgb(scr, ox + Round(cx) + u, oy + Round(cy + v * k), &r, &g, &b)
            n := r >= 140 && g >= 100 && r >= b + 45 ? n + 1 : 0
            if n = Round(3 * k)
                locks++
            u++
        }
        best := Max(best, locks)
    }
    for side in [-16, -15, -14, 14, 15, 16] {
        locks := 0, n := 0, u := Round(-9 * k)
        while u <= 9 * k {
            NdRgb(scr, ox + Round(cx + side * k), oy + Round(cy) + u, &r, &g, &b)
            n := r >= 140 && g >= 100 && r >= b + 45 ? n + 1 : 0
            if n = Round(3 * k)
                locks++
            u++
        }
        best := Max(best, locks)
    }
    return best
}

NdScan(at) {
    cells := Map(), pw := 30.2 * at.k, ph := 21.7 * at.k
    try {
        scr := NdPixels(&ox, &oy)
        loop 21 {
            row := A_Index - 11, cy := at.y + row * ph
            if cy - 12 * at.k < ND_VIEW[2] - 4 || cy + 12 * at.k > ND_VIEW[4] + 6
                continue
            loop 25 {
                col := A_Index - 13, cx := at.x + col * pw
                if cx - 16 * at.k < ND_VIEW[1] || cx + 15 * at.k > ND_VIEW[3] || (!row && !col)
                    continue
                kind := NdCell(scr, ox, oy, cx, cy, at.k)
                if kind != ""
                    cells[col "," row] := {col: col, row: row, x: Round(cx), y: Round(cy), kind: kind,
                        locks: kind = "hall" || kind = "done" ? 0 : NdLocks(scr, ox, oy, cx, cy, at.k)}
            }
        }
    }
    return cells
}

NdTune(at) {
    base := at.k, best := -1, sum := 0, ties := 0
    loop base < 0.97 ? 18 : 9 {
        k := (A_Index > 9 ? 0.94 + (A_Index - 9) * 0.012 : base * (0.94 + A_Index * 0.012)), n := NdScan({x: at.x, y: at.y, k: k}).Count
        if n > best
            best := n, sum := 0, ties := 0
        if n = best
            sum += k, ties++
    }
    at.k := sum / ties
    return at
}

NdReach(cells, done) {
    found := [], seen := Map("0,0", true), todo := []
    if cells.Has("0,0") && !done.Has("0,0")
        found.Push(cells["0,0"])
    todo.Push([0, 0])
    while todo.Length {
        c := todo.RemoveAt(1)
        for d in [[0, -1], [1, 0], [0, 1], [-1, 0]] {
            key := (c[1] + d[1]) "," (c[2] + d[2])
            if seen.Has(key) || !cells.Has(key)
                continue
            seen[key] := true
            if cells[key].kind = "hall" || cells[key].kind = "done" || done.Has(key)
                todo.Push([c[1] + d[1], c[2] + d[2]])
            else
                found.Push(cells[key])
        }
    }
    return found
}

NdBoss(cells) {
    for , c in cells
        if c.kind = "boss"
            return c
    return 0
}

NdPick(rooms, boss) {
    best := 0, bestScore := 0
    for c in rooms {
        rank := NdRank(c.name, &off), off := off || NdNotWanted(c)
        near := (boss ? NdFar(c, boss) * 50 : 0) + Abs(c.col) + Abs(c.row)
        score := rank * 10000 + near + (off ? 1000000 : 0) + (c.what = "Unlock" ? 5000 : 0)
        if !best || score < bestScore
            best := c, bestScore := score
    }
    return best
}

ND_DIGITS() => Map("0", "..###...#..##.##...####...####...##.##..#...###..", "1", ".###...###....##....##....##...###..######",
    "2", ".#####.##...##....###..####..####..###....#######", "3", ".######....##....###...#####.....#####..##.#####.", "7", "########...##....###....#.....##.....##.....##...")

NdGold(r, g, b) => r >= 165 && g >= 110

ND_COIN_DIGITS() => Map("0", "..###...#..##.##...####...####...##.##..#...###..", "1", ".###...###....##....##....##...###..######", "2", ".#####.##...##....###..####..####..###....#######", "3", ".######....##....###...#####.....#####..##.#####.", "4", "...###...####..##.##.##..##.#######....##.....##.", "5", ".####..##...#.###..#..####..#..#####....##.#####.", "6", "..####..##....###....######.##...####...##.#####.", "7", "########...##....###....#.....##.....##.....##...", "8", "######.##.....######......##.....####...##.#####.", "9", ".#####.##...####...##.######....###....##..####..")

NdDigit(rows, from, to, shapes := 0) {
    best := "", least := 0.25
    for d, shape in shapes ? shapes : ND_DIGITS() {
        w := StrLen(shape) // 7
        if Abs(to - from + 1 - w) > 1
            continue
        loop 3 {
            shift := from + A_Index - 2, off := 0
            for i, row in rows
                loop w {
                    x := shift + A_Index - 1
                    have := x >= from && x <= to && SubStr(row, x, 1) = "#"
                    off += have != (SubStr(shape, (i - 1) * w + A_Index, 1) = "#")
                }
            if off / (w * 7) < least
                best := d, least := off / (w * 7)
        }
    }
    return best
}

NdKeyCount(&place := 0) {
    static cross := "##...#########..###..#########...##"
    rows := [], place := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 22 {
            y := 154 + A_Index, row := ""
            loop 100 {
                NdRgb(scr, ox + 529 + A_Index, oy + y, &r, &g, &b)
                row .= NdGold(r, g, b) ? "#" : "."
            }
            rows.Push(row)
        }
    }
    if rows.Length < 22
        return ""
    best := 8, cx := 0, cy := 0
    loop 15 {
        y := A_Index + 2
        loop 80 {
            x := A_Index, got := ""
            loop 5
                got .= SubStr(rows[y + A_Index - 1], x, 7)
            if !InStr(got, "###")
                continue
            off := 0
            loop 35
                off += SubStr(got, A_Index, 1) != SubStr(cross, A_Index, 1)
            if off < best
                best := off, cx := x, cy := y
        }
    }
    if !cx
        return ""
    place := {x: 529 + cx, y: 154 + cy - 2}
    seven := []
    loop 7
        seven.Push(rows[cy + A_Index - 3])
    out := "", from := 0, blank := 0, x := cx + 7
    while x <= 100 {
        ink := false
        for row in seven
            ink := ink || SubStr(row, x, 1) = "#"
        if ink
            from := from ? from : x, blank := 0
        else {
            if from {
                d := NdDigit(seven, from, x - 1)
                if d = ""
                    return ""
                out .= d, from := 0
            }
            if ++blank >= 6
                break
        }
        x++
    }
    return StrLen(out) <= 2 ? out : ""
}

NdCoinCount() {
    rows := []
    try {
        scr := NdPixels(&ox, &oy)
        loop 21 {
            y := 154 + A_Index, row := ""
            loop 58 {
                NdRgb(scr, ox + 587 + A_Index, oy + y, &r, &g, &b)
                row .= NdGold(r, g, b) ? "#" : "."
            }
            rows.Push(row)
        }
    }
    if rows.Length < 21
        return ""
    top := 0
    loop 10 {
        at := A_Index + 2, full := !InStr(SubStr(rows[at - 1], 47), "#") && !InStr(SubStr(rows[at + 7], 47), "#")
        loop 7
            full := full && InStr(SubStr(rows[at + A_Index - 1], 47), "#")
        if full {
            top := at
            break
        }
    }
    if !top
        return ""
    seven := []
    loop 7
        seven.Push(rows[top + A_Index - 1])
    out := "", to := 0, gap := 0, x := 58
    while x >= 1 {
        ink := false
        for row in seven
            ink := ink || SubStr(row, x, 1) = "#"
        if ink
            to := to ? to : x, gap := 0
        else {
            if to {
                while to > x {
                    from := to - x > 8 ? to - 6 : x + 1
                    if (d := NdDigit(seven, from, to, ND_COIN_DIGITS())) = ""
                        return ""
                    out := d out, to := from - 1
                }
                to := 0
            }
            if ++gap >= 5 && out != ""
                break
        }
        x--
    }
    return StrLen(out) <= 5 ? out : ""
}

NdReadCoins() {
    global ndCoins
    n := ""
    loop 3 {
        Stale()
        if (n := NdCoinCount()) != ""
            break
        Wait(200)
    }
    was := ndCoins, ndCoins := n = "" ? "?" : String(Integer(n))
    if ndCoins != was
        AddLog("NewDungeons: coins: " (n = "" ? "couldn't read the number" : ndCoins))
}

NdShopMin() => ClampInt(cfg.Get("ndShopMin", 200), 0, 99999, 200)
NdShopPoor() => NdShopMin() > 0 && !(IsInteger(ndCoins) && ndCoins >= NdShopMin())
NdShopWait(rooms) {
    if !NdShopPoor()
        return rooms
    wanted := false, other := false, boss := false, out := []
    for c in rooms {
        if c.name = "Shop"
            continue
        out.Push(c)
        if c.name = "Floor Boss" {
            boss := true
            continue
        }
        NdRank(c.name, &off)
        other := true, wanted := wanted || !off && !NdNotWanted(c)
    }
    return wanted || other && !boss ? out : rooms
}

NdShopping(c) => c.name = "Cursed Room" && c.HasOwnProp("curse") && c.curse != "" && NdCurseIs(c.curse, "Curse of Shopping")
NdShopLeft(rooms) {
    for c in rooms
        if c.name = "Shop" {
            NdRank("Shop", &off)
            return off ? 0 : c
        }
    return 0
}
NdChoose(rooms, boss) {
    shop := NdShopLeft(rooms), held := false, left := []
    for c in rooms
        if shop && NdShopping(c)
            held := true
        else
            left.Push(c)
    pick := NdPick(NdKeyFirst(NdShopWait(left)), boss)
    if !held
        return pick
    off := false
    if pick
        NdRank(pick.name, &off)
    return !pick || off || pick.name = "Floor Boss" || NdNotWanted(pick) ? shop : pick
}

NdReadKeys() {
    global ndKeys
    Stale()
    n := NdKeyCount(&place)
    if n = "" && place {
        for tf in [{scale: 6, grayscale: true}, {scale: 6, grayscale: true, invertcolors: true}, {scale: 4}] {
            try {
                WinGetClientPos &ox, &oy, , , RBX
                txt := OCR.FromRect(ox + place.x - 3, oy + place.y - 4, 34, 16, OcrLang(), tf).Text
                if RegExMatch(txt, "i)^\W*[x×*]\s*(\d{1,2})\W*$", &m) {
                    n := m[1]
                    break
                }
            }
        }
    }
    if n = "" && place && NdShotsOn() && NdIsNew("keys", NdSig(place.x + 7, place.y, place.x + 22, place.y + 7, 1), 0.15)
        NdShot("keys")
    was := ndKeys, ndKeys := n = "" ? "?" : String(Integer(n))
    if ndKeys != was
        AddLog("NewDungeons: Room Keys: " (n = "" ? "couldn't read the number" : ndKeys))
    UpdateStats()
}

NdZoomOut() {
    Clk(454, 400)
    Wait(250)
    loop 6
        Clk(410, 401)
    Wait(300)
    Stale()
}

NdFindStart(&at, ms := 8000) {
    t0 := A_TickCount
    while A_TickCount - t0 < ms {
        Stale()
        if NdOutline(&a) {
            Wait(300)
            Stale()
            if NdOutline(&b) && Abs(a.x - b.x) <= 1 && Abs(a.y - b.y) <= 1 {
                at := b
                return true
            }
        } else
            Wait(200)
    }
    return false
}

NdHome(&at) {
    Stale()
    try {
        scr := NdPixels(&ox, &oy), n := 0
        loop 11 {
            y := 281 + A_Index
            loop 15 {
                NdRgb(scr, ox + 322 + A_Index, oy + y, &r, &g, &b)
                n += Min(g, b) >= 130 && r <= Max(g, b)
            }
        }
        if n < 15 || n > 110
            return false
    } catch
        return false
    best := 0
    loop 9 {
        p := NdTune({x: 329 + Mod(A_Index - 1, 3) * 0.75, y: 286 + (A_Index - 1) // 3 * 0.75, k: 1}), cells := NdScan(p).Count
        if cells > best
            best := cells, at := p
    }
    return best >= 4
}

NdFit(known, scan, col, row) {
    n := 0
    for , c in scan {
        key := (c.col + col) "," (c.row + row)
        n += known.Has(key) && known[key].kind = c.kind ? 1 : known.Has(key) ? 0 : -1
    }
    return n
}

NdMerge(known, scan, col, row) {
    for , c in scan {
        key := (c.col + col) "," (c.row + row)
        if !known.Has(key)
            known[key] := {col: c.col + col, row: c.row + row, kind: c.kind, locks: c.locks}
    }
}

NdSpot(v, c) => {x: Round(v.at.x + (c.col - v.col) * 30.2 * v.at.k), y: Round(v.at.y + (c.row - v.row) * 21.7 * v.at.k)}
NdInView(p) => p.x >= ND_VIEW[1] + 8 && p.x <= ND_VIEW[3] - 6 && p.y >= ND_VIEW[2] + 8 && p.y <= ND_VIEW[4] - 4
NdFar(a, b) => Abs(a.col - b.col) + Abs(a.row - b.row)

NdGo(target, v, known) {
    loop 6 {
        if !v.free && v.col = target.col && v.row = target.row
            return true
        to := target
        if !NdInView(NdSpot(v, target)) {
            to := 0
            for , c in known
                if NdInView(NdSpot(v, c)) && NdFar(c, target) < NdFar(to ? to : v, target)
                    to := c
            if !to
                return false
        }
        p := NdSpot(v, to)
        v.free := false
        Clk(p.x, p.y)
        RbxMove(565, 200)
        Wait(700)
        if !NdFindStart(&at, 3000) {
            if !NdMapUp()
                return false
            v.free := true
            continue
        }
        at.k := v.at.k
        scan := NdScan(at)
        v.at := at
        if NdFit(known, scan, to.col, to.row) >= NdFit(known, scan, v.col, v.row)
            v.col := to.col, v.row := to.row
        NdMerge(known, scan, v.col, v.row)
    }
    return !v.free && v.col = target.col && v.row = target.row
}

NdName(c) {
    where := c.col ? Abs(c.col) (c.col < 0 ? " left" : " right") : ""
    if c.row
        where .= (where = "" ? "" : ", ") Abs(c.row) (c.row < 0 ? " up" : " down")
    item := !c.HasOwnProp("name") || c.name != "Treasure Room" || !c.HasOwnProp("item") ? "" : IsObject(c.item) && c.item.id != "unknown" ? ": " c.item.name (NdNotWanted(c) ? ", not wanted" : "") : ": new item"
    return (c.HasOwnProp("name") && c.name != "" ? c.name : c.kind) (c.HasOwnProp("guess") && c.guess ? " (hidden, 2 locks)" : "") item (where != "" ? " (" where ")" : "")
}

NdTicked() {
    n := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 17 {
            y := 244 + A_Index
            loop 20 {
                NdRgb(scr, ox + 613 + A_Index, oy + y, &r, &g, &b)
                n += g >= 215 && r <= 185 && b <= 120
            }
        }
    }
    return n >= 15
}
NdRead(c) {
    Stale()
    bx := 0, by := 0
    c.what := NdButton(&bx, &by), c.bx := bx, c.by := by
    c.free := c.what = "Unlock" && NdFreeKey(by), c.guess := false
    c.name := NdTitle()
    if c.what = "Reveal" && (c.kind = "treasure" || IndexOf(ND_ROOMS(), c.name))
        c.what := "Unlock"
    if (c.name = "" || c.name = "Battle Room") && NdItemAt("newdungeon_icons.txt", , , , 18, [1, 1.08])
        c.name := "Normal Chest Room"
    if c.name = ""
        c.name := c.kind = "boss" ? "Floor Boss" : c.kind = "secret" ? "Secret Room" : c.kind = "treasure" ? "Treasure Room" : c.what = "Reveal" ? "Crossroads" : c.what = "Enter" ? "Shop" : "Battle Room"
    if c.what = "" && (NdOtherButton() || c.name = "Unknown Room")
        c.what := "Dim"
    if c.name = "Hidden Room" {
        NdHaveAdd("Curse of the Lost")
        if c.HasOwnProp("lotus")
            c.name := "Lotus Garden"
        else if NdBanned() {
            if c.what = "Unlock" || c.what = "Dim" || c.HasOwnProp("locks") && c.locks
                c.name := "Lotus Garden", c.lotus := true
            else
                c.name := "Forge"
        }
        else if c.what = "Unlock" && c.HasOwnProp("locks") && c.locks = 2
            c.name := "Vault", c.guess := true
    }
    if c.name = "Forge" && c.what = ""
        c.what := "Dim"
    if c.what = "Dim" && NdTicked()
        c.what := ""
    c.item := c.name = "Treasure Room" ? NdItemAt(, , , , 18, [1, 1.1]) : 0
    if c.name = "Cursed Room" && (icon := NdItemAt("newdungeon_roomcurses.txt", , , , 12))
        c.curse := icon.name
}

NdFree(v) {
    loop 4 {
        RbxMove(565, 200)
        Wait(250)
        Stale()
        if !NdOutline(&at)
            return v.free := true
        if A_Index = 4
            break
        Clk(Round(at.x), Round(at.y))
        RbxMove(565, 200)
        Wait(450)
    }
    return false
}

NdBring(c, v, known) {
    best := 0
    for , o in known
        if NdInView(NdSpot(v, o)) && NdFar(o, c) < NdFar(best ? best : v, c)
            best := o
    return best && NdGo(best, v, known) && NdFree(v)
}

NdPanelSig() => NdSig(496, 188, 630, 400, 6)

NdHover(c, v, known) {
    if !v.free
        NdFree(v)
    if v.free && !NdInView(NdSpot(v, c))
        NdBring(c, v, known)
    p := NdSpot(v, c)
    if v.free && NdInView(p) {
        loop 2 {
            RbxMove(p.x, p.y)
            try MouseMove A_Index, 0, , "R"
            Wait(400 * A_Index)
            NdRead(c)
            if IsObject(v.open) {
                same := NdSigDiff(v.open.sig, NdPanelSig()) <= 0.03, v.open := 0
                if same {
                    if !NdFree(v)
                        break
                    continue
                }
            }
            if c.name != "Select a Room"
                break
        }
        if v.free && c.name != "Select a Room" {
            NdNoteRoom(c.what)
            c.fresh := NdNewItem(c)
            return true
        }
    }
    if !NdGo(c, v, known)
        return false
    NdRead(c)
    return true
}

NdMap() {
    if stageActive {
        ReadResult()
        FinishStage()
    }
    global ndIntro
    Step("NewDungeons: reading the map")
    Wait(ndIntro ? 2500 : 500)
    ndIntro := false
    Stale()
    NdCurseSync()
    home := false
    if (seen := NdFindStart(&at, 5000)) || NdMapUp() && !NdAskUp() && !NdAskUp(, NdRed) {
        NdZoomOut()
        if !NdFindStart(&at, 1500) && home := NdHome(&at)
            AddLog("NewDungeons: the room you're in is at the edge of the map, looking from the start room")
        loop seen && !home ? 3 : 0 {
            if NdFindStart(&at, 2500)
                break
            Clk(427, 401)
            Wait(400)
        }
    }
    static reopened := 0
    if !home && !NdFindStart(&at) {
        if NdMapUp() && !NdAskUp() {
            if ++reopened <= 2 {
                AddLog("NewDungeons: no room is selected on the map, opening it again")
                Clk(660, 123)
                Wait(1200)
            } else
                reopened := 0, NdStop("map", "couldn't find the room you're in on the map")
        }
        return
    }
    reopened := 0
    NdReadKeys(), NdReadCoins()
    known := Map(), done := Map(), v := {at: home ? at : NdTune(at), col: 0, row: 0, free: true, open: 0}, told := "", sure := Map()
    NdMerge(known, NdScan(at), 0, 0)
    if home || NdButton() = "" || NdDoneAt(at)
        done["0,0"] := true
    else {
        known["0,0"] := {col: 0, row: 0, kind: "room", locks: 0}
        NdRead(known["0,0"])
    }
    RbxMove(565, 200)
    Wait(200)
    Stale()
    v.open := {sig: NdPanelSig()}
    loop 60 {
        rooms := [], again := false, kept := [], avoided := false
        for c in NdReach(known, done) {
            key := c.col "," c.row
            if !c.HasOwnProp("what") {
                Step("NewDungeons: looking at the rooms")
                if !NdHover(c, v, known) {
                    if NdMapUp() && !NdAskUp()
                        NdStop("click", "couldn't open the " NdName(c) " on the map")
                    return
                }
            }
            if c.what = "" || c.what = "Enter" && (c.name = "Shop" && ndShopped || c.name = "Shrine" && ndShrined) {
                done[key] := true, again := true
                break
            }
            if c.what = "Reveal" {
                if !NdGo(c, v, known) || !NdReveal(v, known) {
                    if running && NdMapUp()
                        NdStop("reveal", "couldn't press Reveal at the Crossroads")
                    return
                }
                done[key] := true, again := true
                break
            }
            if NdAvoided(c)
                avoided := true
            else if c.what = "Unlock" && !NdMayUnlock(c)
                kept.Push(c)
            else if c.what != "Dim"
                rooms.Push(c)
        }
        if again
            continue
        for c in NdReach(known, done)
            if c.HasOwnProp("fresh") && c.fresh {
                c.fresh := false, again := true
                AddLog("NewDungeons: new item in the " NdName(c) ", clicking it " (NdItemAsk(c) ? "to see what it is" : "for a picture"))
                if !NdGo(c, v, known)
                    break
                NdRead(c), NdNote(c.what), NdTreasureCheck(c)
            }
        if again
            continue
        boss := NdBoss(known), list := ""
        for c in NdReach(known, done)
            list .= (list = "" ? "" : ", ") NdName(c) (NdAvoided(c) ? " avoiding " (c.HasOwnProp("curse") && c.curse != "" ? c.curse : "an unknown curse") : "") (c.what = "Dim" ? " locked" : c.what != "Unlock" ? "" : NdMayUnlock(c) ? " locked, can use a key" : " locked, saving the key") (NdIsFree(c) ? " (free)" : "") (c.name = "Shop" && NdShopPoor() ? " waiting for " NdShopMin() " coins" : "") (NdShopping(c) && NdShopLeft(rooms) ? " (Curse of Shopping, the Shop comes first)" : "")
        if list != told
            told := list, AddLog("NewDungeons: rooms: " (list = "" ? "none" : list))
        pick := 0
        if NdLastFloor() && pick := NdPick(NdSpendKeys(rooms, kept), boss)
            pick.lastWay := true, AddLog("NewDungeons: last floor and no Vault left, using the Room Keys: the " NdName(pick) (NdIsFree(pick) ? " (free)" : ""))
        if !pick
            pick := NdChoose(rooms, boss)
        if !pick && pick := NdPick(NdLastWay(kept), boss)
            pick.lastWay := true, AddLog("NewDungeons: only locked rooms are left, unlocking the " NdName(pick) (NdIsFree(pick) ? " (free)" : ""))
        if !pick {
            NdStop("no_room", avoided ? "the only way on is a Cursed Room with a curse you avoid or it doesn't know" : kept.Length ? "only locked rooms are left and your settings are saving the Room Keys (you have " ndKeys ", using them from " NdKeyMin() ")" : "no room to go to: the ones left need a Room Key or aren't open yet")
            return
        }
        key := pick.col "," pick.row
        Step("NewDungeons: going to the " NdName(pick))
        if !NdGo(pick, v, known) {
            if NdMapUp() && !NdAskUp()
                NdStop("click", "couldn't open the " NdName(pick) " on the map")
            return
        }
        name := pick.name, what := pick.what
        NdRead(pick), NdNote(pick.what)
        if !sure.Has(key) && (pick.name != name || pick.what != what) {
            sure[key] := true
            continue
        }
        go := pick.what = "" || pick.what = "Dim" ? "go" : NdCurseRoom(pick)
        if go = "avoid" {
            AddLog("NewDungeons: avoiding the " NdName(pick) ": " (pick.HasOwnProp("skip") ? "unknown curse" (pick.curse = "" ? "" : " (" pick.curse ")") : pick.curse))
            continue
        }
        if go = "stop" {
            NdStop("curse", "Cursed Room with " (pick.curse = "" ? "a curse it couldn't read" : "a curse it doesn't know: " pick.curse) ". Play it yourself, or add the curse to Curses to avoid, then press Start")
            return
        }
        if NdShopping(pick) && !pick.HasOwnProp("lastWay") && NdShopLeft(rooms)
            continue
        if pick.what = "Unlock" {
            if !NdMayUnlock(pick)
                continue
            was := pick.name, guess := pick.guess
            if !NdUnlock(pick, known)
                return
            NdNote(pick.what)
            if pick.what != "Unlock" && (was = "Hidden Room" || NdNotWanted(pick) || guess && pick.name != "Vault" && pick.name != "Treasure Room") {
                pick.fresh := NdNewItem(pick)
                AddLog("NewDungeons: unlocked, it's the " NdName(pick) ". Choosing again")
                continue
            }
        }
        if pick.what = "" || pick.what = "Dim" || pick.what = "Unlock" || pick.what = "Reveal"
            continue
        NdReadBans()
        if pick.what = "Enter" {
            NdEnter(pick, pick.bx, pick.by)
            return
        }
        AddLog("NewDungeons: picked the " NdName(pick) " (your room priority)")
        if pick.name = "Floor Boss"
            ndIntro := true
        mapName := NdPanelMap()
        global ndTook := pick.name = "Cursed Room" && pick.HasOwnProp("curse") ? NdCurseName(pick.curse, true) : ""
        Clk(pick.bx, pick.by)
        NdBattle(mapName, pick.name = "Floor Boss")
        return
    }
    NdStop("no_room", "none of the rooms on the map has a button to press")
}

ND_DIR() => A_ScriptDir "\Logs\newdungeons"
NdShotsOn() => cfg.Get("ndShots", 1) ? true : false

NdShot(kind) {
    static n := 0
    try {
        DirCreate ND_DIR()
        name := kind "_" FormatTime(, "yyyyMMdd_HHmmss") "_" Mod(++n, 1000) ".png"
        if CaptureGamePng(ND_DIR() "\" name) {
            AddLog("NewDungeons: saved a picture: Logs\newdungeons\" name)
            return true
        }
    }
    return false
}

NdSig(x1, y1, x2, y2, step) {
    sig := ""
    try {
        scr := NdPixels(&ox, &oy)
        y := y1
        while y <= y2 {
            x := x1
            while x <= x2 {
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                sig .= Chr(48 + (r // 64) * 16 + (g // 64) * 4 + b // 64)
                x += step
            }
            y += step
        }
    }
    return sig
}

NdTitlePixel(r, g, b) => r >= 150 && g >= 130
NdLabelPixel(r, g, b) => Min(r, g, b) >= 85 && Max(r, g, b) - Min(r, g, b) <= 40

NdMask(x1, y1, x2, y2, test) {
    sig := ""
    try {
        scr := NdPixels(&ox, &oy)
        y := y1
        while y <= y2 {
            x := x1
            while x <= x2 {
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                sig .= test(r, g, b) ? "#" : ".", x += 2
            }
            y += 2
        }
    }
    return InStr(sig, "#") ? sig : ""
}

NdMaskDiff(a, b) {
    if StrLen(a) != StrLen(b)
        return 1
    off := 0, all := 0
    loop StrLen(a) {
        p := SubStr(a, A_Index, 1) = "#", q := SubStr(b, A_Index, 1) = "#"
        off += p != q, all += p || q
    }
    return all ? off / all : 0
}

NdSigDiff(a, b) {
    if StrLen(a) != StrLen(b) || a = ""
        return 1
    n := 0
    loop StrLen(a)
        n += SubStr(a, A_Index, 1) !== SubStr(b, A_Index, 1)
    return n / StrLen(a)
}

NdIsNew(kind, sig, far, keep := true) {
    static seen := 0, from := ""
    file := ND_DIR() "\seen.txt"
    if !IsObject(seen) || from != file || !FileExist(file) {
        seen := Map(), from := file
        try loop read file {
            f := StrSplit(A_LoopReadLine, "|", , 2)
            if f.Length = 2 {
                if !seen.Has(f[1])
                    seen[f[1]] := []
                seen[f[1]].Push(f[2])
            }
        }
    }
    if sig = ""
        return false
    if !seen.Has(kind)
        seen[kind] := []
    for old in seen[kind]
        if (kind = "room" || kind = "button" ? NdMaskDiff(old, sig) : NdSigDiff(old, sig)) <= far
            return false
    if seen[kind].Length >= 200
        return false
    if !keep
        return true
    seen[kind].Push(sig)
    try {
        DirCreate ND_DIR()
        FileAppend(kind "|" sig "`n", file, "UTF-8")
    }
    return true
}

NdOtherButton() {
    rows := 0
    try {
        scr := NdPixels(&ox, &oy)
        y := 330
        while y <= 400 {
            n := 0, x := 496
            while x <= 630 {
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                n += Max(r, g, b) >= 150 && Max(r, g, b) - Min(r, g, b) >= 90, x += 4
            }
            rows += n >= 12, y += 3
        }
    }
    return rows >= 4
}

NdItems(what) {
    spots := []
    if what = "" && !NdOtherButton()
        return spots
    try {
        scr := NdPixels(&ox, &oy)
        if what = "Enter" {
            for x in [516, 546, 577, 607] {
                n := 0
                loop 9 {
                    dx := (A_Index - 5) * 2
                    loop 9 {
                        NdRgb(scr, ox + x + dx, oy + 290 + (A_Index - 5) * 2, &r, &g, &b)
                        n += Max(r, g, b) >= 90 && Max(r, g, b) - Min(r, g, b) >= 60
                    }
                }
                if n >= 12
                    spots.Push({x: x, y: 290})
            }
            return spots
        }
        from := 0, last := 0, x := 512
        while x <= 616 {
            n := 0, y := 246
            while x <= 612 && y <= 284 {
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                n += Max(r, g, b) >= 90, y++
            }
            if n >= 3
                from := from ? from : x, last := x
            else if from && x - last > 3 {
                if last - from >= 12
                    spots.Push({x: (from + last) // 2, y: 262})
                from := 0
            }
            x++
        }
    }
    return spots
}

NdItemSig(p) => NdSig(p.x - 12, p.y - 11, p.x + 12, p.y + 6, 2)

NdRewardsKnown(c) => c.name = "Vault" && (c.what = "Dim" || c.what = "Unlock") || IndexOf(["Shrine", "Secret Room", "Normal Chest Room", "Key Room", "Coin Room", "Hidden Room", "Lotus Garden", "Floor Boss", "Forge"], c.name)

NdItemAsk(c) => cfg.Get("ndOnlyWanted", 0) && c.name = "Treasure Room" && !IsObject(c.item) && c.what != "" && c.what != "Dim" && NdItems(c.what).Length > 0

NdTreasureTip(p) {
    loop 9
        if got := NdTreasureLook(p.x + 58 + Mod(A_Index, 3) - 1, p.y + 55 + (A_Index - 1) // 3 - 1, 48)
            return got
    for tf in [{scale: 4, grayscale: true}, {scale: 4, grayscale: true, invertcolors: true}, {scale: 3}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            if got := NdTreasureOf(OCR.FromRect(ox + p.x + 84, oy + p.y + 28, 150, 42, OcrLang(), tf).Text)
                return got
        }
    }
    return 0
}

NdTreasureCheck(c) {
    if !NdItemAsk(c)
        return
    dots := [], got := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 150 {
            NdRgb(scr, ox + 548 + Mod(A_Index - 1, 15) * 2, oy + 256 + (A_Index - 1) // 15 * 2, &r, &g, &b)
            dots.Push(r << 16 | g << 8 | b)
        }
    }
    for p in NdItems(c.what) {
        RbxMove(p.x, p.y)
        try MouseMove 1, 0, , "R"
        Wait(800)
        Stale()
        if got := NdTreasureTip(p)
            break
    }
    RbxMove(565, 200)
    Wait(400)
    Stale()
    c.item := {id: got ? got.id : "unknown", name: got ? got.name : "new item", dots: dots}
    if dots.Length = 150
        NdItemList().Push(c.item)
    AddLog("NewDungeons: the treasure in the " NdName(c) (got ? "" : " isn't one it knows, it counts as wanted but no Room Key is used on it"))
}

NdNewItem(c) {
    if NdItemAsk(c)
        return true
    if NdShotsOn() && !IsObject(c.item) && !NdRewardsKnown(c) && !(c.name = "Vault" && IndexOf(NdHaveList(), "Curse of Blindness"))
        for p in NdItems(c.what)
            if NdIsNew("item", NdItemSig(p), 0.2, false)
                return true
    return false
}

NdNoteRoom(what) {
    if !NdShotsOn()
        return
    room := NdIsNew("room", NdMask(496, 188, 630, 245, NdTitlePixel), 0.6)
    button := (what != "" || NdOtherButton()) && NdIsNew("button", NdMask(516, 336, 608, 392, NdLabelPixel), 0.45)
    if room || button
        NdShot(room ? "room" : "button")
}

NdNote(what) {
    if !NdShotsOn()
        return
    NdNoteRoom(what)
    hovered := false
    for p in NdItems(what) {
        if !NdIsNew("item", NdItemSig(p), 0.2)
            continue
        hovered := true
        RbxMove(p.x, p.y)
        try MouseMove 1, 0, , "R"
        Wait(800)
        Stale()
        NdShot("item")
    }
    if hovered {
        RbxMove(565, 200)
        Wait(400)
        Stale()
    }
}

NdScreen(kind) {
    static count := Map()
    if !NdShotsOn() || count.Get(kind, 0) >= 15
        return
    if NdIsNew(kind, NdSig(40, 60, 760, 560, 20), 0.3)
        count[kind] := count.Get(kind, 0) + 1, NdShot(kind)
}

NdPanelMap() {
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}, {scale: 2}]
        if (name := MapFromScreenText(490, 222, 148, 26, , , tf)) != ""
            return name
    return ""
}

NdReveal(v, known) {
    loop 3 {
        if NdButton(&bx, &by) != "Reveal"
            break
        if IndexOf(ND_ROOMS(), title := NdTitle()) {
            NdStop("reveal", "the button of the " title " looks like Reveal, it could cost Room Keys")
            return false
        }
        AddLog("NewDungeons: Crossroads, pressing Reveal")
        Clk(bx, by)
        RbxMove(565, 200)
        Wait(1500)
        Stale()
    }
    if NdButton() = "Reveal" || !NdFindStart(&at) {
        NdStop("reveal", "Reveal at the Crossroads didn't open the paths")
        return false
    }
    at.k := v.at.k, v.at := at
    NdMerge(known, NdScan(at), v.col, v.row)
    return true
}

ND_TREASURES() => [["inverted_spear", "Inverted Spear"], ["sacred_mirrorblade", "Sacred Mirrorblade"], ["archmages_hat", "Archmage's Hat"], ["three_sword_set", "Three-Sword Set"], ["flash_beads", "Flash Beads"], ["heavens_disc", "Heaven's Disc"], ["idol_mic", "Idol Mic"], ["warlords_wheel", "Warlord's Wheel"], ["philosophers_stone", "Philosopher's Stone"], ["zodiac_keys", "Zodiac Keys"], ["cursed_finger", "Cursed Finger"], ["shimmering_moon_fragment", "Shimmering Moon Fragment"], ["mist_katana", "Mist Katana"], ["bloodcurdling_katana", "Bloodcurdling Katana"], ["wisteria_stinger", "Wisteria Stinger"], ["engine_boots", "Engine Boots"], ["kanabo", "Kanabo"], ["grimoire", "Grimoire"], ["spirit_bow", "Spirit Bow"], ["great_tomb_ring", "Great Tomb Ring"], ["lucky_cat", "Lucky Cat"], ["operating_room", "Operating Room"], ["golden_fruit", "Golden Fruit"], ["mana_staff", "Mana Staff"], ["ice_lily", "Ice Lily"], ["wish_plush", "Wish Plush"], ["perfect_soul_orb", "Perfect Soul Orb"], ["stolen_page", "Stolen Page"], ["periapt_of_sacrifice", "Periapt of Sacrifice"], ["elf_staff", "Elf Staff"], ["power_scouter", "Power Scouter"], ["treasure_radar", "Treasure Radar"], ["katana", "Katana"], ["burning_horn", "Burning Horn"], ["ice_war_fan", "Ice War Fan"], ["ninja_headband", "Ninja Headband"], ["freezing_rapier", "Freezing Rapier"], ["devil_chainsaw", "Devil Chainsaw"], ["yumi", "Yumi"], ["kunai", "Kunai"], ["haori", "Haori"], ["shuriken", "Shuriken"]]
ND_VAULT() {
    ids := []
    for t in ND_TREASURES()
        ids.Push(t[1])
    return ids
}
ND_SHOP() {
    ids := ND_VAULT()
    ids.InsertAt(ids.Length - 2, "room_key")
    return ids
}

NdOrderText(v, all) {
    list := [], have := Map(), last := 0, same := true, out := ""
    for part in StrSplit(v, ",", " ") {
        id := LTrim(part, "-"), at := IndexOf(all, id)
        if !at || have.Has(id)
            continue
        off := SubStr(part, 1, 1) = "-", same := same && at > last && !off, last := at
        have[id] := true, list.Push((off ? "-" : "") id)
    }
    if same && have.Count >= 5
        list := [], have := Map()
    before := "", few := have.Count && have.Count < 8
    for id in all {
        if !have.Has(id) {
            at := few ? list.Length + 1 : 1
            for i, one in list
                if !few && LTrim(one, "-") = before
                    at := i + 1
            list.InsertAt(at, id)
        }
        before := id
    }
    for id in list
        out .= (out = "" ? "" : ",") id
    return out
}
NdShopText(v) => NdOrderText(v, ND_SHOP())
NdVaultText(v) => NdOrderText(v, ND_VAULT())

NdTreasureOf(txt) {
    best := 0, all := NdLetters(txt)
    for t in ND_TREASURES()
        if NdCurseIs(txt, t[2]) && (!best || StrLen(t[2]) > StrLen(best.name)) && (t[1] != "katana" || NdOff(SubStr(all, 1, 6), "katana") <= 1)
            best := {id: t[1], name: t[2]}
    if best
        return best
    for t in ND_TREASURES()
        if StrLen(want := NdLetters(t[2])) >= 8 && NdInside(all, want) <= StrLen(want) // 6
            return {id: t[1], name: t[2]}
    return 0
}

NdInside(txt, want) {
    row := [], best := StrLen(want)
    loop StrLen(want) + 1
        row.Push(A_Index - 1)
    loop StrLen(txt) {
        ch := SubStr(txt, A_Index, 1), was := row[1], row[1] := 0
        loop StrLen(want) {
            keep := row[A_Index + 1]
            row[A_Index + 1] := Min(keep + 1, row[A_Index] + 1, was + (ch = SubStr(want, A_Index, 1) ? 0 : 1)), was := keep
        }
        best := Min(best, row[StrLen(want) + 1])
    }
    return best
}

NdLooks() {
    static list := 0
    if IsObject(list)
        return list
    list := []
    try loop read A_ScriptDir "\Lib\newdungeon_treasures.txt" {
        f := StrSplit(A_LoopReadLine, "|", " `r")
        if f.Length < 2 || StrLen(f[2]) != 384
            continue
        v := []
        loop 192
            v.Push(Integer("0x" SubStr(f[2], A_Index * 2 - 1, 2)))
        list.Push({id: f[1], v: v})
    }
    return list
}

NdTreasureLook(cx, cy, size, star := false, &first := 999) {
    mine := []
    try {
        scr := NdPixels(&ox, &oy)
        loop 8 {
            gy := A_Index - 1
            loop 8 {
                gx := A_Index - 1, sr := 0, sg := 0, sb := 0
                loop 9 {
                    sx := Mod(A_Index - 1, 3), sy := (A_Index - 1) // 3
                    NdRgb(scr, ox + Floor(cx + ((gx + (sx + 0.5) / 3) / 8 - 0.5) * 0.7 * size), oy + Floor(cy + ((gy + (sy + 0.5) / 3) / 8 - 0.5) * 0.7 * size), &r, &g, &b)
                    sr += r, sg += g, sb += b
                }
                mine.Push(sr / 9, sg / 9, sb / 9)
            }
        }
    }
    if mine.Length != 192
        return 0
    best := 0, first := 999, second := 999
    for one in NdLooks() {
        sum := 0
        for i, want in one.v
            if !star || Mod((i - 1) // 3, 8) > 2 || (i - 1) // 24 > 2
                sum += Abs(want - mine[i])
        sum /= star ? 165 : 192
        if sum < first
            second := first, first := sum, best := one.id
        else if sum < second
            second := sum
    }
    if !best || first > (star ? 14 : 18) || second < first * 1.3
        return 0
    if best = "hidden_treasure"
        return {id: best, name: "Hidden Treasure"}
    for t in ND_TREASURES()
        if t[1] = best
            return {id: t[1], name: t[2]}
    return 0
}

NdShopRank(id) {
    if id = "hidden_treasure"
        return cfg.Get("ndShopHidden", 1) ? 900 : 0
    if NdUseless(id)
        return 0
    for i, part in StrSplit(NdShopText(cfg.Get("ndShop", "")), ",")
        if part = id
            return i
    return 0
}

NdShopY(i) => Round(206.5 + (i - 1) * 44.5)
NdShopGold(r, g, b) => r >= 190 && g >= 140 && b <= 160 && r >= b + 70
NdShopRed(r, g, b) => r >= 200 && g <= 110 && b <= 110

NdShopIcon(y) {
    if item := NdItemAt("newdungeon_shop.txt", 370, y - 10, 25, 10)
        return item
    item := NdItemAt("newdungeon_shop.txt", 370, y - 10, 25)
    return item && item.id = "room_key" ? item : 0
}

NdShopNameOf(txt) => RegExMatch(txt, "i)room +ke[yv]") ? {id: "room_key", name: "Room Key"} : NdTreasureOf(txt)

NdShopRow(i) {
    y := NdShopY(i)
    if ColorShare(576, y - 11, 624, y - 5, NdShopGold) < 0.7
        return 0
    white := 0, red := 0, item := NdShopIcon(y)
    try {
        scr := NdPixels(&ox, &oy)
        loop 41 {
            x := 589 + A_Index
            loop 15 {
                NdRgb(scr, ox + x, oy + y - 8 + A_Index, &r, &g, &b)
                white += Min(r, g, b) >= 200, red += NdShopRed(r, g, b)
            }
        }
    }
    if !item
        item := NdTreasureLook(384.5, y, 29)
    if !item {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            item := NdShopNameOf(OCR.FromRect(ox + 420, oy + y - 16, 140, 17, OcrLang(), {scale: 3, grayscale: true}).Text)
        }
    }
    return {y: y, id: item ? item.id : "", name: item ? item.name : "an item it doesn't know", can: white >= 12 && red < 12}
}

NdPriceOf(txt) {
    txt := RegExReplace(RegExReplace(txt, "[OoQD]", "0"), "[Il|]", "1")
    txt := RegExReplace(txt, "(?<=\d)[ .,](?=\d)")
    return RegExMatch(txt, "\d{2,5}", &m) ? Integer(m[0]) : 0
}

NdShopPrice(y) {
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}, {scale: 4}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            if n := NdPriceOf(OCR.FromRect(ox + 589, oy + y - 11, 42, 22, OcrLang(), tf).Text)
                return n
        }
    }
    return 0
}

NdShopCheaper(a, b) {
    for row in [a, b]
        if !row.HasOwnProp("price")
            row.price := NdShopPrice(row.y)
    return a.price && b.price && a.price < b.price
}

NdShopCoins() => NdSig(616, 159, 639, 170, 1)

NdShopPaid(coins) {
    hidden := 0, shown := 0
    loop 100 {
        Stale()
        if NdShopUp() {
            if NdSigDiff(coins, NdShopCoins()) > 0.04
                return true
            if ++shown >= (hidden ? 6 : 16)
                return false
        } else {
            shown := 0
            if Mod(++hidden, 5) = 4
                Clk(250, 400)
        }
        Wait(250)
    }
    return false
}

NdShopShot() {
    dir := A_ScriptDir "\Logs\Shop"
    try {
        DirCreate dir
        name := "shop_" FormatTime(, "yyyy-MM-dd_HH-mm-ss") ".png"
        Stale()
        if CaptureGamePng(dir "\" name)
            AddLog("NewDungeons: saved a picture of the Shop: Logs\Shop\" name)
    }
}

NdShop() {
    global ndShopped := true
    Step("NewDungeons: Shop")
    RbxMove(250, 400)
    Wait(800)
    NdShopShot()
    bought := Map(), tried := Map(), told := false
    loop 10 {
        Stale()
        if !NdShopUp()
            break
        best := 0, bestRank := 0, list := ""
        loop 5 {
            row := NdShopRow(A_Index)
            if !row
                continue
            list .= (list = "" ? "" : ", ") row.name (row.can ? "" : " (not enough coins)")
            if row.id = "" && NdShotsOn() && NdIsNew("shopitem", NdSig(370, row.y - 10, 398, row.y + 9, 2), 0.2)
                NdShot("shop")
            rank := NdShopRank(row.id)
            if !row.can || !rank || tried.Has(row.y) || bought.Get(row.id, 0) >= (row.id = "room_key" || row.id = "hidden_treasure" ? 5 : 1)
                continue
            if !best || rank < bestRank || rank = bestRank && NdShopCheaper(row, best)
                best := row, bestRank := rank
        }
        if !told
            told := true, AddLog("NewDungeons: Shop: " (list = "" ? "nothing to buy" : list))
        if !best
            break
        coins := NdShopCoins()
        Clk(600, best.y)
        RbxMove(250, 400)
        if NdShopPaid(coins)
            bought[best.id] := bought.Get(best.id, 0) + 1, (best.id = "hidden_treasure" ? tried[best.y] := true : 0), AddLog("NewDungeons: bought " best.name (best.HasOwnProp("price") && best.price ? " for " best.price : ""))
        else
            tried[best.y] := true, AddLog("NewDungeons: couldn't buy " best.name)
        Wait(700)
        Stale()
        if !NdShopUp() {
            NdScreen("shop_bought")
            NdStop("shop", "a window it doesn't know opened in the Shop")
            return
        }
    }
    NdLeaveShop()
}

NdLeaveShop() {
    AddLog("NewDungeons: leaving the Shop")
    global ndShopped := true
    left := 0, sure := 0
    loop 8 {
        Stale()
        if !NdShopUp()
            break
        if NdLeaveAsk(&by) {
            if ++sure > 4
                break
            Clk(322, by)
            WaitFor(() => (Stale(), !NdLeaveAsk()), 3000, 250)
        } else {
            if ++left > 3
                break
            Clk(344, 439)
            WaitFor(() => (Stale(), !NdShopUp() || NdLeaveAsk()), 4000, 250)
        }
        Wait(500)
    }
    if WaitFor(() => (Stale(), NdMapUp() || NdOverUp()), 10000, 250) {
        Wait(500)
        return
    }
    NdStop("shop_left", "leaving the Shop didn't get back to the map")
}

NdEnter(room, bx, by) {
    AddLog("NewDungeons: pressing Enter on the " NdName(room))
    Clk(bx, by)
    if room.name = "Secret Room" {
        NdSecret()
        return
    }
    if room.name = "Hidden Room" || room.name = "Lotus Garden" || room.name = "Forge" {
        NdHidden()
        return
    }
    asked := 0
    while room.name = "Shop" && asked < 3 && WaitFor(() => (Stale(), NdShopUp() || NdAskUp(, NdRed)), 4000, 250) && !NdShopUp() && NdAskUp(&by, NdRed) {
        asked++
        Clk(322, by)
        RbxMove(565, 200)
        Wait(800)
    }
    if WaitFor(() => (Stale(), NdShopUp() || NdShrineUp() || NdVaultUp()), 8000, 250) {
        NdShopUp() ? NdShop() : NdVaultUp() ? NdVault() : NdShrine()
        return
    }
    NdShot("inside")
    NdStop("", "the inside of this room isn't known yet. Send the inside_... picture from Logs\newdungeons, or a recording")
}

NdMapGuess(ms := 4000) {
    global curMap, mapHow
    if cfg.Get("mode", "") != "NewDungeons" || curMap != "Unknown"
        return false
    t0 := A_TickCount
    loop {
        Stale()
        if (name := MinimapMap(&score)) != ""
            break
        if A_TickCount - t0 >= ms
            return false
        Wait(300)
    }
    curMap := name, mapHow := "minimap"
    AddLog("Map: " name "  (minimap, " Round(score * 100) "%)")
    UpdateMapLabel()
    return true
}

NdHiddenAsk() => NdDealAsk("hidden|stays|until|enter +room", false, "boss|shop")

NdHidden() {
    static missed := 0
    Step("NewDungeons: Hidden Room")
    global ndBlind, ndShopped, ndShrined
    pressed := 0, gone := 0, stay := 0, left := false, name := ""
    loop 200 {
        Wait(250)
        Stale()
        if NdShopUp() || NdShrineUp() || NdVaultUp() {
            missed := 0
            AddLog("NewDungeons: the Hidden Room is a " (NdShopUp() ? "Shop" : NdVaultUp() ? "Vault" : "Shrine"))
            NdShopUp() ? NdShop() : NdVaultUp() ? NdVault() : NdShrine()
            return
        }
        if NdSecretUp() && NdSecretAsk() {
            missed := 0
            NdSecret()
            return
        }
        if NdAskUp(&by) || NdAskUp(&by, NdRed) && NdShopAsk() {
            gone := 0, stay := 0
            if ++pressed > 4
                break
            AddLog("NewDungeons: pressing Enter in the window")
            Clk(322, by)
            RbxMove(565, 200)
            Wait(1000)
            continue
        }
        if NdMapUp() {
            gone := 0
            if ++stay >= 24
                break
            continue
        }
        if NdOverUp() {
            gone := 0
            continue
        }
        left := left || !IsLoaded()
        name := pressed && left ? MapFromLoadingText() : ""
        if ++gone < 16 && name = ""
            continue
        missed := 0
        if !left
            WaitFor(() => (Stale(), !IsLoaded()), 15000, 250)
        ndShopped := false, ndShrined := false, ndBlind := true
        AddLog("NewDungeons: entering the Hidden Room" (name != "" ? ", the loading screen says " name : ""))
        LoadStage(name)
        return
    }
    if NdMapUp() && !NdAskUp() && ++missed < 3 {
        AddLog("NewDungeons: still on the map, looking at the rooms again")
        return
    }
    missed := 0
    NdShot("inside")
    NdStop("", "the Hidden Room didn't open, or its inside isn't known yet. Send the inside_... picture from Logs\newdungeons")
}

NdShopAsk() => NdDealAsk("enter +shop|shop\?|coins", false, "boss|unused|depth")

NdSecretAsk() {
    for tf in [{scale: 3, grayscale: true}, {scale: 2}, {scale: 3, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            if RegExMatch(OCR.FromRect(ox + 240, oy + 155, 320, 45, OcrLang(), tf).Text, "i)secret")
                return true
        }
    }
    return false
}

NdGotText(txt) => RegExMatch(txt, "i)([a-z][a-z' -]+[a-z])\s*\(", &m) ? m[1] : ""

NdSecret() {
    Step("NewDungeons: Secret Room")
    pressed := 0, hidden := 0, back := 0, got := "", curse := ""
    loop 120 {
        Wait(250)
        Stale()
        if NdSecretUp(&by) {
            back := 0
            if ++pressed > 3
                break
            Clk(322, by)
            RbxMove(250, 400)
            Wait(1000)
            continue
        }
        if NdMapUp() {
            back++
            if pressed && curse = "" && back <= 8
                curse := NdGotCurse()
            if pressed && back >= (hidden >= 2 ? 3 : 20) {
                if curse = "" && got != "" && RegExMatch(got, "i)curs")
                    curse := NdCurseName(got, true)
                AddLog("NewDungeons: opened the Secret Room" (got = "" ? "" : ", got " got))
                global ndTook := curse
                return
            }
            if !pressed && back >= 24
                break
            continue
        }
        back := 0
        if !pressed || Mod(++hidden, 5) != 4
            continue
        try {
            WinGetClientPos &ox, &oy, , , RBX
            if (name := NdGotText(OCR.FromRect(ox + 200, oy + 398, 400, 36, OcrLang(), {scale: 2, grayscale: true}).Text)) != ""
                got := name
        }
        NdScreen("secret")
        Clk(250, 400)
    }
    if NdOverUp()
        return
    NdStop("secret", "the Secret Room didn't open")
}

NdCurseText(v) {
    out := "", have := Map(), n := 0
    have.CaseSense := false
    for part in StrSplit(v, ",") {
        name := SubStr(Trim(RegExReplace(RegExReplace(part, "[^A-Za-z' -]"), "\s+", " ")), 1, 40)
        if StrLen(RegExReplace(name, "[^A-Za-z]")) < 3 || have.Has(name) || n >= 40
            continue
        have[name] := true, n++, out .= (out = "" ? "" : ",") name
    }
    return out
}

NdCurseMerge() {
    for key, file in Map("ndCurseAvoid", "newdungeon_roomcurses.txt", "ndCurseReject", "newdungeon_curses.txt")
        for item in NdItemList(file)
            if item.name != "Curse of Banishment" && !InStr("," cfg["ndCurseSeen"] ",", "," item.name ",")
                cfg["ndCurseSeen"] := NdCurseText(cfg["ndCurseSeen"] "," item.name), cfg[key] := NdCurseText(cfg[key] "," item.name)
}

NdLetters(txt) => StrLower(RegExReplace(StrReplace(StrReplace(txt, "0", "o"), "1", "l"), "[^A-Za-z]"))

NdOff(a, b) {
    row := []
    loop StrLen(b) + 1
        row.Push(A_Index - 1)
    loop StrLen(a) {
        i := A_Index, was := row[1], row[1] := i
        loop StrLen(b) {
            keep := row[A_Index + 1]
            row[A_Index + 1] := Min(keep + 1, row[A_Index] + 1, was + (SubStr(a, i, 1) = SubStr(b, A_Index, 1) ? 0 : 1)), was := keep
        }
    }
    return row[StrLen(b) + 1]
}

NdCurseIs(txt, name) {
    words := []
    for w in StrSplit(RegExReplace(StrReplace(txt, "-", " "), "\s+", " "), " ")
        if (w := NdLetters(w)) != ""
            words.Push(w)
    parts := 0
    all := StrSplit(StrReplace(name, "-", " "), " ")
    for want in all {
        want := NdLetters(want)
        if want = "" || want = "curse" || want = "of" || want = "the"
            continue
        parts++, hit := false
        for w in words
            hit := hit || NdOff(w, want) <= (StrLen(want) = 3 && StrLen(w) = 3 && all.Length > 1 ? 1 : StrLen(want) // 4)
        if !hit
            return false
    }
    return parts > 0
}

NdCurseListed(txt, key := "ndCurseReject") {
    for name in StrSplit(cfg.Get(key, ""), ",")
        if name != "" && NdCurseIs(txt, name)
            return name
    return ""
}

NdCurseKnown(txt, file := "newdungeon_curses.txt") {
    for item in NdItemList(file)
        if NdCurseIs(txt, item.name)
            return true
    return false
}

NdAvoided(c) => c.name = "Cursed Room" && (c.HasOwnProp("skip") || c.HasOwnProp("curse") && NdCurseListed(c.curse, "ndCurseAvoid") != "")

NdCurseName(txt, both := false) {
    for item in NdItemList("newdungeon_roomcurses.txt")
        if NdCurseIs(txt, item.name)
            return item.name
    if both
        for item in NdItemList("newdungeon_curses.txt")
            if NdCurseIs(txt, item.name)
                return item.name
    name := NdCurseListed(txt, "ndCurseAvoid")
    return name = "" && both ? NdCurseListed(txt) : name
}

NdCurseTip(p, &name, &label := false, both := false) {
    name := "", label := false
    RbxMove(p.x, p.y)
    try MouseMove 1, 0, , "R"
    Wait(800)
    Stale()
    for try_ in [[26, 44, {scale: 4, grayscale: true}], [26, 44, {scale: 4, grayscale: true, invertcolors: true}], [26, 44, {scale: 3}], [18, 38, {scale: 3, grayscale: true}], [18, 38, {scale: 5, grayscale: true}], [18, 38, {scale: 2}], [18, 38, {scale: 6, grayscale: true, invertcolors: true}]] {
        known := ""
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := Trim(RegExReplace(OCR.FromRect(ox + p.x + 74, oy + p.y + try_[1], 150, try_[2], OcrLang(), try_[3]).Text, "\s+", " "))
            label := label || RegExMatch(txt, "i)curs")
            if name = "" && RegExMatch(txt, "i)\bof +(the +)?(?!the\b)([a-z]{3,})")
                name := txt
            if RegExMatch(txt, "i)\bof\b|curs")
                known := NdCurseName(txt, both)
        }
        if known != ""
            return known
        if name = "" && A_Index >= (label ? 7 : 4)
            break
    }
    return ""
}

NdCurseHover(c) {
    name := "", known := ""
    for p in NdItems(c.what)
        if (known := NdCurseTip(p, &name)) != "" || name != ""
            break
    RbxMove(565, 200)
    Wait(400)
    Stale()
    return known != "" ? known : name
}

NdCurseMark() {
    left := 999, top := 0, rows := Map(), dots := []
    try {
        scr := NdPixels(&ox, &oy)
        loop 19 {
            y := 155 + A_Index
            loop 49 {
                x := 481 + A_Index
                NdRgb(scr, ox + x, oy + y, &r, &g, &b)
                if r >= 200 && g >= 60 && g <= 135 && b >= 60 && b <= 135 && Abs(g - b) <= 20
                    dots.Push([x, y]), left := Min(left, x), top := top ? top : y
            }
        }
    }
    for d in dots
        rows[d[2] - top] := rows.Get(d[2] - top, 0) | 1 << (d[1] - left)
    out := ""
    for y, bits in rows
        out .= (out = "" ? "" : ".") bits
    return out
}
NdCurseNum(mark) {
    static known := Map("28.50.99.99.99.38.28", 0, "12.14.12.12.12.12.63", 1, "62.99.112.60.30.7.127", 2, "126.48.24.60.96.99.62", 3, "56.60.54.51.127.48.48", 4)
    return known.Get(mark, -1)
}

NdHaveList() {
    list := []
    for name in StrSplit(cfg.Get("ndHave", ""), ",")
        if name != ""
            list.Push(name)
    return list
}
NdHaveSet(text) {
    cfg["ndHave"] := NdCurseText(text)
    SaveConfig()
    UI("ndHave", cfg["ndHave"])
}
NdHaveAdd(name) {
    if name = "" || IndexOf(NdHaveList(), name)
        return false
    NdHaveSet(cfg.Get("ndHave", "") "," name)
    AddLog("NewDungeons: you got " name ", added to My curses")
    return true
}
NdBagCursed() {
    hits := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 58 {
            y := 351 + A_Index
            loop 40 {
                NdRgb(scr, ox + 159 + A_Index, oy + y, &r, &g, &b)
                hits += r >= 150 && g <= 80 && b <= 90 || b >= 150 && r >= 90 && g <= 90
            }
        }
    }
    return hits >= 6
}

NdHaveClear(why := "the dungeon ended") {
    global ndMark := "", ndTook := "", ndGave := []
    if !NdHaveList().Length
        return
    NdHaveSet("")
    AddLog("NewDungeons: " why ", My curses is empty again")
}

NdGotCurse() {
    for tf in [{scale: 2, grayscale: true}, {scale: 3}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 150, oy + 408, 500, 72, OcrLang(), tf).Text
            if RegExMatch(txt, "i)curse +[o0]f *(.*)", &m) && (name := NdCurseName("Curse of " m[1], true)) != ""
                return name
        }
    }
    return ""
}

NdCurseIcons() {
    static list := 0
    if IsObject(list)
        return list
    list := []
    try loop read A_ScriptDir "\Lib\newdungeon_curseicons.txt" {
        f := StrSplit(A_LoopReadLine, "|", " `r")
        if f.Length < 4 || StrLen(f[4]) != 288
            continue
        v := []
        loop 144
            v.Push(Integer("0x" SubStr(f[4], A_Index * 2 - 1, 2)))
        list.Push({name: f[1], red: f[2] = "R", wide: Number(f[3]), v: NdEven(v)})
    }
    return list
}
NdEven(v) {
    sum := 0, all := 0, out := []
    for n in v
        sum += n
    sum /= v.Length
    for n in v
        out.Push(n - sum), all += (n - sum) ** 2
    all := Sqrt(all) + 0.000001
    for i, n in out
        out[i] := n / all
    return out
}
NdCurseIconAt(cx, cy, half, least, lead, lit := 140) {
    px := [], x0 := 99, x1 := -1, y0 := 99, y1 := -1, hits := 0, rs := 0, bs := 0, side := half * 2
    try {
        scr := NdPixels(&ox, &oy)
        loop side {
            y := A_Index - 1
            loop side {
                x := A_Index - 1
                NdRgb(scr, ox + cx - half + x, oy + cy - half + y, &r, &g, &b)
                top := Max(r, g, b), px.Push(top)
                if top >= lit && top - Min(r, g, b) >= 90
                    hits++, rs += r, bs += b, x0 := Min(x0, x), x1 := Max(x1, x), y0 := Min(y0, y), y1 := Max(y1, y)
            }
        }
    }
    if hits < 8 || px.Length != side * side
        return ""
    w := x1 - x0 + 1, h := y1 - y0 + 1, red := bs <= rs * 0.9, v := []
    loop 144 {
        gx := Mod(A_Index - 1, 12), gy := (A_Index - 1) // 12, sum := 0
        loop 9
            sum += px[(y0 + Floor((gy + ((A_Index - 1) // 3 + 0.5) / 3) / 12 * h)) * side + x0 + Floor((gx + (Mod(A_Index - 1, 3) + 0.5) / 3) / 12 * w) + 1]
        v.Push(sum / 9)
    }
    v := NdEven(v), best := "", first := -9, second := -9
    for one in NdCurseIcons() {
        if one.red != red
            continue
        like := -Abs(Ln(w / h / one.wide)) * 0.5
        for i, n in one.v
            like += n * v[i]
        if like > first
            second := first, first := like, best := one.name
        else if like > second
            second := like
    }
    return first >= least && first - second >= lead ? best : ""
}
NdCurseIconOf(cx, cy, half, least, lead) => (name := NdCurseIconAt(cx, cy, half, least, lead)) != "" ? name : NdCurseIconAt(cx, cy, half, least, lead, 180)
NdCurseFill(n) {
    loop n < 0 ? 3 : Min(n, 5) {
        if n >= 0 && NdHaveList().Length >= n
            return
        NdHaveAdd(NdCurseIconOf(3 + A_Index * 32, 444, 15, 0.65, 0.15))
    }
    loop Max(n, 0) {
        if NdHaveList().Length >= n
            return
        row := (A_Index - 1) // 2, alone := A_Index = n && Mod(n, 2)
        NdHaveAdd(NdCurseIconOf(alone ? 178 : Mod(A_Index, 2) ? 170 : 187, 352 + Round(row * 15.5), 8, 0.5, 0.2))
    }
}

NdHudCurses() {
    list := []
    loop 5
        if (name := NdCurseIconOf(2 + A_Index * 32, 433, 15, 0.65, 0.15)) != ""
            list.Push(name)
    return list
}
NdCurseHud() {
    global ndGave
    seen := Map(), names := []
    if WaitFor(() => (Stale(), NdViewUp()), 4000, 250)
        loop 3 {
            if A_Index > 1
                Wait(250), Stale()
            if NdViewUp()
                for name in NdHudCurses()
                    if (seen[name] := seen.Get(name, 0) + 1) = 2
                        names.Push(name)
        }
    if ndTook != "" && !IndexOf(names, ndTook)
        names.Push(ndTook)
    for name in names
        if NdHaveAdd(name)
            ndGave.Push(name)
}
NdGaveBack(n) {
    global ndGave
    list := NdHaveList(), gone := ""
    while n >= 0 && ndGave.Length && list.Length > n
        if at := IndexOf(list, name := ndGave.Pop())
            list.RemoveAt(at), gone .= (gone = "" ? "" : ", ") name
    ndGave := []
    if gone = ""
        return
    text := ""
    for name in list
        text .= (text = "" ? "" : ",") name
    NdHaveSet(text)
    AddLog("NewDungeons: you didn't keep " gone ", removed from My curses")
}

NdCurseSync() {
    global ndMark, ndTook, ndBlind := false
    static told := ""
    mark := NdCurseMark()
    if mark = ""
        return
    was := ndMark, ndMark := mark
    if was != "" && was != mark && NdCurseNum(mark) != 0
        NdHaveAdd(ndTook)
    ndTook := ""
    n := NdCurseNum(mark)
    NdGaveBack(n)
    if n > NdHaveList().Length || n < 0 && was != "" && was != mark
        NdCurseFill(n)
    have := NdHaveList().Length
    if n >= 0 && n != have && told != n "/" have
        told := n "/" have, AddLog("NewDungeons: the game shows " n " curse" (n = 1 ? "" : "s") ", My curses has " have ". You can fix it in ModeConfig > Conditionals")
}

NdSummonText(v) {
    out := ""
    loop 6
        if InStr(v, A_Index)
            out .= A_Index
    return out
}

ND_CONDS() => [["Curse of the Summoner", "ndCurseUnits", "ndSummonSlots"], ["Curse of Isolation", "ndIsoUnits", "ndIsoSlots"]]

NdSlotSkip(slot) {
    if cfg.Get("mode", "") != "NewDungeons"
        return ""
    for c in ND_CONDS()
        if cfg.Get(c[2], 0) && InStr(cfg.Get(c[3], ""), slot) && IndexOf(NdHaveList(), c[1])
            return c[1]
    return NdSlotBan(slot)
}

NdStepSkip(st) {
    if st.kind != "place" && st.kind != "upgrade" && st.kind != "auto" && st.kind != "prio"
        return ""
    if (why := NdSlotSkip(st.slot)) != ""
        return "slot " st.slot " (" why ")"
    if st.kind = "auto" && st.HasOwnProp("onSlot") && st.onSlot && !(st.HasOwnProp("onAcc") && st.onAcc) && (why := NdSlotSkip(st.onSlot)) != ""
        return "slot " st.onSlot " (" why ")"
    return ""
}

NdOneEach() => cfg.Get("mode", "") = "NewDungeons" && IndexOf(NdHaveList(), "Curse of Solitude") > 0
NdCap(n) => NdOneEach() ? Min(n, 1) : n

global ndTight := {mark: -1, step: 1}
NdGap() {
    if cfg.Get("mode", "") != "NewDungeons" || !IndexOf(NdHaveList(), "Curse of Repulsion")
        return 0
    return [66, 44, 22][ndTight.mark = stageStart ? ndTight.step : 1]
}
NdTighter() {
    global ndTight
    if !(was := NdGap())
        return
    if ndTight.mark != stageStart
        ndTight := {mark: stageStart, step: 1}
    if ndTight.step >= 3
        return
    ndTight.step++
    AddLog("NewDungeons: no room left with this much space between units (Curse of Repulsion), trying " NdGap() " px instead of " was)
}
NdCapTag() => NdOneEach() || NdGap() ? "|" (NdOneEach() ? "one" : "") (NdGap() ? "big" : "") : ""

NdOneStep(st, placed, &why) {
    why := ""
    if st.kind != "place" || !NdOneEach()
        return st
    if placed {
        why := "slot " st.slot " is already placed (Curse of Solitude)"
        return st
    }
    if st.count > 1
        st := st.Clone(), st.count := 1
    return st
}

NdKeepSteps(steps) {
    keep := [], placed := Map()
    for st in steps {
        if (why := NdStepSkip(st)) = ""
            st := NdOneStep(st, placed.Get(st.slot, 0), &why)
        if why != "" {
            AddLog("Step " A_Index " skipped: " why)
            continue
        }
        if st.kind = "place"
            placed[st.slot] := 1
        else if st.kind = "auto" && st.HasOwnProp("onSlot") && st.onSlot && !(st.HasOwnProp("onAcc") && st.onAcc)
            placed[st.onSlot] := 0
        keep.Push(st)
    }
    return keep
}

NdCurseRoom(c) {
    if c.name != "Cursed Room"
        return "go"
    if !c.HasOwnProp("curse") || c.curse = ""
        c.curse := NdCurseHover(c)
    if NdAvoided(c)
        return "avoid"
    if NdCurseKnown(c.curse, "newdungeon_roomcurses.txt")
        return "go"
    if !cfg.Get("ndCurseSkip", 0)
        return "stop"
    c.skip := true
    return "avoid"
}

NdShrineRead() {
    icon := NdItemAt("newdungeon_curses.txt", 331, 333, 25, 12), first := ""
    for tf in [{scale: 4, grayscale: true}, {scale: 4, grayscale: true, invertcolors: true}, {scale: 3}, {scale: 5, grayscale: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := Trim(RegExReplace(OCR.FromRect(ox + 380, oy + 321, 132, 18, OcrLang(), tf).Text, "\s+", " "))
            if NdCurseListed(txt) != "" || NdCurseKnown(txt)
                return txt
            if first = "" && RegExMatch(txt, "i)\bof +(the +)?(?!the\b)([a-z]{3,})")
                first := txt
        }
    }
    return icon ? icon.name : first
}

NdShrine() {
    global ndShrined := true
    Step("NewDungeons: Shrine")
    RbxMove(250, 400)
    Wait(1200)
    Stale()
    curse := NdShrineRead(), listed := NdCurseListed(curse)
    if NdShotsOn() && NdIsNew("curse", NdSig(331, 333, 359, 351, 2), 0.2)
        NdShot("curse")
    known := NdCurseKnown(curse), skip := cfg.Get("ndShrineSkip", 0)
    if listed = "" && !known && !skip {
        NdStop("curse", "Shrine with " (curse = "" ? "a curse it couldn't read" : "a curse it doesn't know: " curse) ". Accept or Reject it yourself, then press Start")
        return
    }
    accept := listed = "" && known
    global ndTook := accept ? NdCurseName(curse, true) : ""
    AddLog("NewDungeons: Shrine: " (curse = "" ? "couldn't read the curse" : curse) ", " (listed = "" && !known ? "unknown: Reject" : accept ? "switched off on your reject list: Accept" : "on your reject list: Reject"))
    NdAfter(NdShrineUp, () => accept ? Clk(537, 341) : Clk(343, 450), "reject|accept|shrine|curse|deal", "shrine", "the Shrine didn't go back to the map")
}

NdAfter(isUp, press, words, tag, why) {
    clicks := 0, seen := 0, hidden := 0, asked := 0
    loop 100 {
        Stale()
        if NdMapUp() && !NdAskUp(, NdRed) {
            Wait(500)
            return
        }
        if isUp() {
            hidden := 0
            if Mod(seen++, 16) = 0 {
                if ++clicks > 2
                    break
                press()
                RbxMove(250, 400)
            }
        } else if NdAskUp(&by, NdRed) {
            if ++asked > 2 || !NdDealAsk(words)
                break
            Clk(322, by)
            Wait(1000)
        } else if hidden >= 24 && NdOverUp()
            return
        else if Mod(++hidden, 5) = 4 {
            NdScreen(tag "_after")
            if NdMapUp() || isUp()
                continue
            Clk(250, 400)
        }
        Wait(250)
    }
    if NdOverUp()
        return
    NdStop(tag, why)
}

NdPickGreen(r, g, b) => g >= 130 && g >= r + 60 && g >= b + 90
NdPicks() {
    spots := []
    try {
        scr := NdPixels(&ox, &oy)
        from := 0, last := 0, y := 200
        while y <= 425 {
            n := 0
            loop 13 {
                NdRgb(scr, ox + 492 + A_Index * 4, oy + y, &r, &g, &b)
                n += NdPickGreen(r, g, b) || g >= 140 && b >= 150 && r <= 90 && g >= r + 80
            }
            if n >= 6
                from := from ? from : y, last := y
            if from && (y - last > 8 || y >= 424) {
                if last - from >= 14 && last - from <= 34
                    spots.Push((from + last) // 2)
                from := 0
            }
            y++
        }
    }
    return spots
}
NdVaultUp() => ColorShare(360, 437, 440, 443, NdRed) >= 0.7 && ColorShare(300, 437, 336, 443, NdYellow) < 0.3 && ColorShare(464, 437, 500, 443, NdRed) < 0.3
    && !NdShrineUp() && NdPicks().Length >= 2

NdForgeUp() {
    n := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 520 {
            NdRgb(scr, ox + 240 + Mod(A_Index - 1, 26), oy + 194 + (A_Index - 1) // 26, &r, &g, &b)
            n += Max(r, g, b) >= 115 && b >= r + 6 && Max(r, g, b) - Min(r, g, b) <= 70
        }
    }
    return n >= 70 && NdVaultUp()
}

NdForgeLook(cx, cy, size) {
    best := 0, least := 999
    for dx in [0, -0.5, 0.5, -1, 1]
        for dy in [0, -1, 1] {
            t := NdTreasureLook(cx + dx, cy + dy, size, true, &far)
            if t && far < least
                best := t, least := far
        }
    return best
}

NdVaultRead(y, room, star := false) {
    cx := room > 74 ? 273.5 : 259, size := room > 74 ? 55 : 40
    if name := star ? NdForgeLook(cx, y, size) : NdTreasureLook(cx, y, size)
        return name
    top := Round(y - room / 2) + 6, high := Round(room) - 12, name := 0
    for tf in [{scale: 3, grayscale: true}, {scale: 3, grayscale: true, invertcolors: true}, {scale: 4}, {scale: 2}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            name := NdTreasureOf(OCR.FromRect(ox + 306, oy + top, 176, high, OcrLang(), tf).Text)
        }
        if name
            break
    }
    return name
}

NdVault() {
    if stageActive {
        ReadResult()
        FinishStage()
    }
    Step("NewDungeons: choosing a treasure")
    RbxMove(250, 400)
    Wait(1200)
    Stale()
    spots := NdPicks()
    if !NdVaultUp()
        return
    forge := NdForgeUp()
    if forge
        Step("NewDungeons: upgrading a treasure")
    NdScreen(forge ? "forge" : "vault")
    order := StrSplit(forge ? NdShopText(cfg.Get("ndShop", "")) : NdVaultText(cfg.Get("ndVault", "")), ","), best := 0, bestRank := 0, list := "", new := false, hid := false, pool := []
    room := (spots[spots.Length] - spots[1]) / (spots.Length - 1)
    for y in spots {
        t := NdVaultRead(y, room, forge), list .= (list = "" ? "" : ", ") (t ? t.name : "one it doesn't know"), new := new || !t
        if t && t.id = "hidden_treasure" {
            hid := true, pool.Push({y: y, name: t.name})
            continue
        }
        if !t {
            pool.Push({y: y, name: "one it doesn't know"})
            continue
        }
        rank := NdUseless(t.id) ? 0 : IndexOf(order, t.id)
        if rank
            pool.Push({y: y, name: t.name})
        else
            rank := NdUseless(t.id) ? 2000 : 1000 + IndexOf(order, "-" t.id)
        if !best || rank < bestRank
            best := {y: y, name: t.name}, bestRank := rank
    }
    AddLog("NewDungeons: " (forge ? "Forge, treasures to upgrade: " : "treasures to pick from: ") list)
    if new
        NdShot(forge ? "forge_new" : "vault_new")
    if new && !forge && !cfg.Get("ndVaultAny", 0) && !IndexOf(NdHaveList(), "Curse of Blindness") {
        NdStop("vault", "it doesn't recognise every treasure to pick from (" list "). Pick one yourself, then press Start")
        return
    }
    if new || hid
        best := pool[Random(1, pool.Length)]
    AddLog("NewDungeons: " (forge ? "upgrading " : "picking ") best.name (new || hid ? " at random" : forge ? " (your Shop list)" : ""))
    NdAfter(NdVaultUp, () => Clk(524, best.y), "pick|choose|take|treasure|upgrade|forge", "vault", "the treasure window didn't close after picking")
}

NdDealAsk(words, unread := false, never := "\bend\b|dungeon") {
    for tf in [{scale: 3, grayscale: true}, {scale: 2}, {scale: 3, grayscale: true, invertcolors: true}] {
        try {
            WinGetClientPos &ox, &oy, , , RBX
            txt := OCR.FromRect(ox + 240, oy + 235, 320, 90, OcrLang(), tf).Text
            if RegExMatch(txt, "i)" never)
                return false
            if RegExMatch(txt, "i)" words)
                return true
        }
    }
    return unread
}


NdBossAsk(boss := false) => NdDealAsk("boss|beating|unused", boss)

NdBattle(name, boss := false) {
    Step("NewDungeons: Start Battle")
    t0 := A_TickCount, pressed := 0
    while A_TickCount - t0 < 25000 {
        Stale()
        if NdAskUp(&by) || NdAskUp(&by, NdRed) && NdBossAsk(boss) {
            if ++pressed > 6
                break
            Clk(322, by)
            Wait(1200)
            continue
        }
        if !NdMapUp() {
            Wait(400)
            Stale()
            if !NdMapUp()
                break
            continue
        }
        Wait(300)
    }
    if NdMapUp() || NdAskUp() {
        NdStop("battle", "the battle didn't start")
        return
    }
    if !pressed && WaitFor(() => (Stale(), NdMapUp() || NdOverUp() || NdAskUp()), 5000, 250) {
        AddLog("NewDungeons: the map was closed before the battle, looking again")
        return
    }
    if !WaitFor(() => (Stale(), !NdOverUp() && !IsLoaded()), 15000, 250) {
        if NdOverUp() {
            NdStop("battle", "the battle didn't start")
            return
        }
    }
    global ndShopped := false, ndShrined := false
    AddLog("NewDungeons: entering the room" (name != "" ? " (" name ")" : ""))
    LoadStage(name)
}

NdLaterText(txt) => RegExMatch(txt, "i)\bl[ao]t[ec]r") ? true : false

NdSaysLater() {
    for area in [[340, 422, 120, 36], [370, 126, 260, 24]]
        for tf in [{scale: 3, grayscale: true}, {scale: 2}, {scale: 3, grayscale: true, invertcolors: true}] {
            try {
                WinGetClientPos &ox, &oy, , , RBX
                if NdLaterText(OCR.FromRect(ox + area[1], oy + area[2], area[3], area[4], OcrLang(), tf).Text)
                    return true
            }
        }
    return false
}

NdChests() {
    if stageActive {
        ReadResult()
        FinishStage()
    }
    Step("NewDungeons: Open Later")
    Wait(800)
    Stale()
    if !NdChestsUp()
        return
    if !NdSaysLater() {
        NdStop("chests", "the chests are here but it can't see Open Later (last floor?). Open them yourself, then press Start")
        return
    }
    AddLog("NewDungeons: floor boss beaten, keeping the chests: Open Later")
    loop 3 {
        Clk(400, 439)
        if WaitFor(() => (Stale(), !NdChestsUp()), 5000, 250) {
            WaitFor(() => (Stale(), NdFloorUp() || NdMapUp()), 5000, 250)
            return
        }
    }
    NdStop("chests", "Open Later didn't do anything")
}

global ndOpening := false

NdChestRare(y) {
    gold := 0
    try {
        scr := NdPixels(&ox, &oy)
        loop 11 {
            row := y - 14 + A_Index
            loop 76 {
                NdRgb(scr, ox + 416 + A_Index, oy + row, &r, &g, &b)
                gold += r >= 150 && g >= 110 && b <= 70
            }
        }
    }
    return gold >= 20
}

NdChestTotal(kind, add := 0) {
    static totals := Map()
    file := A_ScriptDir "\Settings\totals.ini"
    if !totals.Has(kind) {
        v := ""
        try v := IniRead(file, "AllTime", kind, "")
        totals[kind] := IsInteger(v) ? Integer(v) : 0
    }
    if add > 0 {
        totals[kind] += add
        try IniWrite totals[kind], file, "AllTime", kind
        catch as e
            AddLog("Couldn't save the all-time chests: " e.Message)
    }
    return totals[kind]
}

NdOpenChests() {
    global ndOpening, chestLost := false
    if stageActive {
        ReadResult()
        FinishStage()
    }
    Step("NewDungeons: opening the chests")
    Wait(800)
    Stale()
    if !NdLastUp()
        return
    AddLog("NewDungeons: final boss beaten, opening the chests")
    ChestsHook()
    n := 0, rares := 0, stuck := 0, lost := 0, away := 0, ndOpening := true
    try {
        loop 400 {
            Stale()
            if NdEndUp() || NdMapUp() || NdMenuUp()
                break
            if !NdLastUp() {
                if ++away > 20
                    break
                Wait(250)
                continue
            }
            away := 0
            row := NdLastRow(), rare := NdChestRare(row)
            Clk(562, row)
            if !WaitFor(() => (Stale(), !NdLastUp()), 2500, 100) {
                if ++stuck >= 4
                    break
                continue
            }
            stuck := 0, n++, rares += rare, stat.chests++
            NdChestTotal(rare ? "RareChests" : "NormalChests", 1)
            UpdateStats()
            if !CollectRewards() {
                chestLost := false
                if ++lost >= 3
                    break
            }
        }
    } finally {
        ndOpening := false
    }
    AddLog("NewDungeons: opened " n " chest" (n = 1 ? "" : "s") (n ? " (" n - rares " Normal, " rares " Rare)" : ""))
    if stuck >= 4
        NdStop("chests", "Open x1 didn't open a chest")
}

NdFinish() {
    global ndIntro, ndShopped, ndShrined, dungeonLoot
    Step("NewDungeons: End Dungeon")
    Wait(700)
    Stale()
    if !NdEndUp() && !NdRunUp()
        return
    clicks := 0, seen := 0, asked := 0, over := 0, ended := false
    loop 240 {
        Stale()
        if NdRunUp() {
            NdChooseRun()
            clicks := Max(clicks, 1), over := 0
            continue
        }
        if NdAskUp(&by, NdRed) {
            NdScreen("end_dungeon")
            if ++asked > 3 || !NdDealAsk("end|finish|leave|sure|dungeon|depth|save", true, "chest")
                break
            Clk(322, by)
            Wait(1200)
            continue
        }
        if NdEndUp() {
            over := 0
            if Mod(seen++, 24) = 0 {
                if ++clicks > 3
                    break
                AddLog("NewDungeons: all chests opened, End Dungeon")
                Clk(400, 439)
                RbxMove(400, 500)
            }
        } else if clicks && (NdMenuUp() || NdMapUp() || Det("Lobby") || NdOverUp() && ++over >= 12) {
            ended := true
            break
        } else if Mod(A_Index, 20) = 0
            NdScreen("end_dungeon")
        Wait(250)
    }
    if !ended {
        NdStop("end", NdEndUp() || NdAskUp(, NdRed) ? "End Dungeon didn't end the dungeon" : "it pressed End Dungeon, but doesn't know the screen that came after it")
        return
    }
    ndIntro := true, ndShopped := false, ndShrined := false
    NdHaveClear()
    stat.dungeons++
    UpdateStats()
    AddLog("NewDungeons: dungeon finished!")
    SendWebhook("Dungeon cleared", Summary(), 0x22C55E, [["Rewards this dungeon", LootText(dungeonLoot)], ["Since Start", LootText(chestLoot)]])
    dungeonLoot := Map()
}

NdChooseRun() {
    pick := cfg.Get("ndRunPick", 0), x := pick = 1 ? 523 : 276, name := pick = 1 ? "Use New" : "Keep Old"
    Step("NewDungeons: Choose a Run")
    if pick = 2
        NdStop("run", "Choose a Run: pick the run for the Depths yourself, then press Start")
    AddLog("NewDungeons: Choose a Run, pressing " name)
    loop 4 {
        if !NdAskUp(&by, NdRed) {
            Clk(x, 440)
            RbxMove(565, 200)
            WaitFor(() => (Stale(), NdAskUp(, NdRed) || !NdRunUp()), 3000, 150)
        }
        if !NdRunUp()
            return
        Wait(500)
        Stale()
        if NdAskUp(&by, NdRed) {
            Clk(322, by)
            RbxMove(565, 200)
            if WaitFor(() => (Stale(), !NdRunUp()), 4000, 150) {
                Wait(500)
                return
            }
        }
    }
    NdStop("run", "Choose a Run: " name " didn't do anything")
}

NdNextFloor() {
    if stageActive {
        ReadResult()
        FinishStage()
    }
    global ndIntro := true, ndShopped := false, ndShrined := false
    Step("NewDungeons: Next Floor")
    Wait(500)
    clicks := 0, seen := 0, asked := 0
    loop 160 {
        Stale()
        if NdAskUp(&by, NdRed) {
            if ++asked > 3 || !NdDealAsk("floor|next|unused|key|chest|sure", true, "end +(the +)?dungeon|give +up|\bquit")
                break
            Clk(322, by)
            Wait(1200)
            continue
        }
        if NdFloorUp() {
            if Mod(seen++, 24) = 0 {
                if ++clicks > 3
                    break
                AddLog("NewDungeons: floor cleared, Next Floor")
                Clk(400, 439)
                RbxMove(400, 500)
            }
        } else if NdMapUp() || NdMenuUp() || NdShopUp() || NdChestsUp() || NdLastUp() || Det("Lobby")
            return
        else if Mod(A_Index, 40) = 0
            NdScreen("next_floor")
        Wait(250)
    }
    if NdFloorUp() || NdAskUp(, NdRed)
        NdStop("floor", "Next Floor didn't open the next floor")
}

NdGoLobby() {
    Step("NewDungeons: Return to lobby")
    AddLog("NewDungeons: lost" (ndLosses > 1 ? " " ndLosses " times in a row" : "") ", pressing Return to lobby")
    gone := false
    loop 3 {
        Clk(400, 121)
        if gone := WaitFor(() => (Stale(), !NdRetryUp()), 4000, 250)
            break
    }
    if !gone
        return false
    global ndBack := true
    RbxMove(565, 200)
    t0 := A_TickCount, shot := false
    while A_TickCount - t0 < 100000 {
        Stale()
        if CheckConnection() || NdMapUp() || NdMenuUp()
            return true
        if Det("Lobby") {
            Wait(2000)
            return true
        }
        if !shot && A_TickCount - t0 > 20000
            shot := true, NdScreen("to_lobby")
        Wait(250)
    }
    NdStop("lobby", "Return to lobby didn't get back to the lobby")
    return true
}

NdRetry() {
    Step("NewDungeons: Retry")
    AddLog("NewDungeons: lost" (ndLosses > 1 ? " " ndLosses " times in a row" : "") ", pressing Retry")
    gone := false
    loop 3 {
        Clk(224, 121)
        if gone := WaitFor(() => (Stale(), !NdRetryUp()), 4000, 250)
            break
    }
    if !gone
        return false
    Wait(700)
    Stale()
    if !IsLoaded()
        NdScreen("retry")
    t0 := A_TickCount
    while A_TickCount - t0 < 8000 {
        Stale()
        if NdMapUp() || NdMenuUp() || Det("Lobby")
            return true
        if !IsLoaded() || Det("VoteStart")
            break
        Wait(250)
    }
    LoadStage(curMap = "Unknown" ? "" : curMap)
    return true
}

NdEnd() {
    global ndLosses, ndTook, ndBlind
    if stageActive {
        ReadResult()
        FinishStage()
        ndLosses := lastResult = "loss" ? ndLosses + 1 : 0
        if ndLosses >= 3 {
            ndLosses := 0
            NdStop("", "lost 3 rounds in a row")
            return
        }
    }
    Step("NewDungeons: Open Dungeon")
    t0 := A_TickCount, poke := 0, retries := 0
    while A_TickCount - t0 < 45000 {
        Stale()
        if ndBlind && (got := NdGotCurse()) != ""
            ndTook := got, ndBlind := false, AddLog("NewDungeons: the Hidden Room gave " got)
        if NdMapUp() || NdMenuUp() || NdShopUp() || NdVaultUp() || NdChestsUp() || NdFloorUp() || NdLastUp() || NdEndUp() || Det("Lobby")
            return
        if NdRetryUp() {
            home := cfg.Get("ndLossLobby", 1)
            if !retries++ && (home ? NdGoLobby() : NdRetry())
                return
            AddLog("NewDungeons: " (home ? "Return to lobby" : "Retry") " didn't work, pressing Open Dungeon")
            Clk(576, 121)
            if WaitFor(() => (Stale(), NdMapUp() || NdMenuUp()), 4000, 250)
                return
        }
        if NdOverUp() {
            Clk(488, 121)
            if WaitFor(() => (Stale(), NdMapUp() || NdMenuUp() || NdShopUp() || NdChestsUp() || NdFloorUp() || NdLastUp() || NdEndUp()), 4000, 250)
                return
        }
        if NdNextUp() {
            AddLog("NewDungeons: pressing Next")
            Clk(320, 394)
            WaitFor(() => (Stale(), !NdNextUp()), 2500, 250)
            Wait(500)
            continue
        }
        ms := A_TickCount - t0
        if ms > 3000 && A_TickCount - poke > 2000 {
            poke := A_TickCount
            NdScreen("after_round")
            if Det("Next")
                ClickDet("Next", 0, -40, 4000)
            else
                ClickAway()
        }
        if ms > 20000 && NdViewUp()
            Clk(101, 466)
        Wait(400)
    }
    NdStop("", "the round is over but Open Dungeon didn't show up. Send the after_round_... pictures from Logs\newdungeons")
}

NdStop(tag, why) {
    AddLog("NewDungeons: " why ". Stopping")
    if tag != ""
        NdShot("stop_" tag)
    SendWebhook("NewDungeons stopped", why, 0xF59E0B)
    Notify("NewDungeons stopped, see the log", "bad")
    StopMacro()
    Chk()
}
