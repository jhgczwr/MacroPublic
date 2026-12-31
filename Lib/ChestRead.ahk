global chestSeen := false, chestLost := false

ChestCode() {
    static mem := -1
    if mem != -1
        return mem
    mem := 0
    if A_PtrSize != 8
        return 0
    hex := "4157478d3c0941564529f8458d570141554154458d60ff555756534883ec58488bbc24c800000048898c24a0000000899424a800000048c70700000000c74708000000004539e20f8d700300008b8424c0000000440fafca31ed4589d344897c24448b8c"
        . "24a80000008d0480448964244889442430418d4702438d14090faf8424a8000000896c244089d589c38b8424a800000089de410fafc229d08944244c8b8424a8000000f7d848984c8d34850000000048638424a80000004c8d0c85000000008b8424a800"
        . "000083c00189c29085c90f88c80200004c63d5488bbc24a00000004c63c631db8b44244c4d29d0898c24a800000089d14e8d3c974a8d3c850000000041baffffffffc7442410ffffffff01e848897c24284189c889c2c744240cffffffff4489d0c74424"
        . "080000000044895c2434896c24388974243ceb4b488b8c24a0000000448d1c134d63db428b34994189f389f1400fb6f641c1eb100fb6fd450fb6db4439df440f4edf4139f3440f4fde4183fb5e0f8fd100000083c3014983c7044139d8744d399c24a800"
        . "00007fac4585d278e64189c38b4c24304529d34183c3014139cb7c1744015c2408448b5c240c894424104585db0f88cd01000083c30141baffffffff4983c7044139d875b60f1f00448b5c24348b6c24384489c28b74243c8b8c24a80000008b7c240839"
        . "7c24407d2a488b8424c80000008b5c240c897c244089388b44241029d8488b9c24c800000083c00189430444895b088b4424484183c30101cd01ce4139c30f8c98feffff8b6c24404883c45889e85b5e5f5d415c415d415e415fc3908b4c244485c90f8e"
        . "23ffffff488b7c2428894424184d89fcbd010000004489542414beff0000008954241c4e8d2c3fbfff000000895c242044895c24240f1f00418b1c24418b55004189db0fb6c74189d20fb6db41c1eb1041c1ea10450fb6db450fb6d24439d8410f4cc339"
        . "d80f4cc339c60f4ff00fb6c60fb6d24439d0410f4cc239d00f4cc239c70f4ff889e84d01f483c5014d01cd39c175a5448b5c2424448b5424148b4424188b54241c4183eb368b5c24204139f30f8e71feffff4439df0f8d68feffff83fe5a0f8f5ffeffff"
        . "83ff5a0f8f56feffff4585d278424189db4129c3443b9c24c00000007e424189c38b4c24304529d34183c3014139cb7c1f8b4c240c44015c24088944241085c9790e448954240c660f1f84000000000089d84189dae905feffff660f1f44000089d8e9f8"
        . "fdffff660f1f840000000000448954240c41baffffffffe9dffdffffc7442410ffffffffc744240cffffffffc744240800000000e932feffff31ede978feffff66662e0f1f8400000000009041574189d3415641554154555789d756410faff8534883ec"
        . "18448bbc24800000008b9c248800000085ff0f8e680400004c63d74889c84a8d149141f6c2017410488d41048121ffffff004839d07417908120ffffff00816004ffffff004883c0084839d075ea4d85c90f84850300004585db0f8e3c04000089fd899c"
        . "24880000004d63e34531d24429dd4863c5488d348131c00f1f4400008b148189d3c1eb1875404189d5440fb6f20fb6de41c1ed10456bf61d456bed4d4501f54469f3960000004501f54181fdff630000761481ca000000ff8914814963d24183c2014189"
        . "04918b148689d3c1eb1875454189d5440fb6f20fb6de41c1ed10456bf61d456bed4d4501f54469f3960000004501f54181fdff630000761981ca000000ff448d6c05008914864963d24183c20145892c914883c0014939c40f855affffff8b9c24880000"
        . "004585c00f8ecd000000897c240c41be010000004889c831f648894c24604e8d2ca500000000418d6bff4529de0f1f80000000008b1089d7c1ef18753a89d10fb6fac1e9106bff1d6bc94d01f90fb6fe69ff9600000001f981f9ff630000761781ca0000"
        . "00ff418d0c2e89104963d24183c20141890c91428b54a0fc89d7c1ef18753989d10fb6fac1e9106bff1d6bc94d01f90fb6fe69ff9600000001f981f9ff630000761681ca000000ff428954a0fc4963d24183c20141892c9183c6014c01e84401dd4139f0"
        . "0f8f66ffffff8b7c240c488b4c24604585d20f84c5010000897c240c4183e801458d6bff48894c24604489bc2480000000899c24880000000f1f4000418d72ff4863c6498d3c818b1f89d89941f7fb85d274594c8b7c24604863cb4d8d748ffc418b0e41"
        . "89cf41c1ef1875404189cc440fb6f90fb6ed41c1ec10456bff1d456be44d4501fc4469fd960000004501fc4181fcff630000761481c9000000ff4489d641890e8d4bff890f0f1f004439ea7d53488b7c24604863d34c8d549704418b1289d7c1ef18753c"
        . "89d10fb6fac1e9106bff1d6bc94d01f90fb6fe69ff9600000001f981f9ff630000761981ca000000ff8d4b014189124863d683c60141890c910f1f004189f285c0745989df488b4c24604429df4863d74c8d2491418b142489d1c1e918753d89d1440fb6"
        . "f20fb6eec1e910456bf61d6bc94d4401f14469f5960000004401f181f9ff630000761581ca000000ff4863f64183c2014189142441893cb14439c07d53488b7424604401db4863c3488d0c868b0189c6c1ee18753b89c20fb6f0c1ea106bf61d6bd24d01"
        . "f20fb6f469f69600000001f281faff63000076180d000000ff89014963c24183c20141891c81660f1f4400004585d20f8577feffff8b7c240c488b4c2460448bbc24800000008b9c24880000004c63d785ff0f8ebc0000004983f901bfff0000004519e4"
        . "4531c031ed4183e4584181c48c000000eb13660f1f44000046890c814983c0014d39c2745a428b048141b9ffffff0089c6c1ee1875e289c20fb6f00fb6c4c1ea1039f20f4fd639c20f4ec289c64139c47fc64489c09941f7fb4439f87c0439d87eb64189"
        . "f983c5014129f14569c90101010046890c814983c0014d39c275a64883c41889e85b5e5f5d415c415d415e415fc3660f1f4400004d85c9741385d20f8fd3fbffff4585c07f13660f1f44000031edebcb4585c00f8e37ffffff4531d24d63e3e986fcffff"
        . "0f1f84000000000041574989cf31c0415641554154555756534881ecd80600004585c98b8c2440070000410f49c1488b9c24600700004439c1410f4fc885d20f8ebe07000089c648638424480700004189d54531f64c89bc24200700004d63dd480fafc0"
        . "49c1e302488d14c5000000004829c289f0410fafc54c8d241231d24898488944241039ce0f8d82060000488b5c24104863c24189f04531d24801d8488b9c2420070000488d2c834989e9418b014183c0014d01d9c1e80783f00183e0014101c24439c175"
        . "e54585d20f843e0600004139d50f8e340700004189f14189ca89d74531ff4989e889f031db41f60080751183c3014139c2440f4fd04139c1440f4cc883c0014d01d839c175df85db0f840206000083c7014101df4883c5044139fd75c14963c74869c040"
        . "420f004939c47f3e4183fe400f84550600004963c64183c6014183c10189bc84a001000044899484a002000044898c84a0030000899484a000000089fa4439ea0f8c14ffffff488b9c2460070000418d4eff4c8bbc242007000048c7030000000083f902"
        . "0f8eb0050000488d8424a00200008bac24480700004863c94c8db424a00300004889442440488d8424a00000004889442438eb0d4883e90183f9020f8e75050000488b742440418b048e2b048e69c0e803000099f7fd83e81783f80577d6488b7424384c"
        . "8da424a0010000418b048c2b048e69c0e803000099f7fd83f80c7fb489cf448d41fe4c8d49f6488b742440438b448604422b44860469c0e803000099f7fd83e81783f8057721488b742438438b448404422b44860469c0e803000099f7fd83f80c0f8e06"
        . "0500004489c64183f8ff0f845cffffff4983e8014d39c175a94189ca894c24344129f2418d42fd83f8050f873cffffff448d5e014d63cb428b848ca0030000422b848ca002000069c0e803000099f7fd83e80b83f8070f8710ffffff468b848ca0000000"
        . "428b848ca00100004429c069c0e803000099f7fd83e80b83f8070f87e8feffff8b4424344139c30f8f44050000488b44243849c1e1024429df31c94f8d1c0c48c1e702bd010000004c01c84531c94889442408eb0e488b442408468b4408044983c10444"
        . "89c0432b440bfc69c0e803000099f7bc244807000083f8050f4dcd4c39cf75d18b44243483c60239c60f8dcf040000f6c1010f85c6040000486384245807000044895424484863f631edc7442430000000004c8d9c24a00400004869c08e000000480384"
        . "245007000048899c24600700004889442450488d8424d00600004889442458894c24644889f1488b442440488b5c2438418b3c8c8b3488418b048e8b1c8b29f08944244c69c0e803000029df897c242899f7bc244807000083e81283f8050f874a030000"
        . "69c7e803000099f7bc24480700008944246083e80783f80c0f872c030000896c24784d89d84531c94531d24c895c247048894c246889d989f34969d2932449924489c8895c247cc1f81f898c248000000048c74424100000000048c1ea204c89b4248800"
        . "00004401ca4c89a42490000000c1fa034c8944240889d629c68b44244c8d6e01897424184101c14d63d14489ca44898c24840000004969c293244992c1fa1f4c8994249800000048c1e8204401c8c1f80329d039c60f4ce88d0433410fafc501c8894424"
        . "2c4c89c04531c04883c02848894424200f1f8400000000004869742410676666664489c0c1f81f48c1fe2229c68b4424284101c04963c04869d86766666648894424104489c0c1f81f48c1fb2229c38d460139de0f4dd88b44241839c50f8e5d02000041"
        . "89de448944241c4c63e6448b54242c4129f6448b4c241831c94531db4489f74c01e7669039f37e354963c2498d14044801f8498d14974d8d0487662e0f1f8400000000008b024883c204c1e80783f00183e00101c14939d075ea4501f34183c1014501ea"
        . "4439cd75bb89c8448b44241cc1e00829c899488b7c240841f7fb4883c7048947fc48897c240848397c24200f851fffffff4c8b442420488b4424588b5c247c8b8c2480000000448b8c24840000004c8bb424880000004c8ba424900000004c8b94249800"
        . "00004939c00f853afeffff8b942458070000488b4c24688b6c24784c8b5c247085d20f8e2e010000beffffffffb800000040bb000000404c8b9424500700004531c031ff0f1f840000000000470fb64c0202438b14834429ca4189d141f7d9440f48ca49"
        . "83c0014401cf4981f88c00000075d9450fb64a01448b4424604529c84589c141f7d9450f48c84569c92c0100004101f94d63c14d69c0eba00eea49c1e8204501c841c1f91f41c1f8074529c84139d80f8de5000000450fb60a4139f14489ce0f45c34489"
        . "c34981c28e0000004c395424500f8564ffffff83fb307f7629d883f80b7e6f8b44243039d80f4dd88d44ad004883c1018d2c46895c2430394c24340f8fc5fcffff448b5424488b4c2464488b9c2460070000418d42fe89430485c975458b4424308903eb"
        . "420f1f800000000083c201e951faffff4963c74869c040420f004c39e00f8d09faffff89fae937faffff448b542448488b9c2460070000418d42fe894304bdffffffff4881c4d806000089e85b5e5f5d415c415d415e415fc3418d7001e907fbffff660f"
        . "1f44000031c04531dbe90ffeffff4139c00f8d22ffffff450fb60a4139f1410f45c0e912ffffff4c8dbc24a0010000488d8424a40000004c897c2408488dac24a4010000488d9c24a40200004c8d8424a4030000448b384883c0044883c5044883c30449"
        . "83c004448978f8448b7dfc44897df8448b7bfc44897bf8458b78fc458978f84c8b7c24084c39f875c7b83f000000e942f9ffff48c70300000000e937ffffff89d74189f14189ca31c0e911f9ffffc74424300000000031ede9c9feffff8b44243483c602"
        . "39c67d0731c9e919fbffff418d42fe31ed89430431c089442430e9aefeffff"
    p := DllCall("VirtualAlloc", "Ptr", 0, "UPtr", 8192, "UInt", 0x3000, "UInt", 4, "Ptr")
    if !p
        return 0
    loop StrLen(hex) // 2
        NumPut("UChar", Integer("0x" SubStr(hex, A_Index * 2 - 1, 2)), p, A_Index - 1)
    if DllCall("VirtualProtect", "Ptr", p, "UPtr", 8192, "UInt", 0x20, "UInt*", 0)
        mem := p
    return mem
}

