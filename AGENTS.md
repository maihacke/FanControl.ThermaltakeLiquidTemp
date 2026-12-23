# Working rules (keep this file short)

FanControl plugin that reads the liquid temperature of a Thermaltake TH V2 Ultra EX ARGB cooler
(USB `264A:233C`). C# in `src/Plugin.cs`.

## Principles
- KISS. The smallest change that solves the problem. No new dependency, layer or option without a reason.
- Low footprint: one request per second, and `Update()` never touches the device.
- Evidence before fixes: reproduce or measure first, then change, then measure again.
- Say what was not tested.

## Protocol
USB `264A:233C`, interface 0. Request (report ID first): `00 82 01 00 80`, padded to the output report length.
Reply: `00 82 01 00 80 LL HH ...`, temperature in °C = `(LL + 256 * HH) / 100`.

## README
- Write for end users. Technical details belong only in the `Development` section at the end.
- Installation comes first, with manual steps; it is what most readers look for.
- Keep it short and uncluttered: no feature lists or detail a user does not need to act on.
- Keep the credits to the projects this builds on.

## Loop
Before a phase, read its steps: `.claude/skills/<design|dev|qa>/SKILL.md` (plain Markdown, for any agent).
**Design** - **Dev** - **QA** - **Release**.

## Build, test, release
- Build: `.\build.ps1` (compiler that ships with Windows, so C# 5 only).
- Test: `.\test\qa.ps1` (needs the cooler). Then check the sensor in FanControl.
- Install: `.\install.ps1`.
- Release: raise the version in `src/Plugin.cs` (SemVer), give it a section in `CHANGELOG.md`, commit, then
  `.\release.ps1` (test, zip, private-content scan, tag; local only), then `.\release.ps1 publish`
  (push and GitHub release). Agents ask in the chat first and pass `-Confirmed` only after the yes.

## Guard rails
- **NEVER PUBLISH WITHOUT THE USER'S EXPLICIT APPROVAL.** No push, new remote or repository, release, upload or
  change to public. Show first what goes out and where. Approval covers that one action only.
- **Check for private content before every push or publish**, including history and release files: personal data,
  user paths, serial numbers, tokens and keys, logs, vendor files. Report what was searched and found.
- Send only the request listed under Protocol. Other programs use the same device.
- Do not change the plugin name or sensor Id: FanControl configurations refer to them.
- Commit and push only when asked. No vendor files, binaries or captures in git.
- Elevation (UAC) is confirmed by the user, never worked around.
