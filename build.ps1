# Builds dist\FanControl.ThermaltakeLiquidTemp.dll with the C# compiler built into Windows.
param([string]$FanControl = "${env:ProgramFiles(x86)}\FanControl")
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force "$PSScriptRoot\dist" | Out-Null
# FanControl.Plugins.dll targets netstandard 2.0.
$netstandard = "$env:windir\Microsoft.NET\assembly\GAC_MSIL\netstandard\v4.0_2.0.0.0__cc7b13ffcd2ddd51\netstandard.dll"
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:library /optimize+ `
    "/out:$PSScriptRoot\dist\FanControl.ThermaltakeLiquidTemp.dll" `
    "/reference:$netstandard" `
    "/reference:$FanControl\FanControl.Plugins.dll" `
    "/reference:$FanControl\HidSharp.dll" `
    "$PSScriptRoot\src\Plugin.cs"
if ($LASTEXITCODE -ne 0) { throw "Build failed." }
