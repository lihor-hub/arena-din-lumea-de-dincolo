# Arena din Lumea de Dincolo performance

## Regional navigation rasterization

`RegionSpace` now clears the walkable inset of the navigation grid and marks each current collision footprint with `AStarGrid2D.fill_solid_region()`. It applies the same height filter, collision margin, half-open edges, metre spacing and diagonal rule used by the former cell-by-cell scan. Every rebuild resets the cells, including after a quest changes the props, exits or actors. Each floor owns its grid for the lifetime of the scene. The rasterizer retains no grids or floor resources across portal crossings.

The matched comparison uses the same snapshot of the dirty Atelier project on top of `5b51210`. The two timing builds differ in `regions/region_space.gd`; the raster snapshot also includes the standalone test. Each run begins with a fresh private profile, then performs 24 round trips between the valley square and Tărâmul Celălalt in one process. It verifies the current scene and the persisted arrival after each trip. The first three repeats have the original observation window. The subsequent repeats run with a shorter window and exercise the same crossing. Times below are engine measurements on the private Intel Linux host.

| Metric | Native scan | Native raster | Chromium EGL scan | Chromium EGL raster (two runs) |
| --- | ---: | ---: | ---: | ---: |
| Median grid build | 244.72 ms | 0.41 ms | 467.35 ms | 0.50 ms each |
| Median portal reentry dispatch | 307.61 ms | 63.12 ms | 570.15 ms | 97.40 / 104.15 ms |
| Worst reentry frame interval | 328.24 ms | 69.11 ms | 600.80 ms | 203.60 / 189.90 ms |
| Reentry intervals over 100 ms | 24 | 0 | 28 | 8 / 22 |
| Reentry intervals over 250 ms | 24 | 0 | 24 | 0 / 0 |
| First Beyond resume dispatch | 561.36 ms | 309.35 ms | 998.90 ms | 416.20 / 532.10 ms |
| Longest frame interval at the first bridge fight | 512.82 ms | 515.65 ms | 1,862.80 ms | 2,026.40 / 1,809.20 ms |

The grid regression checks every cell against the former scan on 15 layouts, including authored floors from all four regions, staged quest changes and the removal of blockers. All 238,762 comparisons passed. The campaign, regional walks on all three routes, Beyond board save-retry fixture, and Mac input contract also passed in the private Linux copy.

Each final return ended at 6,143 nodes, 1,441 resources and zero orphans. Between the first and final return, engine static allocation rose by about 0.5 MiB native and 1.5 MiB in Chromium in both initial builds. The instrumented route keeps timing samples for the whole replay. Native final PSS samples were 1,913.5 MiB before and 1,914.6 MiB after. The Web heap capacity stayed at 286.25 MiB throughout the portal loop, and Chromium process-tree PSS varied. The replay shows stable scene counts and supplies no evidence of a floor leak in this loop. It covers one route for roughly one to two minutes per process.

The first Chromium raster replay had a 36.7-second gap in both the process and GPU samplers during the second duel return. The fresh-profile repeat recorded a 26.8-second frame interval after the initial Beyond resume dispatch and up to 10 seconds between process samples around that part of the trace. Both routes passed. The source of those interruptions is unresolved. The two portal loops independently show much lower synchronous reentry times. The GPU census saw Xvnc and the measured game or browser on the Intel render node. Other GPU clients can escape periodic sampling. Cold first-fight rendering and the remaining regional scene construction are still visible. Qualify those paths on Apple Silicon using the integrated export and the same route.

For a replay, prepare the before and after source snapshots once, then run each on the same host with fresh profile names. Use `--source` to test uncommitted changes with a snapshot that excludes `.godot`. The driver preserves the archive mode for the historical comparison below.