ChestView() {
    ChestArea(&x, &y, &w, &h)
    WinGetClientPos , , &cw, &ch, RBX
    return {px: ChestGrab(x, y, w, h), w: w, h: h, s: ChestScale(cw, ch)}
}

ChestLine(v) {
    out := Buffer(12, 0)
    DllCall(ChestCode(), "Ptr", v.px, "Int", v.w, "Int", v.h, "Int", Max(1, Round(v.s * 1.2)), "Int", Max(2, Round(v.s * 3)), "Ptr", out)
    n := NumGet(out, 0, "Int") / v.s, len := NumGet(out, 4, "Int") / v.s, y := NumGet(out, 8, "Int") / v.s
    return {up: v.s >= 1.5 && n >= 200 && len >= 250 && y >= 85 && y <= 125, len: len, y: y}
}

ChestLetters(v, flood) {
    px := Buffer(v.px.Size), st := Buffer(flood ? v.w * v.h * 4 + 32 : 4, 0)
    DllCall("RtlMoveMemory", "Ptr", px, "Ptr", v.px, "UPtr", px.Size)
    DllCall(ChestCode() + 0x3D0, "Ptr", px, "Int", v.w, "Int", v.h, "Ptr", flood ? st.Ptr : 0, "Int", -1, "Int", -2)
    return px
}

