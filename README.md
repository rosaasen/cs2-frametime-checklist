# CS2 frametime checklist

A read-only Windows diagnostic script and a short, no-placebo checklist for CS2 frametime and 1% low problems.

- `cs2-diag.ps1` reads a few Windows settings and prints a summary. It changes nothing.
- `CHECKLIST.md` is the troubleshooting order: baseline, Windows 11, display and frame pacing, AMD, NVIDIA, and what to skip.

No game files are read or modified. No anti-cheat risk from running the script: it only reads system settings and prints them.

## Run the script

Open PowerShell in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\cs2-diag.ps1
```

`-ExecutionPolicy Bypass` applies to that one run only.

Save the report to a text file (optional):

```powershell
powershell -ExecutionPolicy Bypass -File .\cs2-diag.ps1 -OutFile .\diag-report.txt
```

Works in Windows PowerShell 5.1 and PowerShell 7. No administrator rights needed.

### What it reads

| Check | Source |
|---|---|
| Power plan | `powercfg /getactivescheme` |
| HAGS | `HwSchMode` in the graphics drivers registry key |
| Game Mode | Game Bar registry values |
| Displays and refresh rate | `EnumDisplaySettings` (current Hz and highest Hz per resolution), WMI fallback |
| GPU and driver | `Win32_VideoController` (name, driver version, driver date) |
| Resizable BAR | `nvidia-smi` or driver registry values, if readable |
| Power management | Fast Startup, PCIe Link State Power Management, USB selective suspend, sleep timeout |

Tags: `[OK]` looks fine, `[CHECK]` worth looking at, `[INFO]` context.

### Privacy

The report does not print your user name, computer name, IP or MAC addresses, or hardware serial numbers. You can paste it into Discord or Reddit.

### Example output (sample data)

```text
CS2 frametime diagnostic (read-only)
No changes are made to your system. No personal identifiers are printed.
Generated: 2026-01-15 18:40
------------------------------------------------------------------------
[OK]     Power plan: Balanced
         Balanced is fine for most systems. Compare other plans only by measuring.
[INFO]   HAGS: On (HwSchMode=2)
         Effect depends on GPU, driver and game. Test both states and compare 1% lows.
[OK]     Game Mode: On (Windows default)
[OK]     Display 1 (Example 27" 240Hz): 2560x1440 @ 240 Hz (highest at this resolution: 240 Hz, primary)
[CHECK]  Display 2: 1920x1080 @ 60 Hz (highest at this resolution: 144 Hz)
         Running at 60 Hz while a higher rate is available. Check Settings > System > Display > Advanced display, cable and input.
[INFO]   Multi-monitor refresh: 240 Hz / 60 Hz
         Different refresh rates. If stutter appears when something moves on the second screen, test matching rates.
[OK]     GPU: Example Radeon RX 7000 (AMD) | driver 32.0.12000.0 | 2025-11-20
[INFO]   Resizable BAR: not readable without extra tools
         Check GPU-Z ("Resizable BAR" field) or BIOS if you want to confirm.
[OK]     Fast Startup: Off
[INFO]   PCIe Link State Power Management: AC: Moderate power savings
[INFO]   USB selective suspend: Enabled (AC)
         Usually fine. If a USB mouse or headset drops out, test with it disabled.
[OK]     Sleep after (AC): Never
------------------------------------------------------------------------
Summary: 6 OK | 1 CHECK | 5 INFO
CHECK = worth looking at. INFO = context, not a problem by itself. Change one thing at a time and measure.
```

## Checklist

See [CHECKLIST.md](CHECKLIST.md).

## Full guide

The full CS2 Frametime Guide 2027 ($9) covers measurement with PresentMon, custom 4:3 resolutions, AMD tuning limits and rollback steps.

[Buy CS2 Frametime Guide 2027 ($9 — instant ZIP download via Stripe)](https://buy.stripe.com/dRm4gyejQ6aF7Glelq77O03)

## License

MIT. See [LICENSE](LICENSE).
