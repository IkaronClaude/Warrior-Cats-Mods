# WaCa mod installer AND updater: finds Warrior Cats: Clans of the Forest through Steam and copies the mod in this
# folder (files\Wrc\...) into the game's folder. The same script is in every WaCa mod's folder. Run it again for an
# update: the mod's code is replaced whole, and your settings are kept.
# Settings on an update: a copy of each config file as it was SHIPPED is kept in ue4ss\WaCa-shipped-config\<Mod>. A
# line you changed (it differs from what was shipped) is carried into the new file; every other line takes the new
# default. The first update by this installer has no shipped copy to compare with: the old config folder is saved as
# config-backup-<time> and the new defaults go in.
# UE4SS (the mod loader) is installed from the bundle's ue4ss-base folder when the game doesn't have it yet.
# Usage: double-click install.bat (or: powershell -ExecutionPolicy Bypass -File install.ps1 [-GameDir "<folder>"])
param([string]$GameDir = "")

$ErrorActionPreference = "Stop"
$AppId = "3960600"
$Payload = Join-Path $PSScriptRoot "files"
$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$Remember = Join-Path $env:LOCALAPPDATA "WaCaMods\gamedir.txt"

function Find-Game {
    $steam = (Get-ItemProperty "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
    if (-not $steam) { return $null }
    $libs = @($steam)
    $vdf = Join-Path $steam "steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
        foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) { $libs += $m.Groups[1].Value -replace '\\\\', '\' }
    }
    foreach ($lib in ($libs | Select-Object -Unique)) {
        $acf = Join-Path $lib "steamapps\appmanifest_$AppId.acf"
        if (Test-Path $acf) {
            $dir = [regex]::Match((Get-Content $acf -Raw), '"installdir"\s+"([^"]+)"').Groups[1].Value
            $full = Join-Path $lib "steamapps\common\$dir"
            if (Test-Path $full) { return $full }
        }
    }
    return $null
}

function Pick-Folder {
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = "Select the Warrior Cats: Clans of the Forest game folder (the one containing 'Wrc')"
    if ($d.ShowDialog() -eq "OK") { return $d.SelectedPath }
    return $null
}

function Read-Text($path) {
    $text = [IO.File]::ReadAllText($path)
    if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }
    return $text
}

function Same-File($a, $b) {
    if (-not (Test-Path $a) -or -not (Test-Path $b)) { return $false }
    return (Read-Text $a) -eq (Read-Text $b)
}

# "section|key|n" -> the line's key / value / section, for every active Key = Value line (n counts repeats of a key)
function Ini-Map($text) {
    $map = [ordered]@{}
    $section = ""; $seen = @{}
    foreach ($line in ($text -split "\r?\n")) {
        $t = $line.Trim()
        if ($t -match '^\[(.+)\]') { $section = $Matches[1].Trim(); continue }
        if ($t -eq "" -or $t.StartsWith(";") -or $t.StartsWith("#")) { continue }
        if ($t -match '^([^=]+?)\s*=\s*(.*)$') {
            $k = "$($section.ToLower())|$($Matches[1].Trim().ToLower())"
            $n = 0; if ($seen.ContainsKey($k)) { $n = $seen[$k] + 1 }; $seen[$k] = $n
            $map["$k|$n"] = @{ Value = $Matches[2].Trim(); Key = $Matches[1].Trim(); Section = $section }
        }
    }
    return $map
}