```sh
before=$(python3.13 tools/epic/perf/run.py prepare --source "$before_snapshot" --web --portal-cycles 24)
after=$(python3.13 tools/epic/perf/run.py prepare --source "$after_snapshot" --web --portal-cycles 24)
python3.13 tools/epic/perf/run.py run "$before" native n-baseline --profile baseline
python3.13 tools/epic/perf/run.py run "$after" native n-raster --profile raster
python3.13 tools/epic/perf/run.py run "$before" web w-baseline --profile baseline
python3.13 tools/epic/perf/run.py run "$after" web w-raster --profile raster
python3.13 tools/epic/perf/summarize.py "$before/n-baseline" "$after/n-raster" "$before/w-baseline" "$after/w-raster"
```

In an uninstrumented private project, run `godot --headless --path "$snapshot" -s res://tests/perf_test.gd` after headless editor import. Use isolated XDG directories for both steps. The later workspace snapshot also passed import and all raster comparisons. Replay logs and timing snapshots are not bundled.

Godot's rectangle fill applies after grid initialization and clips to the grid. The pinned 4.5.1 rectangle implementation confirms that the left and top edges are included and the right and bottom edges are excluded. The conversion rounds at engine vector precision to preserve boundary cells in shipped standard-precision builds. [AStarGrid2D](https://docs.godotengine.org/en/4.5/classes/class_astargrid2d.html) · [Godot 4.5.1 grid source](https://raw.githubusercontent.com/godotengine/godot/4.5.1-stable/core/math/a_star_grid_2d.cpp#L227-L237) · [Godot 4.5.1 Rect2 source](https://raw.githubusercontent.com/godotengine/godot/4.5.1-stable/core/math/rect2.h#L168-L189)

## Baseline investigation at 5b51210

### Reproduction

The investigation uses Godot 4.5.1 and a fresh `git archive 5b51210 godot`. The timing probe uses disposable copies under `arena-dincolo-perf` in the user's XDG cache. It keeps the shipped renderer settings, campaign scene, world builders, story dispatch, actors, voices and saves. Each platform gets a private data, config and cache directory. Chromium runs a private profile and uses a loopback-only export server. Timed runs serialize on a lock in the probe cache.

Run from the repository root on the QA host with `python3.13`, Playwright, psutil, Godot 4.5.1 and the matching single-threaded Web debug template. Set `GODOT` if the editor is not on `PATH`; use `--templates` and `--chrome` for nonstandard installations. Native and headed Chromium runs inherit the current display settings. Chromium defaults to accelerated headless ANGLE EGL. Specify `--browser-mode x11` to investigate the headed display path.

```sh
p=$(python3.13 tools/epic/perf/run.py prepare --web)
python3.13 tools/epic/perf/run.py run "$p" native n-cold --profile native
python3.13 tools/epic/perf/run.py run "$p" native n-warm --profile native
python3.13 tools/epic/perf/run.py run "$p" native n-low --profile native --width 640 --height 360
python3.13 tools/epic/perf/run.py run "$p" web w-cold --profile browser --port 43891
python3.13 tools/epic/perf/run.py run "$p" web w-warm --profile browser --port 43891
python3.13 tools/epic/perf/run.py run "$p" web w-low --profile browser --port 43891 --width 640 --height 360
python3.13 tools/epic/perf/summarize.py "$p"/n-{cold,warm,low} "$p"/w-{cold,warm,low}
```

Build a second private copy with `prepare --web --skip-voice` for the diagnostic that bypasses selected voice payload reads and Ogg stream construction while preserving bank header parsing and dialogue. Use `prepare --web --reuse-trail` for the diagnostic that retains the most recent AStarGrid2D only when the rectangular bounds and entire collision array match. Compare the three reentries against the uncached route. For a voice A/B comparison, use either two fresh profiles or two profiles warmed with their corresponding export and compare the same stage. Keep the port fixed across cold and warm runs within a Chromium profile so the origin stays constant. A fresh profile makes the application/driver caches cold to the extent visible here. Linux page cache and machine-wide driver state are shared. Warm runs restart the game with the same profile to retain cache state.

