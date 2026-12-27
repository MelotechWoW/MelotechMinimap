# Developing Melotech Minimap

Run `lua5.1 .tools/tests.lua` from the repository root. Keep the TOC version and changelog aligned. Test changed behavior and include restoration on disable, combat deferral and input non-interference. Prefer Blizzard labels, formatters and updates. Keep Options native. Avoid hooks, global overrides and per-frame polling.

Copy the files listed in .tools/runtime.txt to Interface/AddOns/MelotechMinimap on Forever. Check their hashes. Verify the icon, Options, disabled and enabled reloads, button menus, Edit Mode dragging, mail tooltip, coordinates, combat and restoration in game. Check gamepad A and Back with bags open and watch for taint and Lua errors. Simulations cannot verify native routing, rendering or client performance.