# the new file with the player's changed lines (theirs vs shipped) laid over it -> @(text, lines kept)
function Merge-Ini($shipped, $user, $new) {
    $S = Ini-Map $shipped; $U = Ini-Map $user
    $changes = [ordered]@{}
    foreach ($id in $U.Keys) { if (-not $S.Contains($id) -or $S[$id].Value -ne $U[$id].Value) { $changes[$id] = $U[$id] } }
    $nl = "`n"; if ($new.Contains("`r`n")) { $nl = "`r`n" }
    $lines = New-Object Collections.Generic.List[string]
    $lines.AddRange([string[]]($new -split "\r?\n"))
    $used = @{}; $section = ""; $seen = @{}; $sectionEnd = @{ "" = -1 }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $t = $lines[$i].Trim()
        if ($t -match '^\[(.+)\]') { $section = $Matches[1].Trim().ToLower(); $sectionEnd[$section] = $i; continue }
        if ($t -ne "") { $sectionEnd[$section] = $i }
        if ($t -eq "" -or $t.StartsWith(";") -or $t.StartsWith("#")) { continue }
        if ($t -match '^([^=]+?)\s*=\s*(.*)$') {
            $k = "$section|$($Matches[1].Trim().ToLower())"
            $n = 0; if ($seen.ContainsKey($k)) { $n = $seen[$k] + 1 }; $seen[$k] = $n
            if ($changes.Contains("$k|$n")) {
                $indent = [regex]::Match($lines[$i], '^\s*').Value
                $lines[$i] = "$indent$($Matches[1].Trim()) = $($changes["$k|$n"].Value)"
                $used["$k|$n"] = $true
            }
        }
    }
    # changed lines the new file has no place for (keys you added): at the end of their section, or a new section
    $left = @($changes.Keys | Where-Object { -not $used.ContainsKey($_) })
    foreach ($sec in @($left | ForEach-Object { $changes[$_].Section } | Select-Object -Unique)) {
        $add = [string[]]@($left | Where-Object { $changes[$_].Section -eq $sec } | ForEach-Object { "$($changes[$_].Key) = $($changes[$_].Value)" })
        $low = $sec.ToLower()
        if ($sectionEnd.ContainsKey($low)) {
            $at = $sectionEnd[$low] + 1
            $lines.InsertRange($at, $add)
            foreach ($s in @($sectionEnd.Keys)) { if ($sectionEnd[$s] -ge $at) { $sectionEnd[$s] += $add.Count } }
            $sectionEnd[$low] = $at + $add.Count - 1
        } else {
            $lines.Add(""); $lines.Add("[$sec]"); $lines.AddRange($add)
        }
    }
    $kept = @($changes.Keys | ForEach-Object { $c = $changes[$_]; $p = ""; if ($c.Section) { $p = "[$($c.Section)] " }; "$p$($c.Key) = $($c.Value)" })
    return @(($lines -join $nl), $kept)
}

