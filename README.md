# FanControl.ThermaltakeLiquidTemp

See the water temperature of your Thermaltake TH V2 Ultra EX ARGB cooler in
[FanControl](https://github.com/Rem0o/FanControl.Releases), and let your fans react to it.

## What you need

- Windows with FanControl installed
- A Thermaltake TH V2 Ultra EX ARGB water cooler, with its USB cable connected. Tested with the 360 mm model (TH360).

## Installation

1. Download the zip file from the [latest release](https://github.com/maihacke/FanControl.ThermaltakeLiquidTemp/releases/latest).
2. Right-click it, choose **Properties**, tick **Unblock** and click OK. Then extract it.
3. Close FanControl completely: right-click its icon next to the clock and choose **Exit**.
4. Open `C:\Program Files (x86)\FanControl\Plugins`. If you used a similar plugin for this cooler before,
   delete its files (`FanControl.TTTHXXXv2ultraex.dll` and `HidLibrary.dll`, possibly in a subfolder).
5. Copy `FanControl.ThermaltakeLiquidTemp.dll` from the extracted `dist` folder into `Plugins`.
6. Start FanControl. You now have a temperature called **Liquid Temperature**. Choose it in a fan curve.

To update, repeat these steps with the newer release. To uninstall, close FanControl and delete the file
you copied.

## If something does not work

- **No temperature shown:** check the cooler's USB cable and restart FanControl. The file `log.txt` in the
  FanControl folder says why, in lines starting with `ThermaltakeLiquidTemp:`.
- **The temperature disappears for a moment:** the cooler did not answer. It comes back by itself.

## Credits

This plugin builds on the [original plugin by Plopsi](https://github.com/Plopsi/FanControl.TTTHXXXV2UltraExLT).
Thank you! It was written with the help of Claude (Anthropic).

## License and disclaimer

Free to use under the [MIT license](LICENSE). This is a private project, not affiliated with Thermaltake.
Use it at your own risk, without any warranty. Keep in mind that your fans may depend on this temperature.

## Development

- Build: `.\build.ps1` (uses the C# compiler that ships with Windows).
- Install a local build: `.\install.ps1`.
- Test and release: see [AGENTS.md](AGENTS.md), which also describes the USB protocol.
- How it works: the cooler is read in the background once per second over HID, with time limits. Only
  temperature replies are accepted, so other programs may use the cooler at the same time. After 10 seconds
  without a reply the sensor has no value. HidSharp, which ships with FanControl, is used for USB access.
- Taken from [Plopsi's plugin](https://github.com/Plopsi/FanControl.TTTHXXXV2UltraExLT) (MIT, Copyright (c)
  2025 Plopsi): USB ids and interface, request, reply decoding, plugin name and sensor identifier.
- Protocol confirmed by the notes in [klatooine/th-linux-lcd](https://github.com/klatooine/th-linux-lcd).
