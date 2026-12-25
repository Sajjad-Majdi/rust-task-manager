# Builds Rust Task Manager and writes the shipping files to ..\..\Executables:
#   RustTaskManager-<ver>-setup.exe, RustTaskManager-<ver>-portable.exe
# Usage: powershell -File tools\release.ps1 [-Version 0.1.0]
# -Online builds without --offline (CI; the developer's PC uses the local crates mirror and --offline).
# -Only app is still accepted (Rust File Explorer now lives in its own repo, rust-file-explorer).
param([string]$Version = "0.2.0", [switch]$Online, [string]$Only = "")
$ErrorActionPreference = "Stop"
$src = Split-Path -Parent $PSScriptRoot
$out = Join-Path (Split-Path -Parent $src) "Executables"
$nsis = @(
  (Join-Path $env:LOCALAPPDATA "tauri\NSIS\makensis.exe"),
  (Join-Path $env:LOCALAPPDATA "tauri\NSIS\Bin\makensis.exe"),
  "C:\Program Files (x86)\NSIS\makensis.exe",
  "C:\Program Files\NSIS\makensis.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $nsis) { throw "makensis.exe (NSIS) not found" }
$cargoArgs = @("build", "--release")
if (-not $Online) { $cargoArgs += "--offline" }
New-Item -ItemType Directory -Force $out | Out-Null

$apps = @(
  @{ Dir = "app"; Exe = "RustTaskManager.exe";  Cli = "wtm.exe"; Name = "Rust Task Manager";  Id = "com.sajjad.wintools.taskman"; File = "RustTaskManager";  Icon = "wintask.ico"; OldExe = "wintask.exe"; OldName = "Win Tools Task Manager" }
)

if ($Only) { $apps = @($apps | Where-Object { $_.Dir -eq $Only }) }
foreach ($a in $apps) {
  $pkg = Join-Path $src $a.Dir
  Write-Host "== building $($a.Name) $Version"
  Push-Location $pkg
  & cargo @cargoArgs
  if ($LASTEXITCODE -ne 0) { Pop-Location; throw "cargo build failed in $($a.Dir)" }
  Pop-Location
  $bin = if ($env:CARGO_TARGET_DIR) { Join-Path $env:CARGO_TARGET_DIR "release" } else { Join-Path $pkg "target\release" }
  $stage = Join-Path $env:TEMP ("wt-stage-" + $a.Dir)
  Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
  New-Item -ItemType Directory -Force $stage | Out-Null
  Copy-Item (Join-Path $bin $a.Exe) $stage
  Copy-Item (Join-Path $bin $a.Cli) $stage
  Copy-Item (Join-Path $src "installer\LICENSES.txt") $stage
  $setup = Join-Path $out ("{0}-{1}-setup.exe" -f $a.File, $Version)
  & $nsis /V2 "/DVERSION=$Version" "/DEXESIZE=$((Get-Item (Join-Path $stage $a.Exe)).Length)" "/DSTAGE=$stage" "/DOUTFILE=$setup" "/DAPPID=$($a.Id)" "/DAPPNAME=$($a.Name)" `
      "/DEXE=$($a.Exe)" "/DCLI=$($a.Cli)" "/DOLDEXE=$($a.OldExe)" "/DOLDNAME=$($a.OldName)" "/DICON=$(Join-Path $src ('installer\' + $a.Icon))" (Join-Path $src "installer\wintools.nsi")
  if ($LASTEXITCODE -ne 0) { throw "makensis failed for $($a.Name)" }
  Copy-Item (Join-Path $bin $a.Exe) (Join-Path $out ("{0}-{1}-portable.exe" -f $a.File, $Version)) -Force
}
Get-ChildItem $out | Select-Object Name, Length | Format-Table -AutoSize
