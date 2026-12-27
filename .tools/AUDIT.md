# Melotech Minimap UI audit

2026-12-26 · Forever 1.60.1.71619 · local development tree based on 8c11947
Comparison of 0.4.2 and 0.5.0. Neither snapshot is a release.

## Behavior and ownership

| Surface | Client responsibility | Addon work and remaining gap |
| --- | --- | --- |
| Square map, zoom, difficulty | Rendering, POIs, zoom actions and difficulty state | Fit the original map and controls into the square viewport. Store geometry, mask and appearance for cleanup. No global shape replacement. Other addons may still assume a circle. |
| Coordinates | Content, visibility and updates | Anchor an existing label to the footer if present. No speed checks, player position queries, movement listeners or polling. No label when the client supplies none. |
| Zone and clock | Native FontStrings, clock behavior, zone tooltip | Prefer MinimapZoneText and TimeManagerClockTicker where safely movable. Keep the zone button and clock target. Missing or incompatible labels use zone events or one minute-aligned timer. Recheck when TimeManager loads. Styling and saved clock color are local. |
| Balance | GetMoney, PLAYER_MONEY and C_CurrencyInfo.GetCoinTextureString | The panel needs a balance outside the bags. Combine events before the next frame. Reflow only when line count or stacking changes. Fall back to coin markup when the formatter is unavailable. Native formatting may vary by locale or omit zero denominations. |
| Mail | Unread state, update event and native tooltip formatter | Preserve the original indicator parent and mute its duplicated artwork and mouse target. Use a separate slot for the wax seal, animation toggle and simulated mail. Prefer the native tooltip update function, then the sender formatter. No inbox scan. |
| Calendar, tracking and day/night | Native buttons, clicks, menus, tooltips and cycle state | Separate textures omit hover borders. The day/night event selects the approved art. Hide only the tracking tooltip during its own menu. Defer one frame for menu assignment. Stop observing menus on disable. The stock addon compartment remains hidden to preserve this header design. |
| Options and previews | Native checkbox, sliders, buttons, color picker, gamepad routing | Saved account preferences and position only. Six-second timers expire preview art without changing mail or game time. No bindings, click simulation or focus management. |
| Edit Mode and combat | Mode notifications, combat state and lockdown | One mouse mover keeps the rows and map together. Defer unsafe layout operations to combat exit. No unconditional reattachment after combat. Edit Mode notifications retain the current mode while disabled. |
| Lifecycle | Frame events, native animation and timers | Stop timers and mail glow, release menu callbacks, restore still-owned geometry and labels. Reuse hidden frames on re-enable. Guard delayed work and defer restoration during lockdown. No OnUpdate, hooks, slash commands or global API overrides. |

## Host measurements

Run `lua5.1 .tools/tests.lua` at the repository root. Set `MM_BENCH=1` for the optional simulation. The baseline used the same counters injected in memory before editing. The candidate uses the mock client with native labels and a native formatter. API availability and formatting therefore differ. Compare event and layout counts first.

| Workload | Samples | Attach calls before / after | Balance writes before / after | CPU ms before / after | Allocated KiB before / after |
| --- | ---: | ---: | ---: | ---: | ---: |
| Empty queue | 1000 | 0 / 0 | 0 / 0 | <1 / <1 | 31.3 / 31.3 |
| Move and stop | 1000 | 0 / 0 | 0 / 0 | 3 / 3 | 0 / 0 |
| Money with stable row dimensions | 1000 | 1000 / 0 | 2000 / 1000 | 27 / 4 | 4110.7 / 319.6 |
| Ten money and zone pairs per flush | 100 | 100 / 0 | 1100 / 100 | 8 / 5 | 535.5 / 30.8 |
| Combat enter and leave | 500 | 500 / 0 | 500 / 0 | 13 / 2 | 1961.0 / 15.6 |
| Disabled money updates | 1000 | 0 / 0 | 0 / 0 | 2 / 2 | 31.3 / 31.3 |

One timed run per build using Lua 5.1 os.clock and GC memory deltas with collection stopped during each workload. Includes mocks, dispatch, queues and counter overhead. Allocations are transient and retained combined. Instrumentation overhead was not isolated. Zero measured elapsed time is below clock resolution. These numbers do not measure WoW rendering or input latency.

## Verification and limits

Automated cases cover saved false, invalid settings, missing APIs, client-owned text updates, multiple toggles, layout failure recovery, combat deferral, money bursts, previews, mail, Edit Mode, tooltip ownership and input access traps. No failed assertions in the passing run. Package input uses the explicit runtime inventory. Audit notes and tests stay out of the install.

Pending client comparison against unmodified UI on the same hardware: native text availability, coordinates, zone changes, clock rollover and clicks, mail arrival, hover, tracking menus, addon compatibility, Edit Mode, gamepad A and Back, combat and boss transitions, disable twice, reload in each state, taint and protected actions. Check hidden UI and native-only baselines. Live CPU, allocations, frame time, median and p95 latency, missed inputs and client errors remain unknown. Verify a release archive and clean installation separately before publication.
