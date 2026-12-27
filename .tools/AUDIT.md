# 1.0.0 candidate follow-up

2026-12-27 | Forever interface 16001 | Uncommitted fixes over 61ed84f | Release on hold

The independent review covered the earlier candidate below. This follow-up is a local retest. The new mask regression failed on the original implementation at refresh before the fix. The updated Lua 5.1 suite passed on source and on a clean extraction of the candidate ZIP. All 12 extracted runtime files matched the source. Tests and audit records stay outside the archive.

- Apply the square mask once per enabled session. External masks survive refresh and disable when the client exposes the mask getter. Normal disable restores the original. Without a getter the previous texture cannot be identified, so the stock fallback is used. Verify actual client behavior.
- Calendar reparenting now releases hidden art and preserves independent points. Cleanup removes dependencies on retired frames, including nested coordinate text. External coordinate points, newer zone font sizes and colors and zoom anchor changes survived the simulated cases. Label comparisons use client readback. No new update loops, input handlers or saved settings.
- Tested distinct bags, Options and unrelated frame owners with selection and A/Back bindings. Focus transfers between queuing money updates and flushing them. Mode changes and disable/re-enable preserve the active state. Deliberate focus theft, foreign reads, overwrites and clears trigger the guards. The expected-owner assertions also catch altered final state. The existing injected layout failure, original balance threshold, 5,334 geometry pairs and newer anchor cases passed.
- Host simulation repeated the workload below with the same batch sizes. Idle, move, money, burst, combat and disabled elapsed times were below 1, 3, 5, 4, 1 and 2 ms respectively. Allocation deltas and write counts matched the prior candidate, including zero reattachments. Single-run host timings do not measure in-game rendering.
- Remaining client checks include clock rollover, native A/Back through Options and bags, repeated disable and restoration, taint, protected actions, boss combat and live performance against the stock UI. No live client results inferred from mocks.
- Pending publication checks include accepted commit and matching branch CI, final archive and checksum, conflicts and authorization. For an enrolled project verify the saved public source URL signed out and separately verify automatic packaging is limited to tags. Neither dashboard setting is confirmed here.

---

# 1.0.0 release candidate audit

2026-12-27 | Forever interface 16001 | Working tree over 61ed84f | Standalone Lua 5.1 simulation

**Hold release.** An independent review and the local audit both reproduced mask ownership loss. The normal suite passes. The additional failures below used in-memory extensions to the same fixture and are not yet permanent regression tests. No runtime changes in this audit.

## Findings and retest criteria

1. High. Native.lua lines 268–273 and 302–306. Start with round, enable, replace the mask with another owner's mask, refresh and disable. Actual result is round. The refresh writes the square mask unconditionally and resets the applied value. Check ownership before every subsequent write and preserve the newer mask through repeated refresh and disable. Test both the changed and unchanged paths, including when the getter is unavailable.
2. High. Native.lua lines 59, 79–93, 110–161 and 312–327. Reparent the calendar and give it an independent point. Refresh leaves the native button at zero alpha. Reparent without replacing its point and disable leaves the anchor on the retired header. Reparent and reanchor the coordinate container and disable leaves its nested text on the retired footer. Stop styling controls after ownership loss and remove only dependencies on retired regions. Check the new owner, independent anchors, alpha, glyph visibility and nested text separately. Actual client rendering after reparenting is unverified.
3. Medium. Native.lua lines 150–161 and 166–179. Move coordinates to an independent anchor without changing parent, then refresh. The new point is lost. Change zone font size to 18 or supply a new tint before disabling. Detach unconditionally restores the initial style. Confirmed with stateful font and color mocks. Compare individual properties with last-applied values before writing or restoring. The unchanged path and newer zoom anchors already pass.
4. Medium. .tools/tests.lua lines 369–379. Bags, Options and Other are assertion labels only. Model distinct focus and binding owners, transfer ownership mid-action, refresh concurrently, cancel and drain pending work. Assert intermediate and final state. Keep deliberate negative cases for idle focus theft, foreign binding reads and writes, and skipped cleanup. Independent review also identified this gap.
5. Client check. View.lua lines 152–190 and 296 onward. A synthetic change to a 90-unit native time string exceeded the existing column without a new layout. This does not establish actual clipping. Check a one-to-two-digit hour rollover and localized meridiem at narrow widths before deciding whether layout changes are needed.

