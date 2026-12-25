# CS2 frametime and 1% low checklist

A short troubleshooting order for stutter, frametime spikes and weak 1% lows in CS2 on Windows 11. Work top to bottom. Change one thing at a time, measure, and keep only what helps on your PC.

Nothing here touches game files. Nothing here disables security features.

## 0. Baseline first

- [ ] Run `cs2-diag.ps1` and note every `[CHECK]` line.
- [ ] Pick one repeatable scene: the same demo playback, or the same spot on the same map.
- [ ] Record three runs of 60-120 seconds with PresentMon or CapFrameX. CS2's own `cl_showfps 2` works for a quick look.
- [ ] Write down average FPS, 1% low, 0.1% low and the worst frametime spikes.
- [ ] Let the game warm up first. The first minutes after launch or a driver update can stutter while shaders compile.
- [ ] Run-to-run variation of a few percent is normal. Count a change only if it moves 1% lows or spike counts clearly more than that, in most runs.

## 1. Windows 11

- [ ] **Power plan:** start with Balanced. Power saver limits performance. High or Ultimate performance usually gives little in CS2 and adds heat; measure before keeping it.
- [ ] **Game Mode:** leave it on. It holds back some background activity, such as update restarts, while you play.
- [ ] **HAGS** (Hardware-Accelerated GPU Scheduling): no universal answer. Measure the current state, switch, restart, measure again, keep the better 1% lows.
- [ ] **Fast Startup:** off gives a clean boot after every shutdown. Useful when odd behaviour survives a shutdown. Restart is always a full boot.
- [ ] **Background recording:** turn off Xbox Game Bar "Record what happened" if you don't use it. Continuous encoding costs resources.
- [ ] **Overlays and clip tools:** OBS replay buffer, Medal, Overwolf/Outplayed, GPU overlays and performance metrics can cause periodic stutter. Turn off auto-recording and test again.
- [ ] **RGB and peripheral software:** close what you don't need while playing and compare. Some suites poll devices and run background services.
- [ ] **MPO (Multiplane Overlay):** only relevant if you see flicker or stutter tied to overlays or video playback. Don't change it pre-emptively.

## 2. Display and frame pacing

- [ ] **Real refresh rate:** check Settings > System > Display > Advanced display for each monitor. A 240/360/500 Hz panel stuck at 60 Hz is a common and large loss. Causes: wrong input or cable (HDMI vs DisplayPort), refresh reset after a driver update, high-Hz mode off in the monitor menu.
- [ ] **Fullscreen vs Fullscreen Windowed:** on Windows 11, borderless with independent flip can be close to exclusive fullscreen, but not on every system. Compare `PresentMode` and 1% lows in PresentMon.
- [ ] **Stretched 4:3 in fullscreen** needs that resolution to exist as a display mode. If it falls back or shows the wrong size, fix the display mode instead of forcing the game.
- [ ] **V-Sync:** off in CS2 for the lowest input lag.
- [ ] **VRR (FreeSync / G-Sync):** helps when FPS often drops below the refresh rate. When FPS stays well above refresh, it does little. On 360-500 Hz, tearing is hard to see, so many players leave VRR off.
- [ ] **fps_max:** uncapped often gives the lowest latency but more heat and sometimes uneven frametimes. If FPS swings a lot, test a cap your PC holds steadily, above your refresh rate. Use one cap only: in-game `fps_max` or a driver cap, not both.
- [ ] **Second monitor:** if stutter shows up only when video plays on the second screen, test matching refresh rates or pausing the video.

## 3. AMD Radeon (Adrenalin)

- [ ] **Low latency in CS2:** the in-game low-latency option enables Anti-Lag 2 on supported Radeon GPUs. It is on by default. Keep it on unless your own measurements show a loss.
- [ ] **Anti-Lag (driver level):** reduces the render queue when the GPU is the limit. Smaller benefit when you are CPU-bound.
- [ ] **Anti-Lag+:** an older feature that modified game files and triggered VAC bans in CS2. AMD disabled it. Don't try to re-enable it.
- [ ] **Off for consistency:** Radeon Chill, Radeon Boost, Enhanced Sync, AMD Fluid Motion Frames. Leave Frame Rate Target Control off unless it is your single chosen cap.
- [ ] **Shader Cache:** leave at AMD Optimized.
- [ ] **Overlay and instant replay:** off for normal play if you don't use them.
- [ ] **Tuning:** aggressive undervolts or VRAM overclocks can pass a short benchmark and still crash in long matches (driver timeouts, Kernel-Power 41). Stock is often the better competitive choice. If you tune, change one value at a time, test for hours, and check Event Viewer afterwards.
- [ ] **After driver updates:** recheck refresh rate, scaling mode and custom resolutions. Updates can reset them.

## 4. NVIDIA (Control Panel / NVIDIA App)

- [ ] **Reflex:** use the in-game low-latency option (Reflex On). Compare On vs On + Boost by measuring; Boost keeps clocks high and uses more power.
- [ ] **Low Latency Mode (driver):** if Reflex is on in CS2, the in-game option is the one that matters. Don't stack extra latency settings without measuring.
- [ ] **Shader Cache Size:** leave at the driver default. Disabling it can cause stutter when shaders compile.
- [ ] **V-Sync (driver):** off, let the game control it.
- [ ] **Overlay, instant replay, recording:** off if you don't use them.
- [ ] **Driver:** prefer stable WHQL releases from NVIDIA. Avoid modified driver packages.
- [ ] **Tuning:** same rule as AMD. Stability over a few percent more FPS.

## 5. What to skip

- [ ] **Registry "FPS boost" packs and debloat scripts:** many undocumented changes, hard to undo, can break audio, updates or anti-cheat.
- [ ] **Timer resolution tools:** an extra background process. No reliable CS2 benefit.
- [ ] **HPET / `bcdedit` timer "fixes":** no reliable benefit on modern systems.
- [ ] **Disabling the page file:** can cause crashes or stutter when memory runs out.
- [ ] **RAM cleaners:** emptying standby memory forces re-reads from disk and can cause stutter.
- [ ] **Disabling Windows services in bulk:** risk of breaking updates, audio, Bluetooth or anti-cheat.
- [ ] **Game boosters that close processes:** can close Steam, FACEIT or your browser mid-queue.
- [ ] **Turning off Microsoft Defender, Memory Integrity (HVCI) or VBS for FPS:** small or no gain, weaker security, and FACEIT Anti-Cheat requires security features such as Secure Boot and TPM on many systems. If FACEIT says a feature is required, enable it.

## Rollback

Before any change, note the old value or export the registry key you edit. Change one thing, measure, and revert anything that doesn't clearly help.
