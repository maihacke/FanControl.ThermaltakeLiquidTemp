# Release in two steps. Nothing leaves the PC before the second one is confirmed.
#   release.ps1           test, package and scan the version set in src\Plugin.cs, then tag it (local only)
#   release.ps1 publish   show what goes out, ask, then push main and the tag and create the GitHub release
#     -Confirmed          skip the question: for an agent that already has the yes in its chat
# Extra strings that must never be published (serial numbers, names): private.txt, one per line, not in git.
param([ValidateSet('prepare', 'publish')][string]$Step = 'prepare', [switch]$Confirmed)
Set-Location $PSScriptRoot
$repo = 'maihacke/FanControl.ThermaltakeLiquidTemp'
$url = "https://github.com/$repo.git"

function Stop-Release($why) { Write-Host "STOPPED: $why"; exit 1 }

# Looks at every line in the history and the commit messages, and at every file in the zip. Returns the hits.
function Find-Private($zip) {
    $words = @($env:USERPROFILE, $env:USERPROFILE.Replace('\', '/'))
    if (Test-Path private.txt) { $words += Get-Content private.txt | Where-Object { $_.Trim() } }
    $pattern = (($words | ForEach-Object { [regex]::Escape($_) }) -join '|') +
               '|gh[pousr]_[A-Za-z0-9]{20,}|hf_[A-Za-z0-9]{20,}|BEGIN [A-Z ]*PRIVATE KEY|(password|passwd|api[_-]?key)\s*[=:]\s*\S{6,}'

    @(git log -p --no-color --format=%B HEAD) | Where-Object { $_ -match $pattern } | ForEach-Object { "history: $_" }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead("$PSScriptRoot\$zip")
    try {
        foreach ($entry in $archive.Entries) {
            $bytes = New-Object IO.MemoryStream
            $stream = $entry.Open(); $stream.CopyTo($bytes); $stream.Dispose()
            $data = $bytes.ToArray()
            foreach ($text in [Text.Encoding]::GetEncoding(28591).GetString($data), [Text.Encoding]::Unicode.GetString($data)) {
                $m = [regex]::Match($text, $pattern, 'IgnoreCase')
                if ($m.Success) { "$zip $($entry.FullName): $($m.Value)" }
            }
        }
    }
    finally { $archive.Dispose() }
}

$version = [regex]::Match((Get-Content src\Plugin.cs -Raw), 'AssemblyFileVersion\("(\d+\.\d+\.\d+)').Groups[1].Value
$tag = "v$version"
$zip = "dist\FanControl.ThermaltakeLiquidTemp-$version.zip"
$section = [regex]::Match((Get-Content CHANGELOG.md -Raw), "(?ms)^## $([regex]::Escape($version)) [^\n]*\n(.*?)(?=^## |\z)")
$notes = $section.Groups[1].Value.Trim()

if (git status --porcelain) { Stop-Release 'there are uncommitted changes' }
if ((git branch --show-current) -ne 'main') { Stop-Release 'not on main' }
if (-not $notes) { Stop-Release "CHANGELOG.md has no section for $version" }

if ($Step -eq 'prepare') {
    if (git tag -l $tag) { Stop-Release "tag $tag already exists; raise the version first" }
    powershell -NoProfile -ExecutionPolicy Bypass -File test\qa.ps1
    if ($LASTEXITCODE) { Stop-Release 'test failed' }
    powershell -NoProfile -ExecutionPolicy Bypass -File package.ps1
    if ($LASTEXITCODE -or -not (Test-Path $zip)) { Stop-Release 'packaging failed' }
    $hits = @(Find-Private $zip)
    if ($hits) { $hits | Select-Object -First 20 | Write-Host; Stop-Release 'private content found' }
    git tag -a $tag -m "Release $version"
    if ($LASTEXITCODE) { Stop-Release 'tag failed' }
    Write-Host "`nPrepared $tag, nothing published. Scan of history and $zip`: nothing private found."
    Write-Host "Publish with: .\release.ps1 publish      (undo: git tag -d $tag)"
    return
}

if ((git rev-list -n 1 $tag 2>$null) -ne (git rev-parse HEAD)) { Stop-Release "$tag is not the current commit; prepare the release first" }
if (-not (Test-Path $zip)) { Stop-Release "$zip is missing" }
$hits = @(Find-Private $zip)
if ($hits) { $hits | Select-Object -First 20 | Write-Host; Stop-Release 'private content found' }
$gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
if (-not $gh) { $gh = "$env:ProgramFiles\GitHub CLI\gh.exe" }
$visibility = & $gh api "repos/$repo" --jq .visibility 2>$null
$exists = -not $LASTEXITCODE
$target = if ($exists) { "$repo ($visibility)" } else { "a new PUBLIC repository $repo" }

Write-Host "To $target`: branch main, tag $tag, and a release with $zip"
Write-Host "Commit authors: $((git log --format='%an <%ae>' | Sort-Object -Unique) -join ', ')"
Write-Host $notes
if (-not $Confirmed -and (Read-Host 'Type yes to publish') -ne 'yes') { Stop-Release 'not confirmed, nothing published' }

if (-not $exists) {
    & $gh repo create $repo --public --description 'FanControl plugin: liquid temperature of Thermaltake TH V2 Ultra EX ARGB coolers'
    if ($LASTEXITCODE) { Stop-Release 'repository was not created' }
}
git push --atomic $url main "refs/tags/$tag"
if ($LASTEXITCODE) { Stop-Release 'push failed, nothing released' }
$notesFile = "$PSScriptRoot\dist\release-notes.md"
[IO.File]::WriteAllText($notesFile, $notes + "`n")
& $gh release create $tag $zip --repo $repo --verify-tag --title "FanControl.ThermaltakeLiquidTemp $version" --notes-file $notesFile
if ($LASTEXITCODE) { Stop-Release "pushed, but the release was not created" }