The route reuses the prior qualification approach for viewport inputs and unlocked audio, with the supplied `tools/epic/perf/beyond.json` homecoming fixture. The probe presents the title, opens the creator, begins a new game and holds W through rendered frames. From validated private checkpoints it opens and closes Judele Toader's dialogue three times, plays the first bridge fight and returns after defeat three times, then resumes at the portal and crosses between the valley and Tărâmul Celălalt three times. The probe sets zero HP only after playable duel frames to make the loss deterministic, waits for the game's normal confirmation gate, and presses Enter. The save transfers and defeat setup are fixture boundaries. The browser receives a real gesture for audio permission before the matched in-engine creator click.

Each `engine.log` records route assertions, wall-clock intervals between Godot process frames, synchronous call duration and the time from dispatch to a subsequent engine post-draw signal. Post-draw is an engine event and excludes hardware scan-out. Chromium also records `requestAnimationFrame` intervals, browser Long Tasks and lifecycle events in `browser.json`. The summary uses nearest-rank percentiles and strict >50, >100 and >250 ms counts. Short stage windows may contain too few frames for p99 to differ from the worst interval. Compare stage-specific tails and action timing before averaging unrelated phases. Engine monitors are sampled at stage end and may lag by up to one second. `process.jsonl` contains OS RSS and CPU time per process at roughly 750 ms intervals. Browser tree RSS sums shared pages repeatedly. Compare browser, GPU process and renderer RSS separately from Godot static allocation, WASM heap capacity, JavaScript heap and engine-reported video memory. Those measurements overlap in meaning and should never be added together. The final screenshots are taken after the measured route.

## Findings and integration

### Matched runs

Host used Intel Core i9-13980HX, Intel Raptor Lake-S integrated graphics, Mesa 26.3.2 and Linux 7.3.6. Native used Vulkan Forward+ with its shipped 2× MSAA. Chromium 160 used accelerated ANGLE EGL on the same adapter, WebGL Compatibility and the shipped Web MSAA setting. Each baseline used 1280×720. The engine is capped at up to 120 fps, while browser scheduling follows rAF. In the verified and grid-reuse reruns the readable periodic GPU census found the measured process and Xvnc on the Intel render node. It found no additional client. GPU device usage from other users or between samples can escape the census. The machine also served other work, and CPU scheduling was shared.

Times are milliseconds. The first table shows cold-profile engine frame intervals with nearest-rank p50/p95/p99/worst and counts above 50/100/250 ms. Raw CSV includes each repetition and separate browser rAF metrics.

| Stage | Native p50/p95/p99/max | Native stalls | Chromium EGL p50/p95/p99/max | Chromium stalls |
| --- | ---: | ---: | ---: | ---: |
| New game | 32/48/55/55 | 1/0/0 | 25/31/1091/1091 | 1/1/1 |
| Hold W | 31/33/33/33 | 0/0/0 | 17/26/41/41 | 0/0/0 |
| First Toader dialogue | 22/25/28/28 | 0/0/0 | 17/17/17/17 | 0/0/0 |
| First fight | 15/16/537/537 | 2/1/1 | 17/17/1703/1703 | 1/1/1 |
| Second fight | 15/16/50/50 | 0/0/0 | 17/17/168/168 | 1/1/0 |
| First fight return | 24/25/40/40 | 0/0/0 | 17/23/26/26 | 0/0/0 |
| Resume at Tărâmul Celălalt | 13/14/1151/1151 | 2/2/2 | 17/17/1616/1616 | 2/2/2 |
| First portal reentry | 12/13/357/357 | 1/1/1 | 17/21/528/528 | 2/2/1 |
| Final portal return to valley | 26/28/45/45 | 0/0/0 | 22/25/27/27 | 0/0/0 |

| Action timing | Native cold / warm | Chromium EGL cold / warm |
| --- | ---: | ---: |
| Engine start to title draw | 9688 / 3405 | 9636 / 5878 |
| First menu click to post-draw | 120 / 102 | 51 / 51 |
| Begin new game to post-draw | 66 / 58 | 1148 / 1176 |
| First fight to post-draw | 615 / 77 | 1755 / 1810 |
| Resume at Tărâmul Celălalt to post-draw | 1591 / 1124 | 2563 / 2548 |
| First reentry to post-draw | 379 / 367 | 665 / 654 |

