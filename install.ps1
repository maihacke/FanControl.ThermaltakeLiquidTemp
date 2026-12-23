# Installs dist\FanControl.ThermaltakeLiquidTemp.dll. Asks for administrator rights, closes
# FanControl, disables older copies (renamed to .bak) and starts FanControl again.
param([string]$FanControl = "${env:ProgramFiles(x86)}\FanControl")
$ErrorActionPreference = 'Stop'

$new = "$PSScriptRoot\dist\FanControl.ThermaltakeLiquidTemp.dll"
if (-not (Test-Path $new)) { throw "Run build.ps1 first." }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')
if (-not $admin) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile', '-NoExit', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-FanControl', "`"$FanControl`""
    return
}

# The original plugin and earlier builds of this one provide the same sensor,
# so only one of them may stay active.
$old = @(Get-ChildItem "$FanControl\Plugins" -Recurse -File | Where-Object {
    $_.Name -in 'FanControl.TTTHXXXv2ultraex.dll', 'FanControl.TTTHXXXV2UltraExLT.dll', 'FanControl.ThermaltakeLiquidTemp.dll'
})

$running = Get-Process FanControl -ErrorAction SilentlyContinue
if ($running) {
    $running | Stop-Process -Force
    $running | Wait-Process -Timeout 15
}

# Windows can release a DLL a moment after the process has ended.
function Invoke-WithRetry([scriptblock]$Action) {
    for ($try = 1; ; $try++) {
        try { & $Action; return }
        catch [System.IO.IOException] {
            if ($try -ge 20) { throw }
            Start-Sleep -Milliseconds 500
        }
    }
}

try {
    foreach ($dll in $old) {
        # A backup must not end in .dll, or FanControl would load it too.
        $backup = "$($dll.FullName).bak"
        # Keep an earlier backup: it may be the only installed copy of the original plugin.
        if (Test-Path $backup) { $backup = "$($dll.FullName).$(Get-Date -Format yyyyMMdd-HHmmss).bak" }
        Invoke-WithRetry { Move-Item $dll.FullName $backup }
        Write-Host "Disabled $($dll.FullName)"
    }
    Invoke-WithRetry { Copy-Item $new "$FanControl\Plugins" -Force }
    # A downloaded DLL is marked as blocked, and FanControl could not load it.
    Unblock-File "$FanControl\Plugins\FanControl.ThermaltakeLiquidTemp.dll"
    Write-Host "Installed to $FanControl\Plugins"
}
finally {
    # Restart even if something failed, so the fans stay controlled.
    # The FanControl scheduled task starts it the same way as at logon.
    if (Get-ScheduledTask -TaskName FanControl -ErrorAction SilentlyContinue) {
        Start-ScheduledTask -TaskName FanControl
    } else {
        Start-Process "$FanControl\FanControl.exe"
    }
}
