# FalseLight Phase 3.1 performance report

## Status

The source includes Eco, Balanced, and Full presets, independent feature overrides, and on-demand rendering changes. The portable distribution is assembled from the native Rust build and includes Apache 2.0 attribution. Installer execution is restricted to the disposable GitHub runner workflow. The original Ada executable was only hashed on the host. The upstream comparisons used a separate build and temporary settings roots.

## Matched experiment

Upstream Ada is the release binary from commit `12e4819fec541c10c86103fff6c9e8aefe0d22a9`. The pre-change executable is the preserved Phase 2 build. All three portable binaries ran in Windows session 1, on the default primary-monitor placement, with the Balanced Windows power scheme, the same translucent background, and mascot, clipboard, weather, football, notifications, privacy, media and Steam disabled. CPU is the percentage of the full 12-logical-CPU machine. Idle rows average 15 one-second samples after a three-second settle. Expanded and transition rows use 10 one-second samples. Page updates and other OS workloads can vary between runs.

| Metric | Upstream Ada | FalseLight 0.2.0 | Phase 3.1 candidate |
| --- | ---: | ---: | ---: |
| First launch to visible HWND, ms | 536 | 701 | 728 |
| Warm launch median, ms | 321 | 522 | 545 |
| Idle CPU, % | 0.0258 | 0.0344 | 0.0000 |
| Idle working set, MiB | 75.65 | 74.72 | 74.17 |
| Idle private committed memory, MiB | 66.48 | 64.13 | 64.49 |
| Idle GPU, % on busiest queryable node | 0.078 | 0.108 | 0.000 |
| Idle GPU local-budget usage, MiB | 20.91 | 20.91 | 19.71 |
| Mean idle threads | 14.6 | 14.6 | 14.3 |
| Mean idle handles | 326.5 | 328.1 | 313.6 |
| Expanded steady CPU, % | 0.219 | 0.207 | 0.168 |
| Expanded steady GPU, % | 0.286 | 0.292 | 0.172 |
| Expanded GPU local-budget usage, MiB | 24.75 | 24.82 | 24.43 |
| Repeated-transition CPU, % | 5.47 | 4.67 | 4.32 |
| Repeated-transition GPU, % | 3.62 | 5.31 | 5.02 |
| Median expansion threshold, ms | 66 | 62 | 62 |
| Median collapse threshold, ms | 218 | 239 | 236 |
| Idle process read/write operations | 0 / 0 | 0 / 0 | 0 / 0 |
| Idle other I/O operations | 6 | 6 | 0 |

First launch and warm restart timings start before process creation and end when the visible notch HWND appears. No reboot or cache purge was used, so a true cold operating-system/cache launch remains unmeasured. A separate overlapping pre-change Ada/FalseLight run yielded 74.92 / 75.11 MiB working set and 0.093% / 0.102% collapsed GPU. The close results on the same machine indicate that the much larger difference from the original audit was environmental. The hardware startup difference persisted in this sequence, so startup should be profiled with process loader and first-composition events before attributing it to a specific change.

The GPU probe uses the same D3DKMT engine running-time and video-memory accounting as the original audit. WDDM memory budget groups do not identify physical GPU memory on integrated graphics. A zero means no delta on a queryable engine across the sample. Per-PID counts exclude DWM work and can report activity on different engine types for hardware and WARP. Window-region thresholds measure native responsiveness, with first-frame presentation and frame-time percentiles still unmeasured.

## Resource changes

- **Renderer and composition.** Balanced and Full prefer the existing D3D11 hardware backend. Eco tries WARP first, retaining Direct2D and DirectComposition. Devices fall back to the alternate backend if D3D11 device creation fails. The swap chain still has two premultiplied BGRA buffers. Inactive windows and unrelated page changes avoid unnecessary presentation. No working-set trim is used.
- **Timers.** Hidden page changes no longer make a static notch repaint. Timing-sensitive features still tick when hidden. The shell only calls SetWindowPos to restore topmost status when it has been lost. Eco has no mascot timer unless the user enables it, and decorative live motion is disabled. Balanced lets the mascot settle after a short appearance. Full keeps continuous ambient animation when wanted.
- **Media.** Session subscriptions remain the primary event source, with 15-second Eco and five-second Balanced fallbacks when subscriptions are complete. Full retains the one-second cadence. Missing subscriptions or pending art use the fast fallback. The old 200 ms ticker thread is gone. A Win32 repaint timer backs visible progress and lyrics only where needed. Eco starts LRCLIB requests when lyrics are opened.
- **Hidden pages.** Disabled pages are never constructed. Claude waits until visible before its first file read. System sampling is visibility-driven in Eco and Balanced, while Full retains its background graph.
- **Images and network.** Existing bounded dynamic bitmap caches and compressed input limits remain. Full still fetches remote league crests, album thumbnails and weather as applicable. Request sizes, timeouts, cancellation, reparse-point checks and opt-in clipboard privacy from Phase 2 remain in force.