Earlier native traces include a pre-action interval in the first-input stage frame array. The table uses the independently timed click-to-post-draw marker for that stage. Later traces start interval collection at the action marker. Browser navigation to observed title readiness was 10.04 s cold and 6.27 s warm on loopback. Startup includes the engine, asset and renderer initialization. It excludes user time spent reading the title.

### What drove the stalls

- **Portal construction.** Native reentry dispatched synchronously in 326–330 ms cold and 318–319 ms warm. Accelerated Web spent 527–531 ms cold and 517–526 ms warm in the same dispatch. Across the three verified reentries, `RegionSpace._build_trail()` used 241–243 ms of 315–319 ms of native floor construction and 387–390 ms of 493–498 ms on Web. That grid calls `can_stand()` for every sample cell and checks the collision boxes. `Valley.load_floor()` ran on the input stack. Returning to the valley took roughly 12–21 ms of synchronous dispatch because it unloaded the region and exposed the existing valley. The first regional load has additional initialization outside the grid loop. The private grid-reuse control logged three cache hits on native. Against the instrumented native baseline, synchronous reentry fell from 320–322 ms to 78–82 ms, and the worst reentry interval fell from 321–323 ms to 79–82 ms. Web also logged three hits. Dispatch fell from 505–510 ms to 118–123 ms, and worst intervals fell from 506–512 ms to 119–124 ms. The initial Beyond load still spent 243 ms native and 405 ms Web on the cache miss. The control demonstrates the contribution of the repeated rasterization while leaving the first construction and actor/scenery work to address.
- **First use and rendering.** The native first fight dispatched in 66 ms cold and 26 ms warm. Its worst interval dropped from 537 to 60 ms while the final surface and specialization compilation counters at fight entry were the same (138 and 106). Godot and Mesa populated private shader-cache files. This is consistent with cheaper work on the warmed pipeline path. Chromium Long Tasks recorded about 1.13 s for cold new game, 1.75 s for first fight and 2.55 s for the first Beyond load on the page main thread. The counters measure compilation events and do not apportion the residual wall time. EGL first-fight dispatch stayed around 35–36 ms while the post-draw delay stayed around 1.8 s after profile reuse. In-process repeats reduced it to 178–196 ms. There is substantial Web first-render work outside the game callback. Godot's Web pipeline counters are zero on Compatibility and cannot identify the share due to GL compilation, uploads or driver waits.
- **Pixel cost.** With the warm native profile, lowering the drawable from 1280×720 to 640×360 reduced walking p50 from 30.3 to 24.2 ms and repeat fight p50 from 14.5 to 8.3 ms. The same portal reentry dispatch stayed around 318–319 ms. Chromium walking p95 improved from 27.0 to 17.2 ms, while first-fight post-draw remained around 1.8 s and portal dispatch stayed near 0.5 s. Lower resolution improved steady rendering and left synchronous construction and first-use Web stalls as separate bottlenecks.
- **Voice and banks.** The native voice header initialization took about 38 ms and Chromium EGL took about 25 ms. Per recorded dialogue the largest selected-bank read was 0.1 ms, and the largest Ogg parse was 0.8 ms. Toader dialogue dispatch stayed below 5 ms in both baselines. Without voice payload reads and Ogg preparation, native Toader dispatch dropped to 0.88–1.03 ms. Dialogue frame tails stayed under 28 ms, while the first-fight interval still reached 507 ms and portal dispatch still took 319–333 ms. The same control on EGL put Toader dispatch at 1.3–2.0 ms while new game still reached 1.09 s, first fight 1.72 s and first reentry 545 ms in the engine frame intervals. Voice payload handling accounts for a small part of dialogue dispatch on this route. The Web debug export carried an 88.8 MiB PCK, including 77.5 MiB of Romanian voice banks, and a 34.5 MiB WASM binary. The local test measured loopback startup. Budget and test real-network download time separately before deciding whether to defer later-chapter banks.
- **Headed browser cadence.** One accelerated X11/ANGLE GL run switched to near-1000 ms browser rAF intervals after entering the world. That cadence persisted during steady dialogue with 2–4 ms dispatch. The first version of the probe timed defeat by wall time, so it advanced before the game had stepped through defeat at 1 Hz. Later detached-node errors were downstream of that harness failure. The harness now waits for the actual confirmation gate and stops on a failed return. EGL reproduced first-use and portal hitches with normal steady cadence. The specific Chrome or display scheduling mechanism and the player's setup remain unverified.

