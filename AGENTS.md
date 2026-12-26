# Developing Melotech Minimap

Run `lua5.1 .tools/tests.lua` from the repository root. Test changed behavior, keep the TOC version and changelog aligned and gate features on ns.IsEnabled(). Keep Options available when disabled. Leave navigation and bindings to WoW.

Copy MelotechMinimap.toc, MelotechMinimap.lua, MelotechSmall.tga, LICENSE and BRANDING.md into Interface/AddOns/MelotechMinimap on Forever and verify their hashes. Enable at character selection. Check the icon and Options page, toggle Enabled and reload in both states. Verify gamepad A and Back, focus with bags open, combat transitions and Lua errors in game. This build has no interactive map controls, selection lists, timers or bindings to restore.
