# Builds and packs FanControl.ThermaltakeLiquidTemp-<version>.zip: the DLL, install.ps1 and the notes.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$version = [regex]::Match((Get-Content src\Plugin.cs -Raw), 'AssemblyFileVersion\("(\d+\.\d+\.\d+)').Groups[1].Value
if (-not $version) { throw 'No version found in src\Plugin.cs.' }
.\build.ps1
$stage = 'dist\package'
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force "$stage\dist" | Out-Null
Copy-Item dist\FanControl.ThermaltakeLiquidTemp.dll "$stage\dist"
Copy-Item install.ps1, README.md, LICENSE, CHANGELOG.md $stage
$zip = "dist\FanControl.ThermaltakeLiquidTemp-$version.zip"
Compress-Archive "$stage\*" $zip -Force
Get-Item $zip | ForEach-Object Name
