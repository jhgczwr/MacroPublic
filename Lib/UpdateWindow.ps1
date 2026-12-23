param($ui)
$ErrorActionPreference = 'Stop'
try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $W = 640; $H = 400
    $img = Join-Path $ui.dir 'UI\img'

    $looks = @{ Paper = 'FFFFFF'; Cream = 'F8EFDA'; Newsprint = 'DFDBD0'; Fog = 'D6DBE2'; Sakura = 'FCDFE8'; Mint = 'D8EDDF'
        Lavender = 'E4DEF6'; Night = '1B1C22'; Ink = '000000'; Midnight = '131B36'; Plum = '29172E' }
    $theme = 'Paper'
    try {
        $ini = [IO.File]::ReadAllText((Join-Path $ui.dir 'Settings\config.ini'))
        if ($ini -match '(?m)^lookTheme=(\w+)') { $theme = $Matches[1] }
        if ($theme -eq 'Custom') {
            $theme = 'Paper'
            if ($ini -match '(?m)^lookPaper=#([0-9a-fA-F]{6})') {
                $c = [Drawing.ColorTranslator]::FromHtml('#' + $Matches[1])
                $light = 0.2126 * [Math]::Pow($c.R / 255, 2.2) + 0.7152 * [Math]::Pow($c.G / 255, 2.2) + 0.0722 * [Math]::Pow($c.B / 255, 2.2)
                if ($light -lt 0.17) { $theme = 'Night' }
            }
        }
    } catch { }
    if (-not $looks.ContainsKey($theme)) { $theme = 'Paper' }
    $strip = Join-Path $img $(if ($theme -eq 'Paper') { 'splash_hop.png' } else { "splash_hop_$theme.png" })
    if (-not (Test-Path -LiteralPath $strip)) { $theme = 'Paper'; $strip = Join-Path $img 'splash_hop.png' }
    $paper = [Drawing.ColorTranslator]::FromHtml('#' + $looks[$theme])
    $dark = @('Night', 'Ink', 'Midnight', 'Plum') -contains $theme
    $ink = [Drawing.ColorTranslator]::FromHtml($(if ($dark) { '#F5F2EC' } else { '#0C0C0F' }))
    $pink = [Drawing.ColorTranslator]::FromHtml('#FF5D8F')
    $bPaper = New-Object Drawing.SolidBrush $paper
    $bInk = New-Object Drawing.SolidBrush $ink
    $bPink = New-Object Drawing.SolidBrush $pink
    $bNight = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml('#0C0C0F'))
    $pen3 = New-Object Drawing.Pen $ink, 3
    $pen2 = New-Object Drawing.Pen $ink, 2

    $fontDir = Join-Path $env:TEMP 'fatcobo-look'
    $fonts = New-Object Drawing.Text.PrivateFontCollection
    try {
        New-Item -ItemType Directory -Path $fontDir -Force | Out-Null
        foreach ($n in 'DelaGothicOne.ttf', 'ZenKakuGothicNew-Bold.ttf') {
            $to = Join-Path $fontDir $n
            if (-not (Test-Path -LiteralPath $to)) { [IO.File]::Copy((Join-Path $ui.dir "UI\fonts\$n"), $to) }
            $fonts.AddFontFile($to)
        }
    } catch { }
    function Pick($like, $size) {
        foreach ($f in $fonts.Families) {
            if ($f.Name -like $like) {
                $st = if ($f.IsStyleAvailable('Regular')) { 'Regular' } else { 'Bold' }
                return New-Object Drawing.Font $f, $size, ([Drawing.FontStyle]$st), ([Drawing.GraphicsUnit]::Pixel)
            }
        }
        return New-Object Drawing.Font 'Segoe UI', $size, ([Drawing.FontStyle]::Bold), ([Drawing.GraphicsUnit]::Pixel)
    }
    $fHead = Pick 'Dela*' 34
    $fVer = Pick 'Dela*' 17
    $fText = Pick 'Zen*' 15
    $fSmall = Pick 'Zen*' 13

    $ms = New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($strip))
    $sheet = [Drawing.Image]::FromStream($ms)
    $fw = $sheet.Width; $n = 33; $fh = [int][Math]::Floor($sheet.Height / $n)
    $bw = 118; $bh = [int]($fh * $bw / $fw)
    $birds = for ($i = 0; $i -lt $n; $i++) {
        $b = New-Object Drawing.Bitmap $bw, $bh
        $g = [Drawing.Graphics]::FromImage($b)
        $g.InterpolationMode = 'HighQualityBicubic'
        $g.PixelOffsetMode = 'HighQuality'
        $g.Clear($paper)
        $g.DrawImage($sheet, (New-Object Drawing.Rectangle 0, 0, $bw, $bh), (New-Object Drawing.Rectangle 0, ($i * $fh), $fw, $fh), [Drawing.GraphicsUnit]::Pixel)
        $g.Dispose()
        $b
    }

    $back = New-Object Drawing.Bitmap $W, $H
    $g = [Drawing.Graphics]::FromImage($back)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear($paper)
    $rnd = New-Object Random 11
    $cx = $W / 2; $cy = $H / 2
    for ($a = 0.0; $a -lt 360; $a += 2.2 + 2.6 * $rnd.NextDouble()) {
        $r = $a * [Math]::PI / 180
        $dx = [Math]::Cos($r); $dy = [Math]::Sin($r)
        $k = 0.86 + 0.16 * $rnd.NextDouble()
        $ix = $cx + $dx * 318 * $k; $iy = $cy + $dy * 212 * $k
        $ox = $cx + $dx * 520; $oy = $cy + $dy * 520
        $t = 5 + 11 * $rnd.NextDouble()
        $pts = [Drawing.PointF[]]@(
            (New-Object Drawing.PointF $ix, $iy),
            (New-Object Drawing.PointF ($ox - $dy * $t), ($oy + $dx * $t)),
            (New-Object Drawing.PointF ($ox + $dy * $t), ($oy - $dx * $t)))
        $g.FillPolygon($bInk, $pts)
    }
    $pad = New-Object Drawing.Pen $paper, 20
    $g.DrawRectangle($pad, 0, 0, $W, $H)
    $g.SmoothingMode = 'None'
    $g.DrawRectangle($pen3, 11, 11, $W - 23, $H - 23)
    $g.DrawRectangle($pen2, 1, 1, $W - 2, $H - 2)
    $g.Dispose()

    $mid = New-Object Drawing.StringFormat
    $mid.Alignment = 'Center'; $mid.LineAlignment = 'Center'
    $left = New-Object Drawing.StringFormat
    $left.LineAlignment = 'Center'
    $right = New-Object Drawing.StringFormat
    $right.Alignment = 'Far'; $right.LineAlignment = 'Center'

    $barX = 100; $barW = 440; $barY = 236; $barH = 20
    $okBtn = New-Object Drawing.Rectangle 210, 324, 104, 36
    $noBtn = New-Object Drawing.Rectangle 326, 324, 104, 36
    $oneBtn = New-Object Drawing.Rectangle 236, 322, 168, 36
    $v = @{ pos = 0.0; drag = $null; over = ''; phase = ''; clock = [Diagnostics.Stopwatch]::StartNew(); last = 0.0 }

    $f = New-Object Windows.Forms.Form
    $f.Text = 'Fatcobo - Update'
    $f.FormBorderStyle = 'None'
    $f.AutoScaleMode = 'None'
    $f.StartPosition = 'CenterScreen'
    $f.ClientSize = New-Object Drawing.Size $W, $H
    $f.BackColor = $paper
    $f.TopMost = $true
    $f.Opacity = 0
    [Windows.Forms.Control].GetProperty('DoubleBuffered', [Reflection.BindingFlags]'NonPublic, Instance').SetValue($f, $true, $null)
    try {
        $ico = New-Object Drawing.Bitmap $birds[0], 32, 32
        $f.Icon = [Drawing.Icon]::FromHandle($ico.GetHicon())
    } catch { }

    function Buttons {
        if ($ui.phase -eq 'ask') { return @(@{ id = 'go'; text = 'Update'; box = $okBtn; main = $true }, @{ id = 'close'; text = 'Close'; box = $noBtn }) }
        if ($ui.phase -eq 'fail') { return @(@{ id = 'close'; text = $(if ($ui.auto) { 'Open Fatcobo' } else { 'Close' }); box = $oneBtn; main = $true }) }
        if (-not $ui.auto -and ($ui.phase -eq 'done' -or $ui.phase -eq 'same')) { return @(@{ id = 'close'; text = 'Close'; box = $oneBtn; main = $true }) }
        return @()
    }
    function HitButton($p) {
        foreach ($b in @(Buttons)) { if ($b.box.Contains($p)) { return $b.id } }
        return ''
    }

    $f.Add_Paint({
        param($s, $e)
        try {
            $g = $e.Graphics
            $g.DrawImageUnscaled($back, 0, 0)
            $g.TextRenderingHint = 'AntiAlias'
            $phase = $ui.phase
            $head = switch ($phase) {
                'ask' { 'Update Fatcobo' }
                'done' { 'Updated!' }
                'same' { 'Up to date!' }
                'fail' { 'Update failed' }
                default { 'Updating' + ('.' * (1 + [int][Math]::Floor($v.clock.Elapsed.TotalSeconds * 2.2) % 3)) }
            }
            $g.DrawString($head, $fHead, $bInk, (New-Object Drawing.RectangleF 40, 34, 560, 48), $mid)

            if ($phase -eq 'fail') {
                $g.FillRectangle($bPaper, 70, 92, 500, 214)
                $g.DrawRectangle($pen2, 70, 92, 500, 214)
                $g.DrawString([string]$ui.text, $fText, $bInk, (New-Object Drawing.RectangleF 86, 100, 468, 198), $mid)
            } else {
                $ph = ($v.clock.Elapsed.TotalSeconds / 1.1) % 1
                $bird = $birds[[Math]::Min($n - 1, [int][Math]::Floor($ph * $n))]
                $x = $barX + $barW * $v.pos
                $g.DrawImageUnscaled($bird, [int]($x - $bw / 2), $barY - $bh + 2)
                $g.FillRectangle($bPaper, $barX, $barY, $barW, $barH)
                $fill = [int](($barW - 3) * $v.pos)
                if ($fill -gt 0) { $g.FillRectangle($bPink, $barX + 1, $barY + 1, $fill, $barH - 2) }
                $g.DrawRectangle($pen3, $barX, $barY, $barW, $barH)
                $g.DrawString([string]$ui.from, $fVer, $bInk, (New-Object Drawing.RectangleF ($barX - 5), 260, 200, 28), $left)
                $g.DrawString([string]$ui.to, $fVer, $bInk, (New-Object Drawing.RectangleF ($barX + $barW - 195), 260, 200, 28), $right)
                $g.DrawString([string]$ui.text, $fText, $bInk, (New-Object Drawing.RectangleF 60, 288, 520, 26), $mid)
                if (@(Buttons).Count -eq 0) {
                    $g.FillRectangle($bPaper, 176, 334, 288, 28)
                    $g.DrawRectangle($pen2, 176, 334, 288, 28)
                    $g.DrawString('Your Settings and Logs are kept', $fSmall, $bInk, (New-Object Drawing.RectangleF 176, 334, 288, 28), $mid)
                }
            }
            foreach ($b in @(Buttons)) {
                $box = $b.box
                $down = if ($v.over -eq $b.id) { 0 } else { 3 }
                $g.FillRectangle($bInk, $box.X + 3, $box.Y + 3, $box.Width + 1, $box.Height + 1)
                $o = 3 - $down
                $face = New-Object Drawing.Rectangle ($box.X + $o), ($box.Y + $o), $box.Width, $box.Height
                $g.FillRectangle($(if ($b.main) { $bPink } else { $bPaper }), $face)
                $g.DrawRectangle($pen2, $face)
                $g.DrawString($b.text, $fText, $(if ($b.main) { $bNight } else { $bInk }), (New-Object Drawing.RectangleF $face.X, $face.Y, $face.Width, $face.Height), $mid)
            }
        } catch { $ui.paintError = "$_" }
    })
    $f.Add_MouseDown({
        param($s, $e)
        $id = HitButton $e.Location
        if ($id) { $ui.answer = $id } else { $v.drag = $e.Location }
    })
    $f.Add_MouseMove({
        param($s, $e)
        if ($v.drag) { $f.Location = New-Object Drawing.Point ($f.Left + $e.X - $v.drag.X), ($f.Top + $e.Y - $v.drag.Y); return }
        $v.over = HitButton $e.Location
        $f.Cursor = if ($v.over) { [Windows.Forms.Cursors]::Hand } else { [Windows.Forms.Cursors]::Default }
    })
    $f.Add_MouseUp({ $v.drag = $null })
    $f.Add_KeyDown({
        param($s, $e)
        $b = @(Buttons)
        if ($b.Count -and $e.KeyCode -eq 'Return') { $ui.answer = $b[0].id }
        elseif ($b.Count -and $e.KeyCode -eq 'Escape') { $ui.answer = 'close' }
    })
    $f.Add_FormClosing({
        param($s, $e)
        if (-not $ui.close -and $e.CloseReason -eq 'UserClosing') {
            $e.Cancel = $true
            if (@(Buttons).Count) { $ui.answer = 'close' }
        }
    })

    $timer = New-Object Windows.Forms.Timer
    $timer.Interval = 30
    $timer.Add_Tick({
        $now = $v.clock.Elapsed.TotalSeconds
        $dt = [Math]::Min(0.1, $now - $v.last)
        $v.last = $now
        if ($ui.close) { $timer.Stop(); $f.Close(); return }
        if ($f.TopMost -and $now -gt 2.5) { $f.TopMost = $false }
        switch ($ui.phase) {
            'download' { $v.pos += (0.62 - $v.pos) * [Math]::Min(1.0, $dt * 0.45) }
            'install' { $v.pos += (0.9 - $v.pos) * [Math]::Min(1.0, $dt * 1.6) }
            { $_ -eq 'done' -or $_ -eq 'same' } {
                $v.pos = [Math]::Min(1.0, $v.pos + $dt * 0.7)
                if ($v.pos -ge 1) { $ui.arrived = $true }
            }
        }
        $f.Invalidate()
    })
    $f.Show()
    $f.Hide()
    $f.Show()
    $f.Opacity = 1
    $f.Activate()
    $timer.Start()
    $ui.ready = $true
    [Windows.Forms.Application]::Run($f)
} catch {
    $ui.error = "$_"
} finally {
    $ui.closed = $true
}