# one mod's config folder: $newCfg = this package's, $cfg = the game's, $shippedCfg = what the last install shipped
function Install-Config($modName, $newCfg, $cfg, $shippedCfg) {
    if (-not (Test-Path $newCfg)) { return }
    if ((Test-Path $cfg) -and -not (Test-Path $shippedCfg)) {
        # an install from before this installer kept records: back up, new defaults
        $differs = @(Get-ChildItem $newCfg -File -Recurse | Where-Object {
            -not (Same-File $_.FullName (Join-Path $cfg $_.FullName.Substring($newCfg.Length))) })
        if ($differs.Count -gt 0) {
            $backup = Join-Path (Split-Path $cfg -Parent) "config-backup-$Stamp"
            Copy-Item $cfg $backup -Recurse
            Write-Host "  $modName settings: the new defaults; your old settings are saved in $backup" -ForegroundColor Yellow
            Write-Host "  (from the next update on, the settings you change are kept)" -ForegroundColor Yellow
        }
        Copy-Item (Join-Path $newCfg "*") $cfg -Recurse -Force
    } else {
        New-Item -ItemType Directory -Force $cfg | Out-Null
        foreach ($f in Get-ChildItem $newCfg -File -Recurse) {
            $rel = $f.FullName.Substring($newCfg.Length).TrimStart('\')
            $dst = Join-Path $cfg $rel
            $old = Join-Path $shippedCfg $rel
            New-Item -ItemType Directory -Force (Split-Path $dst -Parent) | Out-Null
            if (-not (Test-Path $dst) -or -not (Test-Path $old) -or (Same-File $dst $old)) {
                Copy-Item $f.FullName $dst -Force                      # new, or you never changed it: the new file
            } elseif (Same-File $f.FullName $old) {
                # the update doesn't change this file: yours stays
            } elseif ($f.Extension -eq ".ini") {
                $r = Merge-Ini (Read-Text $old) (Read-Text $dst) (Read-Text $f.FullName)
                Copy-Item $dst "$dst.before-update-$Stamp"
                [IO.File]::WriteAllText($dst, $r[0], (New-Object Text.UTF8Encoding($false)))
                foreach ($c in $r[1]) { Write-Host "  config\$rel - your setting kept: $c" }
            } else {
                Copy-Item $f.FullName "$dst.new" -Force
                Write-Host "  config\$rel - changed by you AND by the update: yours kept, the update's is $rel.new" -ForegroundColor Yellow
            }
        }
    }
    if (Test-Path $shippedCfg) { Remove-Item $shippedCfg -Recurse -Force }
    New-Item -ItemType Directory -Force $shippedCfg | Out-Null
    Copy-Item (Join-Path $newCfg "*") $shippedCfg -Recurse -Force
}

if (-not $GameDir -and (Test-Path $Remember)) {
    $r = (Get-Content $Remember -Raw).Trim()
    if ($r -and (Test-Path (Join-Path $r "Wrc\Binaries\Win64"))) { $GameDir = $r }
}
if (-not $GameDir) { $GameDir = Find-Game }
if (-not $GameDir) {
    Write-Host "Could not find the game through Steam - please pick its folder."
    $GameDir = Pick-Folder
}
$Win64 = Join-Path $GameDir "Wrc\Binaries\Win64"
if (-not $GameDir -or -not (Test-Path $Win64)) {
    Write-Host "That doesn't look like the game folder (no Wrc\Binaries\Win64 inside): $GameDir" -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Force (Split-Path $Remember -Parent) | Out-Null
Set-Content $Remember $GameDir
Write-Host "Game folder: $GameDir"

# the game locks the mods' DLL while it runs
while (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "Wrc-Win64-*" }) {
    Write-Host "The game is running - close it, then press Enter here." -ForegroundColor Yellow
    [void](Read-Host)
}

$Ue4ss = Join-Path $Win64 "ue4ss"
$ModsDir = Join-Path $Ue4ss "Mods"
$Ue4ssBase = Join-Path (Split-Path $PSScriptRoot -Parent) "ue4ss-base"
if (-not (Test-Path (Join-Path $Ue4ss "UE4SS.dll")) -and (Test-Path (Join-Path $Ue4ssBase "Wrc"))) {
    # (an existing UE4SS - e.g. the Nexus one - is never touched)
    Copy-Item (Join-Path $Ue4ssBase "Wrc") $GameDir -Recurse -Force
    Write-Host "Installed UE4SS (the mod loader)" -ForegroundColor Green
}
if (-not (Test-Path (Join-Path $Ue4ss "UE4SS.dll"))) {
    Write-Host "UE4SS is not installed in this game folder - install UE4SS first (see the README), then run this again." -ForegroundColor Red
    exit 1
}
if (Test-Path (Join-Path $ModsDir "WaCaModKit")) {
    Write-Host "The old all-in-one WaCa ModKit is still installed - run uninstall-old.bat first, then this again." -ForegroundColor Red
    exit 1
}

$newMods = Get-ChildItem (Join-Path $Payload "Wrc\Binaries\Win64\ue4ss\Mods") -Directory
if (-not ($newMods | Where-Object { $_.Name -eq "WaCaCore" }) -and -not (Test-Path (Join-Path $ModsDir "WaCaCore"))) {
    Write-Host "WaCa Core isn't installed yet - every WaCa mod needs it. Install WaCa Core first, then this again." -ForegroundColor Red
    exit 1
}

$modsTxt = Join-Path $ModsDir "mods.txt"
$shippedRoot = Join-Path $Ue4ss "WaCa-shipped-config"
foreach ($mod in $newMods) {
    $dst = Join-Path $ModsDir $mod.Name
    if ($mod.Name -eq "shared") {
        # WaCa Core's Lua library, replaced whole (UE4SS's own shared files beside it stay)
        foreach ($lib in Get-ChildItem $mod.FullName -Directory) {
            $d = Join-Path $dst $lib.Name
            if (Test-Path $d) { Remove-Item $d -Recurse -Force }
        }
        New-Item -ItemType Directory -Force $dst | Out-Null
        Copy-Item (Join-Path $mod.FullName "*") $dst -Recurse -Force
        continue
    }
    $existed = Test-Path $dst
    # a mod you switched off (installed, but no enabled.txt and no "Mod : 1" line in mods.txt) stays off
    $wasOff = (Test-Path (Join-Path $dst "Scripts\main.lua")) -and -not (Test-Path (Join-Path $dst "enabled.txt")) -and
              -not ((Test-Path $modsTxt) -and (Get-Content $modsTxt | Where-Object { $_ -match ('^\s*' + [regex]::Escape($mod.Name) + '\s*:\s*1\s*$') }))
    $oldVersion = ""
    $oldMain = Join-Path $dst "Scripts\main.lua"
    if (Test-Path $oldMain) {
        $m = Select-String -Path $oldMain -Pattern 'local VERSION = "([^"]+)"' | Select-Object -First 1
        if ($m) { $oldVersion = $m.Matches[0].Groups[1].Value }
    }
    # the code is replaced whole (a file an older version had would otherwise be left behind)
    foreach ($code in "Scripts", "dlls") {
        $d = Join-Path $dst $code
        if (Test-Path $d) { Remove-Item $d -Recurse -Force }
    }
    New-Item -ItemType Directory -Force $dst | Out-Null
    foreach ($item in Get-ChildItem $mod.FullName) {
        if ($item.Name -eq "config" -or $item.Name -eq "enabled.txt") { continue }
        Copy-Item $item.FullName $dst -Recurse -Force
    }
    Install-Config $mod.Name (Join-Path $mod.FullName "config") (Join-Path $dst "config") (Join-Path $shippedRoot $mod.Name)

    if ($wasOff) {
        Write-Host "  $($mod.Name) is switched off - left off (an empty enabled.txt in its folder switches it on)" -ForegroundColor Yellow
    } else {
        Remove-Item (Join-Path $dst "enabled.txt.off") -Force -ErrorAction SilentlyContinue
        Set-Content (Join-Path $dst "enabled.txt") "" -Encoding ascii
        # (a "Mod : 0" line in mods.txt from earlier would win over enabled.txt)
        if (Test-Path $modsTxt) {
            $lines = Get-Content $modsTxt
            $pattern = '^\s*' + [regex]::Escape($mod.Name) + '\s*:\s*0\s*$'
            if ($lines | Where-Object { $_ -match $pattern }) {
                Set-Content $modsTxt ($lines | ForEach-Object { if ($_ -match $pattern) { "$($mod.Name) : 1" } else { $_ } }) -Encoding ascii
            }
        }
    }
    $newVersion = ""
    # (a content-only story pack has no Scripts\main.lua - no version line to show)
    $newMain = Join-Path $dst "Scripts\main.lua"
    if (Test-Path $newMain) {
        $m = Select-String -Path $newMain -Pattern 'local VERSION = "([^"]+)"' | Select-Object -First 1
        if ($m) { $newVersion = $m.Matches[0].Groups[1].Value }
    }
    if (-not $existed -or -not $oldVersion) { Write-Host "Installed $($mod.Name) $newVersion" -ForegroundColor Green }
    elseif ($oldVersion -eq $newVersion) { Write-Host "$($mod.Name) $newVersion - already this version, reinstalled" -ForegroundColor Green }
    else { Write-Host "Updated $($mod.Name) $oldVersion -> $newVersion" -ForegroundColor Green }
}

# content paks (Wrc\Content\Paks\~mods); a copy of the same pak in LogicMods from an earlier install would load twice
$paks = Join-Path $Payload "Wrc\Content\Paks\~mods"
if (Test-Path $paks) {
    $modPaks = Join-Path $GameDir "Wrc\Content\Paks\~mods"
    New-Item -ItemType Directory -Force $modPaks | Out-Null
    foreach ($pak in Get-ChildItem $paks -File) {
        Copy-Item $pak.FullName $modPaks -Force
        Remove-Item (Join-Path $GameDir "Wrc\Content\Paks\LogicMods\$($pak.Name)") -Force -ErrorAction SilentlyContinue
    }
    Write-Host "Installed the content pak(s) into Wrc\Content\Paks\~mods"
}

Write-Host "Done. Start the game from Steam as usual." -ForegroundColor Green