## Feature-by-feature resource model

| Feature | Runtime cost and trigger |
| --- | --- |
| Media | One WinRT session worker, session events and fallback, WIC thumbnail decoding per track, bounded art/lyrics caches. In Eco, lyrics callback triggers the separate request worker. |
| Notifications | One WinRT subscription worker when Windows supports the listener. Recent toasts stay in a bounded memory list. Unsupported sessions can terminate the worker early. |
| Todo | Local persisted list and foreground text/layout work, with no dedicated thread. |
| Calendar | Local persisted events and visible calendar/card layout, with no dedicated thread. |
| Focus | Shell-driven tick and timed reminders, with no dedicated thread. |
| Reminders | Shell-driven scheduler and local storage, with no dedicated thread. |
| Shelf | Local state and temporary filesystem check workers when there are items to validate. OLE drop/open remains user-driven. |
| Clipboard | Sequence sampling and bounded entries after explicit opt-in. Skipped for host feature attribution to avoid collecting personal clipboard text. |
| Weather | One worker for forecast refresh and caching, plus image use and condition effects when visible. |
| Football | One tracker worker, longer idle schedule refresh, tighter live-match interval, crest request and disk/cache use. |
| System | Win32 CPU/RAM sampling and a bounded sparkline. Visibility-gated in Eco/Balanced. |
| Claude | Visibility-gated local JSON reads, parsed usage and timestamp state. |
| Privacy | One registry-watch worker if supported, with periodic fallback while permissions or data are unavailable. |
| Steam | One adaptive manifest scan worker when enabled, with idle delays when there are no downloads. |
| Desktop clock | Optional second device/swap chain and native window, plus time and visibility checks. It remains off by default. |
| Mascot | Optional shell timer and animations. Full continuous animation has a corresponding measured CPU and render cost in earlier mascot-on runs. |

## Limits and remaining checks

- Context-switch counts are a scheduling proxy, not a count of timer wake events. Short-lived threads can make the total delta unavailable. Per-process I/O counts include device and pipe operations and cannot separate disk from network bytes. End-of-window TCP snapshots do not capture transfers that completed between samples. PID-filtered ETW on a machine that allows the provider is needed for definitive attribution.
- Upstream Ada did not exit after WM_CLOSE in the portable fixture. Only the disposable Ada processes started by the benchmark were terminated after a timeout. The installed Ada binary and profiles were outside the fixture.
- Installer isolation has a manual workflow for a genuine 0.2.0 to 0.2.1 upgrade, current fresh install, exact shortcut targets, separate Run and uninstall entries, preserved settings and original executable hash, side-by-side process/window checks, and clean uninstall. The workflow must produce a passing run before treating that validation as complete.
- Before drawing conclusions about startup below 500 ms across devices, capture warm and cold loader traces and test WARP and hardware at other DPIs. WARP primarily targets collapsed memory and idle load, with different composition overhead during active transitions.

## Reproduce

`tools/benchmark.ps1` uses an isolated portable profile and never installs anything. Build `tools/gpu-probe.cpp` with the x64 Windows SDK developer prompt, for example `cl /LD tools\gpu-probe.cpp gdi32.lib /Fe:GpuProbe.dll`. Pass the DLL as `-GpuProbe`. Use `-Profile matched` for before/after and upstream comparison. Use `-Profile eco -Launches 50 -Samples 0 -RepeatedTransitions 50` for repeatability and resource cleanup. The Linux/non-interactive environment is unsuitable for this Win32 window test.
