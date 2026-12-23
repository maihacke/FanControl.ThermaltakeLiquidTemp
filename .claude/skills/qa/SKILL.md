---
name: qa
description: Verify a plugin change before it counts as done, and after installing it.
---
1. `.\test\qa.ps1` (build and about 20 seconds against the real cooler).
2. After `.\install.ps1`: check FanControl's log for lines starting with `ThermaltakeLiquidTemp:`.
3. Only the user can confirm the sensor value in FanControl.
4. Report: what passed, what failed (with output), what was not tested.
