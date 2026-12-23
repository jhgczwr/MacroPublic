param([switch]$Full, [switch]$Auto, [switch]$Now, [switch]$Win, [switch]$Plain, [string]$Ahk = '', [string]$Script = '')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$dir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$repo = 'jhgczwr/MacroPublic'
$sources = @(
    @{ name = 'GitHub'; url = "https://github.com/$repo/archive/refs/heads/main.zip" },
    @{ name = 'GitHub (zip server)'; url = "https://codeload.github.com/$repo/zip/refs/heads/main" }
)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ui = $null

function OpenWindow {
    $file = Join-Path $dir 'Lib\UpdateWindow.ps1'
    if ($Plain -or -not (Test-Path -LiteralPath $file)) { return $false }
    try {
        $script:ui = [hashtable]::Synchronized(@{ dir = $dir; auto = [bool]$Auto; phase = 'start'; text = ''; from = ''; to = ''; answer = ''
            ready = $false; arrived = $false; close = $false; closed = $false; error = ''; paintError = '' })
        $have = VersionOf (Join-Path $dir 'version.txt')
        if ($have) { $script:ui.from = "$have" }
        $script:ui.to = 'newest'
        $script:runspace = [runspacefactory]::CreateRunspace()
        $script:runspace.ApartmentState = 'STA'
        $script:runspace.ThreadOptions = 'ReuseThread'
        $script:runspace.Open()
        $script:shell = [powershell]::Create()
        $script:shell.Runspace = $script:runspace
        [void]$script:shell.AddScript([IO.File]::ReadAllText($file)).AddArgument($script:ui)
        $run = $script:shell.BeginInvoke()
        for ($i = 0; $i -lt 200 -and -not $script:ui.ready -and -not $script:ui.closed -and -not $run.IsCompleted; $i++) { Start-Sleep -Milliseconds 100 }
        if ($script:ui.ready) { return $true }
        $script:ui.close = $true
    } catch { }
    $script:ui = $null
    return $false
}

function Relaunch([string]$extra, [string]$style) {
    $a = '-NoProfile -ExecutionPolicy Bypass -File "' + $PSCommandPath + '" ' + $extra
    if ($Auto) { $a += ' -Auto' }
    if ($Now) { $a += ' -Now' }
    if ($Full) { $a += ' -Full' }
    if ($Ahk -ne '') { $a += ' -Ahk "' + $Ahk + '"' }
    if ($Script -ne '') { $a += ' -Script "' + $Script + '"' }
    try { Start-Process -FilePath 'powershell.exe' -ArgumentList $a -WindowStyle $style; return $true } catch { return $false }
}

function Look([string]$phase, [string]$text = '') {
    if ($ui) { $ui.answer = ''; $ui.text = $text; $ui.phase = $phase }
}

function WaitAnswer([int]$seconds = 0) {
    for ($i = 0; -not $ui.answer -and -not $ui.closed -and ($seconds -eq 0 -or $i -lt $seconds * 10); $i++) { Start-Sleep -Milliseconds 100 }
    return $ui.answer
}

function WaitArrived {
    for ($i = 0; -not $ui.arrived -and -not $ui.closed -and $i -lt 50; $i++) { Start-Sleep -Milliseconds 100 }
}

function CloseWindow {
    if (-not $ui) { return }
    $ui.close = $true
    for ($i = 0; -not $ui.closed -and $i -lt 20; $i++) { Start-Sleep -Milliseconds 100 }
}

function Say($text, $color = 'Gray') { Write-Host $text -ForegroundColor $color }
function Step($n, $text) { Write-Host ("  [$n/2] " + $text.PadRight(34)) -NoNewline -ForegroundColor White }
function Ok($text = 'ok') { Write-Host $text -ForegroundColor Green }

function Banner {
    Say ''
    Say '   +----------------------------------------------------+' Magenta
    Write-Host '   |' -NoNewline -ForegroundColor Magenta
    Write-Host "     Fatcobo  " -NoNewline -ForegroundColor White
    Write-Host '*' -NoNewline -ForegroundColor Yellow
    Write-Host '  Custom updater                     ' -NoNewline -ForegroundColor Cyan
    Say '|' Magenta
    Say '   +----------------------------------------------------+' Magenta
    Say ''
}

$catRun = @(
    @('          /\_/\  ', ' ~~.____/ o.o \  ', '    \_________/  ', '    /  \   /  \  '),
    @('          /\_/\  ', ' ~~.____/ o.o \  ', '    \_________/  ', '     ||    ||    ')
)
$catHappy = @('          /\_/\  ', ' ~~.____/ ^.^ \  ', '    \_________/  ', '     ||    ||    ')

