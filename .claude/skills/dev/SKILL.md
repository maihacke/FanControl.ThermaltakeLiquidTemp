---
name: dev
description: Implement a designed change or fix a bug in the plugin.
---
1. Bug: reproduce or measure it first (FanControl's `log.txt`, `test\qa.ps1`). No fix on a guess.
2. Smallest diff. No new dependency, option or layer without a reason. C# 5 only.
3. Match the style around it. Comment only what the code cannot say.
4. One topic per change. Note it under `## Unreleased` in `CHANGELOG.md`; update `README.md` if behaviour changed.
5. Continue with the `qa` skill.