ChestText(v, l, px) {
    h := Round(((l.up ? l.y : 102) - 7) * v.s), bi := Buffer(40, 0), txt := ""
    NumPut("UInt", 40, "Int", v.w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    hbm := DllCall("CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    if !hbm
        return ""
    DllCall("RtlMoveMemory", "Ptr", bits, "Ptr", px, "UPtr", v.w * h * 4)
    try txt := OCR.FromBitmap(hbm, OcrLang(), v.s < 1.5 ? 2 : 1).Text
    DllCall("DeleteObject", "Ptr", hbm)
    return txt
}

ChestDigits() {
    static b := 0
    if b
        return b
    hex := "001000001ea8ffffdc6800000031f2ffffffffff9d0000d1ffffffffffffff343fffffffab89ebffff8d97ffffdd01006cffffc5b6ffff92146c2ffffff3f4ffff7f31970fffffffefffff7d3b9b0bffffffaaffff90167a22fffff9a8ffffc700055fff"
        . "ffd653ffffff8759e5ffffa502e5ffffffffffffff550053faffffffffffc10300003eb3d3eace7b0c00010a000000000079d5ffff7f00000027cefffffffffc00157dfcfffffffffffd51fafffffffffffffffdfefffffffffffffffffd59ffffffd8ff"
        . "fffffffd0023562f01fffffffffd0000000000fffffffffd0000000001fffffffffd0000000000fffffffffe0000000000fffffffffe0000000000fffffffffd0000000000fffffffffd0000000000a3ffffff80020f000029adffffac1300000035e8ff"
        . "ffffffe82b001ce6ffffffffffffe5088ffffffdb3b8fdffff5bc7ffffa80000abffff8cf8ffff57000091ffff946ae5cf1f001df4ffff7b000000003de3fffffe2e0200017dfaffffff93000021dafffffffd6d03001de8fffffff08255542ba9ffffff"
        . "ffffffffffede0fffffffffffffffffd56fefffffffffffffec6030f000059cdffffd97f09000497ffffffffffffcf0a42ffffffffffffffff7b6cffffed7055c3ffffbb0067b8513646acffffb800000026edffffffff745dcd1544ffffffffdd0f040e"
        . "002afbffffffff83387f5504091298ffffe6ecffff4f00002cffffffd4ffffd93e389affffed97ffffffffffffffff9f0ec1ffffffffffffec26000f71cbddd8d0832500040f0025e7f577000ee2ffb10071fffff4002fffffe900aaffffcf0038ffffe9"
        . "00f5ffff9a0038fffff031ffffff5c0038fffff063ffffff240038fffff4aafffff0252a5effffecf0ffffffffffffffffdfffffffffffffffffffe2ceffffffffffffffffed091c1c1c1c1c4bffffdf0000000000002affffe60000000000002affffdf"
        . "00000000000016ddffb9050d0034efffffffffffff6600a7ffffffffffffffad00e6ffffffffffffffa504ffffffc8797372721b1effffff992d170000007effffffffffefa3130082ffffffffffffffd9138cffffffffffffffff940d79d4ae3f46dfff"
        . "ffe800182000000085fffffb48f0f89a4a5fe5ffffdbfaffffffffffffffff816af7ffffffffffffc20c0028a0d9e2e4d7890d00"
    b := Buffer(StrLen(hex) // 2)
    loop b.Size
        NumPut("UChar", Integer("0x" SubStr(hex, A_Index * 2 - 1, 2)), b, A_Index - 1)
    return b
}

ChestAmount(v, l, px) {
    y := l.up ? l.y : 102, d := ChestDigits(), out := Buffer(8, 0)
    n := DllCall(ChestCode() + 0x8A0, "Ptr", px, "Int", v.w, "Int", v.h, "Int", Round((y - 46) * v.s), "Int", Round((y - 13) * v.s)
        , "Int", Round(v.s * 1000), "Ptr", d, "Int", d.Size // 142, "Ptr", out, "Int")
    return {n: n, seen: NumGet(out, 4, "Int") > 0}
}

ChestReadOnce(v, l) {
    txt := "", item := false
    for flood in [true, false] {
        px := ChestLetters(v, flood), a := ChestAmount(v, l, px), txt := ChestText(v, l, px)
        if a.n > 0 && (name := ChestName(txt)) != ""
            return {name: name, n: a.n, rarity: "", unit: false}
        item := item || a.seen
        r := ParseReward(ChestFixText(txt))
        if a.n <= 0 && IsObject(r)
            return {name: r.name, n: r.n, rarity: r.rarity, unit: false}
    }
    return item ? "" : ChestUnit(txt)
}

ChestFixText(txt) {
    txt := RegExReplace(txt, "i)\(\s*([x×])\s*[lI|!\]]\s*\)", "($11)")
    return RegExReplace(txt, "\(\s*[^\w\s(]\s*(\d[\d,.]*)\s*\)", "(x$1)")
}

ChestName(txt) {
    best := ""
    for ln in StrSplit(txt, "`n", "`r") {
        flat := NormName(ln)
        for k in ChestItems()
            if InStr(flat, NormName(k)) && StrLen(k) > StrLen(best)
                best := k
    }
    if best != ""
        return best
    for ln in StrSplit(txt, "`n", "`r") {
        if !RegExMatch(ln, "^(.*[A-Za-z)]{2,}.*?)\s*[({\[]\s*[^()\[\]{}]{1,6}[)}\]]?\W*$", &m) && !RegExMatch(ln, "i)^(.*[A-Za-z)]{3,})\s+x\s*\S{1,4}\W*$", &m)
            continue
        if (n := RewardName(m[1])) != ""
            best := n
    }
    return best
}

ChestUnit(txt) {
    if !RegExMatch(txt, "i)([A-Z][A-Za-z'.]{2,}(?: [A-Z][A-Za-z'.]+)*)[^A-Za-z0-9(]*$", &m) || StrLen(NormName(m[1])) < 5
        return ""
    if RewardName(m[1]) != "" && IndexOf(ChestItems(), RewardName(m[1]))
        return ""
    tag := RegExMatch(txt, "\[\s*([A-Za-z]{3,14})\s*\]", &t) ? " (" StrTitle(t[1]) ")" : ""
    return {name: m[1], n: 1, rarity: "Secret", unit: true, tag: tag}
}

ChestVote(votes, r) {
    for v in votes
        if v.unit = r.unit && v.n = r.n && (v.name = r.name || r.unit && Levenshtein(NormName(v.name), NormName(r.name)) <= 2) {
            v.count++
            v.names[r.name] := v.names.Get(r.name, 0) + 1
            if r.unit && r.tag != ""
                v.tag := r.tag
            return v
        }
    v := {name: r.name, n: r.n, rarity: r.rarity, unit: r.unit, tag: r.unit ? r.tag : "", count: 1, names: Map(r.name, 1)}
    votes.Push(v)
    return v
}

ChestVoted(v) {
    name := v.name, top := 0
    for k, c in v.names
        if c > top
            name := k, top := c
    if v.unit
        for k in ["Snow Reaper (War)", "Vengeful Swordsman"]
            if Levenshtein(NormName(RegExReplace(k, "\s*\(.*")), NormName(name)) <= 2
                return {name: k, n: 1, rarity: "Secret"}
    return {name: name v.tag, n: v.n, rarity: v.rarity}
}

ChestReadNext(ms) {
    global chestSeen
    chestSeen := false, votes := [], t0 := A_TickCount, won := 0
    loop {
        v := ChestView(), l := ChestLine(v)
        if l.up
            chestSeen := true
        else if e := ChestEnd()
            return e
        if IsObject(r := ChestReadOnce(v, l)) {
            c := ChestVote(votes, r)
            if c.count >= (c.unit ? 4 : 2) {
                won := c
                break
            }
        } else if !chestSeen && A_TickCount - t0 > 1500 && IsObject(r := ReadRewardText()) && r.rarity != "Secret" {
            won := ChestVote(votes, {name: r.name, n: r.n, rarity: r.rarity, unit: false})
            break
        } else if !chestSeen && !votes.Length && A_TickCount - t0 > 1500 && ChestFull()
            return "full"
        if A_TickCount - t0 > ms
            break
        Wait(40)
    }
    if !IsObject(won)
        for c in votes
            if (!c.unit || c.count >= 2) && (!IsObject(won) || c.count > won.count)
                won := c
    t0 := A_TickCount
    while IsObject(won) && !chestSeen && A_TickCount - t0 < 500 {
        chestSeen := ChestLine(ChestView()).up
        Wait(30)
    }
    return IsObject(won) ? ChestVoted(won) : ""
}

ChestFull() {
    for inv in [false, true] {
        try {
            ChestArea(&x, &y, &w, &h)
            if ChestFullText(OCR.FromRect(x, y, w, h, OcrLang(), {scale: 2, grayscale: true, invertcolors: inv}).Text)
                return true
        }
    }
    return false
}

ChestFullText(txt) => RegExMatch(txt, "i)\bis\s*fu[l1i|]{2}") > 0

ChestEnd() {
    if ChestBack()
        return "back"
    return !ndOpening && Det("EndScreen") ? "end" : ""
}

ChestTurn(last) {
    t0 := A_TickCount, took := false, away := 0, misses := 0
    loop {
        v := ChestView(), l := ChestLine(v)
        if chestSeen {
            if l.up {
                if took && away && A_TickCount - away >= 100 && l.len < 355
                    return "next"
                took := took || l.len >= 355, away := 0, misses := 0
            } else {
                away := away || A_TickCount
                took := took || (++misses >= 4 && A_TickCount - away >= 150)
            }
        } else if A_TickCount - t0 > 250 {
            r := ChestReadOnce(v, l)
            if !IsObject(r)
                away := away || A_TickCount
            else if !IsObject(last) || !r.unit && (r.name != last.name || r.n != last.n) || away && A_TickCount - away >= 600
                return "next"
            else
                away := 0
        }
        if !l.up && Mod(A_Index, 3) = 0 && e := ChestEnd()
            return e
        if took && A_TickCount - t0 > 2000
            return "next"
        if A_TickCount - t0 > 3000
            return "same"
        Wait(15)
    }
}

ChestCollect() {
    loop 10 {
        r := ChestReadNext(4000)
        if r = "back"
            return true
        if r = "end"
            return ClaimReward()
        if r = "full" {
            AddLog("Chest: the game showed no reward (that item is full). Opening the chest screen again")
            return ClaimReward()
        }
        if IsObject(r)
            AddLoot(r)
        else {
            AddLog("Chest: one reward couldn't be read, so it isn't counted. Going on with the next one")
            SaveDebugShot("chest_unread")
        }
        loop 3 {
            ClickAway()
            t := ChestTurn(r)
            if t != "same"
                break
        }
        if t = "back"
            return true
        if t != "next"
            return ClaimReward()
    }
    return ClaimReward()
}

ChestBack() => ndOpening ? (Stale(), NdLastUp() || NdEndUp()) : Det("Chest")

ChestReopen() {
    if !FindOpenDungeon(&x, &y)
        return false
    Clk(x, y)
    return WaitFor(ChestBack, 3000, 100)
}

ChestScale(w, h) => Sqrt(w * h / 479200)

ChestArea(&x, &y, &w, &h) {
    WinGetClientPos &ox, &oy, &cw, &ch, RBX
    s := ChestScale(cw, ch)
    x := Round(ox + cw / 2 - 220 * s), y := Round(oy + ch / 2 + 30 * s), w := Round(440 * s), h := Round(195 * s)
}

ChestGrab(x, y, w, h) {
    bi := Buffer(40, 0), px := Buffer(w * h * 4, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr"), mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
    old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0x00CC0020)
    DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
    DllCall("GetDIBits", "Ptr", mdc, "Ptr", hbm, "UInt", 0, "UInt", h, "Ptr", px, "Ptr", bi, "UInt", 0)
    DllCall("DeleteObject", "Ptr", hbm), DllCall("DeleteDC", "Ptr", mdc), DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    return px
}