## Native behavior and coverage

WoW supplies coordinates, zone, time, money, mail, day/night and native menus. The addon arranges controls, renders the three denominations, provides a styled mail indicator and uses native Options. No movement listener, per-frame polling, input overrides or secure layout hooks found. Fallback labels use zone events and a minute timer when full native time is unavailable. Money bursts share a zero-delay timer. Layout and tracking tooltip checks defer until client updates settle. Six-second previews have cancellation guards. Edit Mode callbacks persist while disabled and gate scheduling on Enabled. Native frame fields and optional label availability remain client dependencies.

The normal suite passed on source and extracted runtime. Coverage includes both saved Enabled states, repeated toggles, invalid settings, 5,334 width/font pairs with synthetic metrics, stacking thresholds, newer zoom anchors, coordinate corners, all header styles, mail, previews, Edit Mode, combat deferral and injected layout failure. The 0.5.4 geometry and zoom findings have passing regressions. Additional probes passed missing class data, hidden root money handling, combat disable/re-enable, Edit Mode exit across combat and UI mode changes. Injected focus theft, binding reads/writes and omitted detach each triggered failures as expected. This is simulated input evidence only.

## Host benchmark

One run of the optional MM_BENCH=1 suite. Lua os.clock batch times and allocation deltas with collection paused include mock dispatch, queues and counters. Overhead was not isolated. Comparison uses the earlier recorded 0.5.4 workload, not a matched live baseline. The candidate runtime Lua and artwork match 0.6.5. All batches had zero attach calls.

| Workload | Count | 0.5.4 ms | Candidate ms | Candidate KiB | Balance writes |
| --- | ---: | ---: | ---: | ---: | ---: |
| Empty flush | 1000 | <1 | <1 | 31.3 | 0 |
| Movement pairs | 1000 | 3 | 4 | 0 | 0 |
| Money | 1000 | 5 | 4 | 384.1 | 1000 |
| Ten money and zone pairs per flush | 100 | 4 | 4 | 38.1 | 100 |
| Combat transitions | 500 | 2 | 2 | 15.6 | 0 |
| Disabled updates | 1000 | 2 | 2 | 31.3 | 0 |

No unexpected balance writes or reattachments. Sub-millisecond results are below timer resolution. Single-run differences cannot establish performance improvements. Live frame time, CPU, retained memory, input misses, median and p95 latency are unknown.

## Packaging and remaining checks

Manifest, release notes and changelog agree on 1.0.0. The local ZIP extracted to a clean directory with exactly 12 expected files matching the deployed hashes. Tests ran against that extraction using the external harness. No development files shipped. The inventory includes licensing, branding and all five textures. Local test command matches validation-only CI. Packaging metadata excludes development files. The prior review lacked candidate-specific evidence, now recorded here.

Before acceptance, resolve findings and rerun probes. Compare stock UI and enabled addon on the same client and hardware. Check clean startup, upgrades, menus, clock rollover, native coordinate updates, actual mail, repeated restoration, hidden UI, bags and Options with physical A/Back, input mode switches, boss combat, Lua errors, taint and blocked actions. Record live performance separately. The extracted build has not been run in WoW. Verify final accepted commit, CI, package, tag and draft conflicts and distribution configuration before publication.

---

# 0.5.4 feature freeze audit

2026-12-27 · Forever 1.60.1.71619 · Interface 16001 · working tree based on 47a5f13 (0.5.2)

**Decision: hold 1.0.0.** The normal suite and standalone package passed. Additional host probes identified two defects to fix before the release candidate. No runtime edits were made in this audit.

## Findings