function CatRun([string]$from, [string]$to) {
    $track = 44
    $lead = 4 + $from.Length
    $catW = $catRun[0][0].Length
    $last = $track - $catW + 4
    try {
        try { [Console]::CursorVisible = $false } catch { }
        for ($i = 0; $i -lt 6; $i++) { Write-Host '' }
        $top = [Console]::CursorTop - 6
        for ($x = 0; $x -le $last; $x++) {
            $done = $x -eq $last
            $frame = if ($done) { $catHappy } else { $catRun[$x % 2] }
            for ($r = 0; $r -lt 4; $r++) {
                [Console]::SetCursorPosition(0, $top + $r)
                $dust = ''
                if ($r -eq 3 -and $x -gt 2 -and -not $done) { $dust = ('.  ', ' . ', '  .')[$x % 3] }
                $line = if ($dust) { (' ' * [Math]::Max(0, $lead + $x - 3)) + $dust + $frame[$r] } else { (' ' * ($lead + $x)) + $frame[$r] }
                Write-Host $line.PadRight($lead + $track + 12) -NoNewline -ForegroundColor Yellow
            }
            if ($done) {
                [Console]::SetCursorPosition($lead + $x + $catW, $top + 1)
                Write-Host 'meow!' -NoNewline -ForegroundColor Magenta
            }
            [Console]::SetCursorPosition(0, $top + 4)
            $filled = [Math]::Min($track, [Math]::Round($track * $x / $last))
            Write-Host ('   ' + $from + ' ') -NoNewline -ForegroundColor DarkGray
            Write-Host ('=' * $filled) -NoNewline -ForegroundColor Green
            Write-Host ('-' * ($track - $filled)) -NoNewline -ForegroundColor DarkGray
            Write-Host (' ' + $to + '   ') -NoNewline -ForegroundColor $(if ($done) { 'Green' } else { 'Cyan' })
            Start-Sleep -Milliseconds 55
        }
        [Console]::SetCursorPosition(0, $top + 6)
        try { [Console]::CursorVisible = $true } catch { }
    } catch {
        Say ("   $from  ->  $to") Green
    }
}

function CatSit([string]$ver) {
    Say ''
    foreach ($row in $catHappy) { Say ('      ' + $row) Yellow }
    Say ("   You already have the newest version ($ver).") Green
}

function VersionOf($file) {
    if (-not (Test-Path -LiteralPath $file)) { return $null }
    $t = Get-Content -LiteralPath $file -Raw
    if ($t -match '(\d+\.\d+\.\d+)') { return [version]$Matches[1] }
    return $null
}

function Fetch($url, $out) {
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $out -TimeoutSec 90 -UserAgent 'Fatcobo-Updater'
        if ((Test-Path -LiteralPath $out) -and (Get-Item -LiteralPath $out).Length -gt 1000) { return $true }
    } catch { $script:lastError = $_.Exception.Message }
    $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
    if (Test-Path -LiteralPath $curl) {
        $ch = @('-H', 'User-Agent: Fatcobo-Updater')
        $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { & $curl -fsSL --retry 2 --connect-timeout 20 @ch -o $out $url 2>$null | Out-Null } catch { }
        finally { $ErrorActionPreference = $eap }
        if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out) -and (Get-Item -LiteralPath $out).Length -gt 1000) { return $true }
    }
    return $false
}

function RunUpdate {
    if (Test-Path -LiteralPath (Join-Path $dir '.dev')) { throw 'This is a test folder (it has a .dev file): not updated, so your test version stays.' }
    $tmp = Join-Path $env:TEMP 'fatcobo-public'
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $zip = Join-Path $tmp 'fatcobo.zip'

    Look 'download' 'Downloading the newest version'
    Step 1 'Downloading the newest version...'
    $got = $false
    $tried = @()
    foreach ($s in $sources) {
        if (Fetch $s.url $zip) { $got = $true; $from = $s.name; break }
        $tried += $s.name
    }
    if (-not $got) {
        Say 'failed' Red
        throw ("Couldn't download the update (" + $script:lastError + "). Something on this PC or network blocks GitHub: " +
            'a VPN, antivirus, a school/work network or your internet provider. Try another network (a phone hotspot works), ' +
            "or download the newest zip from github.com/$repo.")
    }
    Ok $(if ($tried.Count) { "ok (from $from, $($tried -join ' / ') didn't answer)" } else { 'ok' })

    Look 'install' 'Installing'
    Step 2 'Installing...'
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tmp 'x') -Force
    $src = Get-ChildItem -LiteralPath (Join-Path $tmp 'x') -Directory | Select-Object -First 1
    $mains = @("Fatcobo.ahk", "Fatcobo.exe")
    if (-not $src -or -not ($mains | Where-Object { Test-Path -LiteralPath (Join-Path $src.FullName $_) })) { Say 'failed' Red; throw 'The download looks broken. Try again later.' }
    $have = VersionOf (Join-Path $dir 'version.txt')
    $new = VersionOf (Join-Path $src.FullName 'version.txt')
    if ($ui -and $new) { $ui.to = "$new" }
    if ($have -and $new -and $new -lt $have) {
        Ok 'not needed'
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
        if ($ui) { $ui.to = "$have"; Look 'same' 'You already have the newest version' }
        else { CatSit "$have" }
        return
    }
    robocopy $src.FullName $dir /E /XD Settings Logs .git /XF Update.bat .gitattributes .gitignore README.md /R:5 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { Say 'failed' Red; throw 'Copying the new files failed. Is the macro still open?' }
    Ok
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue

    if ($ui) {
        if ($have -and $new -and $new -eq $have) { Look 'same' 'You already have the newest version' }
        else { Look 'done' 'The new version is installed' }
    }
    elseif ($have -and $new -and $new -eq $have) { CatSit "$new" }
    elseif ($new) { Say ''; CatRun $(if ($have) { "$have" } else { '?' }) "$new" }
}