### Memory and scene size

Cold native process RSS rose from 258 MiB at first sample to 1781 MiB at the peak and last sample. The warm process rose from 299 to 445 MiB. Cold Chromium summed RSS rose from 1554 to 3520 MiB peak and finished at 3176 MiB, with about 241 MiB browser, 1663 MiB renderer group and 856 MiB GPU process at the last sample. Warm Chromium peaked at 3379 MiB and finished at 2964 MiB. These are process RSS observations on this host. Shared pages are counted repeatedly in the Chromium sum.

The cold final native game-static monitor was 224 MiB and engine-reported video memory was 332 MiB. The cold final EGL game-static allocation was 111 MiB. Its WASM heap capacity increased from 138 MiB at the creator to 166 MiB in the valley and 286 MiB upon the first regional load, then stayed there through the repeated returns. Chromium JS heap fluctuated with garbage collection. Resource count was 808 before the region and 817 after loading it. On both renderers, each repeated region entry ended at 8,321 live nodes and each return ended at 6,297, with zero orphans after return. Native draw calls were about 1,470 during initial valley walking, 505 in dialogue and 170–180 during measured Beyond reentries. EGL reported about 1,015, 418 and 77–82 in those same stages. These short repeats do not establish a leak or bound long-session footprint.

### Evidence

Twelve routes completed with all assertions passing, runtime logs free of errors, and final rendered captures checked at the requested dimensions. The headed X11 cadence diagnostic is excluded from the validated comparison. Use `tools/epic/perf/summarize.py` on a fresh replay to compare stage metrics. Raw captures, metrics and logs from the original runs are not bundled.
- Each complete run contains raw `engine.log`, `process.jsonl`, `frames.csv`, `summary.json` and a rendered `final.png`. Web runs also include `adapter.json` and `browser.json`. Build logs and the full archive revision are in each parent directory.

### Priorities

1. Move the synchronous floor construction out of the portal input frame. Keep the last rendered scene or a responsive loading state visible and yield at a defined budget between batches. Rasterize navigation directly from collision geometry or cache it by floor and collision state. Keep them independent of visual scene lifetime and invalidate on any geometry or actor-blocker change. Load immutable resources ahead on desktop, then attach nodes on the main thread. Retain the current save validation, rollback on write failure, paired portal anchors and event-dependent actor state. Recheck all portal directions and an invalid-write retry through the existing campaign tests. For the first iteration, require the three warm reentries to complete without >100 ms engine intervals and track the >50 ms count, with parity checks on the route and save.
2. Stage the initial valley build and first encounter preparation. Split scene instantiation, first render and first interactive frame into named markers. Use native pipeline monitors with a cold profile and prewarm or bake the pipelines shown by the first rendered use, where supported. Compare the first and repeated bridge encounter under the same settings. Avoid keeping every regional scene resident without a measured memory budget.
3. Profile valley rendering across the player route. Compare steady GPU/CPU frame time with a reduced resolution and use visible-cell batching or LOD on the large draw-call sets if the profiler confirms submission cost. On Web, reproduce any browser cadence issue separately from synchronous event work before changing shaders or audio. Leave the voice bank format intact until a representative stage attributes a stall to it. Scope a bounded decoded-clip cache to a demonstrated dialogue cost.
4. Qualify an actual Apple Silicon Mac with the same cold/warm, voice and portal route. Verify the supported renderer, Retina drawable, frame cap, pointer capture, audio and old saves. This Linux run used one hero class, in-engine viewport events and an accelerated browser export on one Intel system. OS input-to-photon timing and real Mac play remain open. If Intel is in the support matrix, test a representative Intel Mac as well. Use PSS or equivalent footprint with a longer loop before deciding whether allocator growth represents retention.

