# Copyright 2026-2027 Braden Ganetsky
# Distributed under the Boost Software License, Version 1.0.
# https://www.boost.org/LICENSE_1_0.txt

param(
  [Parameter(Mandatory=$true)]
  [string]$inputVersion,

  [Parameter(Mandatory=$true)]
  [string]$installPath
)

mkdir $installPath -Force
$installPath = Resolve-Path $installPath

$scriptPath = Join-Path $PSScriptRoot 'get_install_args.py'
if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
  throw "Could not find 'get_install_args.py' next to this script 'install_msvc.ps1'"
}
$expectedScriptHash = 'D187E2C0774D15A78BC8ADBBAF7EF800D8BC70235FD0BE67364C74114F2E3DC1'
if ((Get-FileHash -LiteralPath $scriptPath -Algorithm SHA256).Hash -ne $expectedScriptHash) {
  throw "'get_install_args.py' does not match the expected file hash"
}

$scriptOutput = @(python $scriptPath $inputVersion 2>&1)

if ($LASTEXITCODE -eq 0) {
  $vsVersion = $scriptOutput[0]
  $bootstrapper = $scriptOutput[1]
  $componentID = $scriptOutput[2]
  Write-Host "Installing Visual Studio $vsVersion at $installPath"
} else {
  Write-Error "get_install_args.py failed with exit code: $LASTEXITCODE"
  Write-Error $scriptOutput
  exit $LASTEXITCODE
}

Invoke-Webrequest -Uri $bootstrapper -OutFile vs_buildtools.exe

$installArgs = @(
  '--quiet', '--norestart',
  '--installPath', $installPath,
  '--add', 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64',
  '--includeRecommended',
  '--noUpdateInstaller'
)
if ($componentID -ne 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64') {
  $installArgs += @('--add', $componentID)
}

Start-Process `
  -FilePath ".\vs_buildtools.exe" `
  -ArgumentList $installArgs `
  -NoNewWindow `
  -Wait

Remove-Item .\vs_buildtools.exe