1. **Balance can overflow.** View.lua, UpdateBalance and ArrangeStats (lines 173–180 and 224–234). The stacking test budgets the measured clock width plus 80. Layout actually reserves the larger of 32% of the row or clock width plus 18, then deducts 60 more. At panel width 274 and font size 14 the fixture needs 126 units but gets 123.6. The simulated text height is 28 and the row height is 24. A sweep of all 381 integer widths and 14 font sizes found 350 of 5,334 cases where the single-line text exceeded the assigned width. This is a geometry test using synthetic font metrics, not a frequency estimate for players. Use a shared calculation of actual available width for both decisions and test the threshold on either side and after a balance change.
2. **Restoration can discard a newer anchor.** Native.lua, Detach (lines 294–310). Changing a button's point while retaining the same relative frame, then disabling, loses the newer position. The check only compares the relative object. A position relative to an addon frame also needs a safe destination when the frame is hidden. Track the full applied anchor set and distinguish an external position on the live map from a reference to a retiring header. Review similar checks in releaseLabel and restoreCoordinates. Test unchanged, externally edited and reparented controls.
3. **Conditional hidden-state risk.** Panel.lua, live and PLAYER_MONEY. Directly hiding the enabled root, changing the balance, then showing it without a refresh leaves the old number. Normal disable and re-enable performs a layout and passes. No standard client interaction reproducing a direct root hide has been established. Hiding a parent is different from hiding the root. Check actual UI hide/show before adding listeners.

## Checks and scope

- Source, installed runtime and offline ZIP matched all 11 files by SHA-256, including the four declared TGA assets, LICENSE and BRANDING.md. ZIP SHA-256 was 26F0985FCFCA919EB12E45ABE44D7D55EF80F01CF92ADE95FCCA0B3CD1C69250. This identifies only the local audit archive. Its independently extracted code passed the suite using an external test harness. No shipping test files, local paths, developer tools or instrumentation were found. No tag, upload or release.
- Account settings, malformed and saved values, all four corners, nested and direct labels, absent coordinates, native and fallback clocks, restored text and geometry, Edit Mode, previews, animated mail, combat deferral, error recovery and negative input fixtures passed. The coordinate slider changes placement and alignment only. WoW owns coordinate text and visibility. No custom player movement, map queries, speed checks, polling, global input bindings or hooks were found.
- Since the previous audit, balance styling uses GetMoney, localized large numbers and three native coin atlases because a single formatted string did not match the required denomination colors and spacing. The native clock remains preferred when it matches the full game time. Otherwise a one-minute timer updates the styled clock. Preview timers are limited to six seconds. Deferred money updates combine bursts. Edit Mode callbacks retain mode state across disable. The two menu callbacks unregister on disable. Layout changes made in combat wait for combat exit.
- Standard tests passed on the candidate and extracted build. Extra checks used temporary in-memory copies of the test harness. A 100-cycle toggle run completed without assertion or input-guard failure. Additional measurements follow below. The historical 0.5.0 record describes its own implementation only.

## Performance

Five Lua 5.1 runs each on 0.5.2 from Git and 0.5.4 from the working tree with MM_BENCH=1. Median total CPU milliseconds per batch using os.clock and approximate allocation deltas with GC paused. Includes instrumentation and mock dispatch. No correction for overhead. Sub-millisecond readings are below useful resolution.

| Workload | Batch | 0.5.2 ms | 0.5.4 ms | KiB both | Attach calls both | Balance writes both |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Empty queue | 1000 | <1 | <1 | 31.3 | 0 | 0 |
| Movement pairs | 1000 | 3 | 3 | 0 | 0 | 0 |
| Money changes | 1000 | 5 | 5 | 384.1 | 0 | 1000 |
| Ten money and zone pairs per flush | 100 | 3 | 4 | 38.1 | 0 | 100 |
| Combat transitions | 500 | 2 | 2 | 15.6 | 0 | 0 |
| Disabled updates | 1000 | 2 | 2 | 31.3 | 0 | 0 |

The burst ranges overlap (3–4 ms versus 4 ms). No extra writes, attachments or measured allocation growth explain the one-tick median difference. Measurements cover the mock workload only.

## Still open

Compare unmodified and enabled WoW on the same client and hardware. Check coordinate padding in all corners and native restoration, long balances, clock rollover and clicks, real mail, tracking, Edit Mode, gamepad navigation and Back, competing addons, boss transitions and protected-action errors. Physical input, live CPU, frame time, allocations, missed actions, median and p95 latency are unmeasured. No live profiler was installed. Clean extraction is not a client clean-install test. CI, release notes, final archive validation, any enrolled packaging configuration and release approval remain separate.

## Additional host probe output

- After 100 cycles with previews and queued money, extra mock objects 0 active event count delta 0
- External zoom anchor relative to the live minimap survived disable false
- Single-row width overruns 350 of which taller than row 303
- Minimap lifecycle, geometry, readouts, Edit Mode, combat, recovery and input checks passed

---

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