### Official sources and applicability

- Godot's script profiler separates frame, physics and idle measurements and reports inclusive and self time. The manual timing probe follows its microsecond tick recommendation. The Performance reference defines resource, node, draw and memory counters, including debug-only values and update lag. Use the Visual Profiler for CPU render submission and GPU time, and the Video RAM panel for a per-resource breakdown. The native pixel-cost control follows Godot's large/small window diagnostic. [Profiler](https://docs.godotengine.org/en/4.5/tutorials/scripting/debug/the_profiler.html) · [Performance monitors](https://docs.godotengine.org/en/4.5/classes/class_performance.html) · [Debugger panel](https://docs.godotengine.org/en/4.5/tutorials/scripting/debug/debugger_panel.html) · [GPU optimization](https://docs.godotengine.org/en/4.5/tutorials/performance/gpu_optimization.html)
- A normal resource load can block its caller, and retrieving a threaded load before completion can still block. The active tree requires main-thread operations. For the procedural floor builder, prepare data or prebuilt scenes outside the input frame and budget the node attachment. The single-threaded Web preset needs a frame-budgeted path of its own. [Background loading](https://docs.godotengine.org/en/4.5/tutorials/io/background_loading.html) · [Thread-safe APIs](https://docs.godotengine.org/en/4.5/tutorials/performance/thread_safe_apis.html) · [Web export](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html)
- Forward+ uses RenderingDevice. Godot's Web export uses WebGL 2 Compatibility. Forward+ pipeline compilation counters are cumulative, and shader baking cannot cover Web Compatibility. Judge warming on the actual driver and first-use path for each target. [Renderer overview](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html) · [Pipeline compilation](https://docs.godotengine.org/en/4.5/tutorials/performance/pipeline_compilations.html)

### Desktop-first decision

Keep Godot and qualify native macOS. Godot's official templates export Universal 2 for Intel and Apple Silicon. The published simple-export baseline is macOS 13 with Metal 3 for Forward+/Mobile via Metal, macOS 10.15 for their Vulkan path and macOS 10.13 for Compatibility. Use the project's actual Mac preset minimum and require Metal, signing, notarization and on-device testing for the release target. [Godot macOS export](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_macos.html) · [Godot system requirements](https://docs.godotengine.org/en/4.5/about/system_requirements.html)

Unity 6.0 supports an Intel and Apple Silicon desktop player on macOS 11+, with a Metal-capable GPU and Xcode for IL2CPP development. That support still leaves Arena's GDScript campaign, procedural terrain, UI, combat, voice/saves and Godot-specific rendering to port and requalify. It supplies no measurements for these floor builds or render tails. [Unity 6.0 system requirements](https://docs.unity.com/en-us/engine/6000.0/manual/get-started/install-and-upgrade/getting-started-installing-unity/system-requirements)

Epic's macOS requirements list Sonoma 14.5 and Xcode 26.0 minima for the current toolchain shown, with Lumen and Nanite support varying by Mac GPU. Treat a future Unreal evaluation as a new engine port with a narrower documented development baseline. Revisit migration only if the instrumented Godot builds still miss the agreed Mac budget after the synchronous build and rendering work, and a matched prototype demonstrates a benefit large enough to pay for save, quest, narration and visual parity. [Unreal Engine macOS requirements](https://dev.epicgames.com/documentation/en-us/unreal-engine/macos-development-requirements-for-unreal-engine)