if ($Auto) {
    if (-not $Plain -and -not (OpenWindow) -and (Relaunch '-Plain' 'Normal')) { exit 0 }
    Look 'start' $(if ($Now) { 'Getting ready' } else { 'A new version is out' })
    try { $Host.UI.RawUI.WindowTitle = "Fatcobo - Update" } catch { }
    Banner
    if ($Now) { Say '   F9 pressed: installing the newest version, then the macro opens again.' Cyan }
    else { Say '   A new version is out: installing it before the macro starts.' Cyan }
    Say '   Your Settings and Logs folders are kept (your own walks, spots and options).'
    Say ''
    Start-Sleep -Milliseconds 1500
    $ok = $true
    try { RunUpdate } catch {
        $ok = $false
        Look 'fail' ($_.Exception.Message + "`n`nThe version you have still works. Run Update.bat later to try again.")
        Say ''
        Say ('   ' + $_.Exception.Message) Red
        Say ''
        Say '   Starting the version you have. Run Update.bat later to try again.' Yellow
    }
    Say ''
    if ($Ahk -ne '') {
        Say '   Starting the macro...' Green
        if ($ui) {
            if ($ok) {
                WaitArrived
                $ui.text = 'Opening Fatcobo'
                Start-Sleep -Milliseconds 1200
            } else { [void](WaitAnswer 20) }
        }
        else { Start-Sleep -Seconds $(if ($ok) { 2 } else { 10 }) }
        $newExe = Join-Path $dir 'Fatcobo.exe'
        if ($Script -eq '' -and (Split-Path $Ahk -Leaf) -ne 'Fatcobo.exe' -and (Test-Path -LiteralPath $newExe)) { $Ahk = $newExe }
        $a = if ($Script -ne '') { @(('"' + $Script + '"'), '--updated') } else { @('--updated') }
        try { Start-Process -FilePath $Ahk -ArgumentList $a }
        catch {
            Say ('   Couldn''t start it: ' + $_.Exception.Message + '. Start it yourself.') Red
            if ($ui) {
                $ui.auto = $false
                Look 'fail' ('Couldn''t open Fatcobo: ' + $_.Exception.Message + "`n`nOpen it yourself.")
                [void](WaitAnswer 60)
            } else { Start-Sleep -Seconds 15 }
        }
    }
    CloseWindow
    exit $(if ($ok) { 0 } else { 1 })
}
if (-not $Full) {
    RunUpdate
    exit 0
}
if (-not $Win -and -not $Plain -and (Test-Path -LiteralPath (Join-Path $dir 'Lib\UpdateWindow.ps1')) -and (Relaunch '-Win' 'Hidden')) { exit 0 }
if ($Win) {
    if (-not (OpenWindow)) { [void](Relaunch '-Plain' 'Normal'); exit 0 }
    Look 'ask' 'Close the macro first. Your Settings and Logs are kept'
    $code = 0
    if ((WaitAnswer) -eq 'go') {
        try { RunUpdate; WaitArrived; if ($ui.phase -eq 'done') { $ui.text = 'You can open the macro again' } }
        catch { $code = 1; Look 'fail' ($_.Exception.Message + "`n`nCheck your internet and try again, or download the newest zip from github.com/$repo.") }
        [void](WaitAnswer)
    }
    CloseWindow
    exit $code
}

try { $Host.UI.RawUI.WindowTitle = "Fatcobo - Update" } catch { }
Banner
$cur = VersionOf (Join-Path $dir 'version.txt')
Say '   Close the macro before updating.' Yellow
Say '   Your Settings and Logs folders are kept (your own walks, spots and options).'
Say ''
Write-Host '   Current version: ' -NoNewline
Say $(if ($cur) { "$cur" } else { 'unknown' }) Cyan
Say ''
Write-Host '   Press any key to update...' -NoNewline -ForegroundColor White
try { [void][Console]::ReadKey($true) } catch { Read-Host | Out-Null }
Say ''
Say ''
$code = 0
try {
    RunUpdate
    Say ''
    Say '   Done! Start the macro again.' Green
} catch {
    $code = 1
    Say ''
    Say ('   ' + $_.Exception.Message) Red
    Say ''
    Say "   The update didn't work. Check your internet and try again," Yellow
    Say "   or download the newest zip from github.com/$repo." Yellow
}
Say ''
Write-Host '   Press any key to close.' -NoNewline -ForegroundColor DarkGray
try { [void][Console]::ReadKey($true) } catch { Read-Host | Out-Null }
exit $code
