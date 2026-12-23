# Builds the plugin and runs it against the real cooler for about 20 seconds.
param([string]$FanControl = "${env:ProgramFiles(x86)}\FanControl")
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
& "$root\build.ps1" -FanControl $FanControl
$out = "$root\dist\qa"
New-Item -ItemType Directory -Force $out | Out-Null
Copy-Item "$root\dist\FanControl.ThermaltakeLiquidTemp.dll", "$FanControl\FanControl.Plugins.dll", "$FanControl\HidSharp.dll" $out
$netstandard = "$env:windir\Microsoft.NET\assembly\GAC_MSIL\netstandard\v4.0_2.0.0.0__cc7b13ffcd2ddd51\netstandard.dll"
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo "/out:$out\Harness.exe" "/reference:$netstandard" `
    "/reference:$out\FanControl.Plugins.dll" "/reference:$out\FanControl.ThermaltakeLiquidTemp.dll" "$PSScriptRoot\Harness.cs"
if ($LASTEXITCODE -ne 0) { throw 'Test build failed.' }
& "$out\Harness.exe"
if ($LASTEXITCODE -ne 0) { throw 'Test failed.' }
