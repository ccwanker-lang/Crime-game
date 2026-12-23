# CLAUDE.md

**Start elke sessie met HANDOFF.md, DESIGN.md en CHANGELOG.md lezen.**

**Read DESIGN.md before every milestone.** It is the source of truth for the whole game.

## Working with the user
- The user is new to Godot/GDScript and writes in Dutch: explain each step briefly in Dutch and give
  exact editor clicks (menu > option). Do as much as possible in code / .tscn / .tres files.
- Work in small, testable steps. After each step: how to test solo, with 2 local instances
  (Debug > Customize Run Instances), and over LAN. Wait for feedback unless told "ga door".
- Commit after each working step.
- FIXED RULE (progress docs): after EVERY finished point update DESIGN.md (Roadmap status line + a Decisions entry
  for every choice made) and add a CHANGELOG.md line, in the same commit. "ga verder volgens de Roadmap" in a new
  session = read the Roadmap and continue with the first point that is not done, in the order it gives.
- Work autonomously: test yourself, commit per point, ask no questions (choose, and write the choice + why in
  DESIGN.md Decisions).
- FIXED RULE (test scenarios): every time you ask the user to test something, first make a scenario for it in
  `scripts/debug/scenarios.gd` (`Scenarios.LIST` + a `match` branch in `run`) and give them its name (F9 in the game,
  or `--scenario=<name>`). Never ask the user to test something for which they would first have to collect or make
  items, money, time of day, a place or NPCs themselves. Check every new scenario with
  `-- --scenario=<name> --scenario-quit --port=7790 --name=Tester` (headless; prints a `[ScenarioCheck]` line).
- FIXED RULE (every scenario complete, user 2026-12-23; sessions A and B): each new scenario gets a full row in
  `Scenarios.LIST`: `[id, group, title, what to test, changed, details]`: a group from `Scenarios.GROUPS` (level 1-4 by
  rank, or combat / world / vehicles / story / debug), a SHORT DUTCH title (max 45 characters), ONE Dutch line saying
  what to test (max 110), the date it last changed (`"2026-12-23"`; again that day: `"2026-12-23b"`) and English
  details. When you change something a scenario tests, raise its date: it comes back in "Nieuw om te testen" in the F9
  menu. Check: `--selftest --only=scenario_menu`.

## Never disturb the user (HARD RULE, user 2026-12-23; replaces every older "leave the game open" habit)
The user often plays another game (e.g. CS2) while we work. Test and tool runs must NEVER disturb them:
1. Before EVERY run that opens a window (screenshots, `--map-review`, FPS / perf, scenarios with an image): check
   with `tasklist` whether a game runs (`cs2.exe`, any other process that is fullscreen / in the foreground, and the
   user's own game instance). If something runs: open NO window. Run only `--headless` checks and put the render
   runs in a queue in A.md / B.md ("wacht op vrije pc"). Check again every 10 minutes; run them only when no game
   runs any more. `python tools/bg_godot.py ...` does this check itself (exit code 3 = "busy, queued").
2. Even when no game runs: start render runs with an `override.cfg` holding `display/window/size/mode = 1`
   (minimized) and `display/window/size/no_focus = true`, and start the process with `start /min`, so it never
   gets the foreground focus. `tools/bg_godot.py` does all of this (writes + removes the override.cfg, adds `--bg`
   -> `BackgroundRun` autoload: NO_FOCUS flag, master bus muted). Always launch Godot through it, never directly.
3. Every run with `--audio-driver Dummy` (bg_godot.py adds it; also for headless runs and netcheck).
4. Never open or close the user's own game (no "open it so you can look"). To have the user test something: give
   the F9 scenario name; they start it themselves.
5. Keep CPU / GPU use reasonable: never several heavy renders at once; one FPS measurement after the other.
Check of the rule: `python tools/focus_watch.py python tools/bg_godot.py ...` prints whether the foreground window
ever changed.

## Performance rules (HARD RULE, user 2026-11-24)
The game must run smoothly on an average / weaker PC too, not only on the user's RTX 5060 Ti.
- Target: at least 60 FPS on "medium" on a mid-range PC (GTX 1660 / RX 6600, 16 GB RAM), playable (30+ FPS) on "low"
  on a laptop with integrated graphics. On the user's PC: never below 90 FPS on "high".
- Measure after EVERY point with fps_docks, fps_city, fps_army and fps_busy (many NPCs + traffic at once). Below the
  target: optimise first, then continue. Measurements go in CHANGELOG.md (session B: in NOTES_feature-b.md, A copies).
- Quality levels low / medium / high / ultra: everything heavy (shadows, SSAO, fog, reflections, grass density, NPC
  and traffic count, view distance, interior detail) scales with it. Default: picked automatically from the
  hardware on first start.
- Techniques: LOD + visibility ranges on everything, interiors only when near/inside, MultiMesh for repeated props,
  shared materials/textures (atlas), occlusion culling in the city, NPC streaming (point 87), few real lights with
  shadows (emissive where possible).
- Load time (host) at most ~20 s, no memory leaks in long sessions.
- Simulate a weak PC with "low" + a limited measurement (e.g. render scale 0.5 or the compatibility renderer) and note
  the result. Rather a bit less detail than a game that stutters.

## Parallel sessions (from 2026-11-13)
- Session A = main in `C:\Users\alexc\game`; session B = branch `feature-b` in the worktree `C:\Users\alexc\game-b`.
- Split: A does Roadmap points 34-42, the map (world.tscn, gen_world.py), DESIGN.md and CHANGELOG.md. B does ranks + XP
  (Progression), never touches the map or DESIGN.md/CHANGELOG.md, tests on port 7778 (A uses 7777/7790-7795).
- Coordination in `C:\Users\alexc\game-coord\`: A writes ONLY in A.md, B ONLY in B.md. A.md holds what A works on,
  which files it touches, and every change B must know (renamed functions, changed signals, new player_data/save
  fields, HUD changes). Read the other side's file before every new point and after every commit; answer there.
- Check B's commits now and then: `git log main..feature-b --oneline` (the worktrees share the repo).
- Never touch files the other session lists as "busy"; write what you need in your own .md instead.
- Merging: when B.md says feature-b is done and rebased on main, A merges it into main, copies
  NOTES_feature-b.md into DESIGN.md (Roadmap + Decisions) and CHANGELOG.md, and runs the full self-test + netcheck.

## Conventions
- Godot 4.6 (standard, not .NET), GDScript with static typing, Forward+, Jolt physics.
- Code, comments, UI and NPC text in English. Files in snake_case; a scene's script sits next to it.
- Autoloads: Net, GameState, SaveManager, ItemDB (in `autoload/`). Items are ItemData `.tres` in `data/items/`.
- Networking: ENet, port 7777, max 4 players, HOST AUTHORITATIVE. Clients send requests via RPC,
  host validates and applies; state syncs via MultiplayerSpawner/MultiplayerSynchronizer.
  Singleplayer = host without clients.
- Greybox geometry uses `GreyboxBlock` (box mesh + collision, editable size/color in the Inspector).

## Headless checks
Godot console exe:
`C:\Users\alexc\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.6.3-stable_win64_console.exe`
- Import / script check: `--headless --path . --import`
- Auto host/join for tests: `--headless --path . -- --host --name=A` / `-- --join=127.0.0.1 --name=B`
- Visual check (needs a window, not headless):
  `--path . --position 4000,40 --resolution 1600x900 -- --screenshot --port=7790` (off-screen, own port so it never
  disturbs the user's open game on 7777) hosts, takes PNGs from fixed
  camera spots (`scripts/debug/screenshot_tour.gd`, list SHOTS) into `screenshots/` (git-ignored) and quits.
  Look at them with the Read tool after map/visual changes.
- Optional `--shots=02,05` limits the tour to those shots. The tour also prints FPS + draw calls.
  `--npcs=N` changes the pedestrian count; `--env:ssil_enabled=false` overrides an Environment property.
- Houses: `Building.upper_floors` (slabs + stacked open-step stairwell along the left wall + railing) and
  `furnish` ("home"/"storage", `furnish_from_floor`) instance furniture from `prefabs/interiors/` + a ceiling light per
  floor; the zone behind the front door stays free. Hand-furnished buildings (starter room, store, hospital, gun shop)
  keep `upper_floors` off (the stairwell would cut through their furniture).
- Map self-test (headless): `--headless --path . -- --selftest --port=7791` (`scripts/debug/self_test.gd`):
  lamps on poles, walk + navmesh through every door, debug labels hidden, pedestrians stay off the
  road (except zebras) and keep moving, player jump/speed/crouch, combat (ammo, reload, damage, death,
  loot bag, respawn), stairs (walker up/down every flight + NPC navmesh to every top floor). Run it after
  map/door/NPC/player/combat changes; it prints PASS/FAIL. `--only=stairs,traffic` runs just those checks
  (names = `CHECKS` in self_test.gd). The door/player checks use `player.tscn` with `auto_walk`. A SCRIPT ERROR during a
  check counts as a FAIL ("check 'x': n SCRIPT ERROR(s)", `ScriptErrorCounter` = a Logger via `OS.add_logger`).
- Network check: `python tools/netcheck.py [port]` runs both sides and kills both process trees afterwards
  (a shell `timeout` only kills the console wrapper: the real Godot keeps the port). Manual form (headless):
  `-- --host --port=7792 --netcheck --name=Host`, then 4 s later
  `-- --join=127.0.0.1 --port=7792 --netcheck --name=B`: the client shoots the host dead, takes the loot bag,
  sees the respawn, then walks crouched 5 m; both print what they see. The host runs ~40 s: wait for it to
  quit before starting another run on the same port. Clients don't bake the navmesh (host-only AI). Under heavy CPU load
  (e.g. the user's game open) the client can load too late for the host's 40 s window: rerun before debugging.
- Viewmodel check (window): `-- --vmpreview --port=7790 [--reload=0.5] [--fire] [--model=1]` saves
  `screenshots/vm_view.png` (player view) + `vm_side.png` (side view) of the first-person arms + weapon.
  `--script res://scripts/debug/model_preview.gd -- --scene=res://... --size=0.3` renders any scene (no autoloads).

- Art style (point 27, DESIGN "Art direction"): stylized low-poly. Palette `assets/palette/palette.png` + `Palette`
  (`gen_palette.py`); stylized materials (same names) in `prefabs/materials/stylized/` (`gen_materials.py`, shaders
  `stylized.gdshader` / `stylized_window.gdshader`); `ArtStyle.stylized` switches generator geometry (ProcTree,
  GrassField, Hedge, Building trim), `ArtStyle.restyle(root)` swaps materials by name. New: `ProcShrub`,
  `ProcBackdrop` (hills/tree rows around an area), `MeshBuilder.blob`, ProcGun `PISTOL` (`prefabs/weapons/
  pistol_stylized.tscn`). Art test: `scenes/art_test/style_compare.tscn`, `--style-shots [--shots=street,...]` saves
  `screenshots/style_<spot>.png`. Rolled out (27c): `prefabs/materials/` IS the stylized set, `ArtStyle.stylized` is
  on, imported Poly Haven models get painted textures (`tools/generators/gen_painted_textures.py` -> `assets/painted/`,
  swapped by `ArtStyle.restyle`); building tints via `palette_tint.ptint`. HUD (27d): theme `assets/ui/game_theme.tres`
  (Fredoka font), `HudIcon.make(kind, color, px)`, F1 help panel. `-- --scenario=<id> --scenario-quit --scenario-shot
  [--help] --port=7790` (window) saves `screenshots/scenario_<id>.png`.
- Admin mode (host only, `OS.is_debug_build()`, never in a release export; `Player.admin_allowed`): F10 noclip fly
  (`admin_noclip`, collision off, Space/Ctrl up/down, Shift x3), F11 god mode (`admin_god`: `host_damage` ignored, no
  ammo used in PlayerCombat), F12 `Wanted.clear` + every officer `on_arrested` (backs off). HUD `set_admin(text)` =
  red label top centre; keys in the F1 help. Self-test check `admin`. Debug keys in use: F1 F3 F4 F6 F7 F9 F10-F12
  (F8 = session B's +XP).
- Scenarios: `Scenarios` (static, `pending`, `run(world, id)`, `restart_into(tree, id)`) + `ScenarioMenu` (F9, in World:
  search, collapsible groups, "Nieuw om te testen", tick "getest" in `user://scenario_tested.json`; pictures:
  `python tools/bg_godot.py --timeout 60 --path . res://scripts/debug/scenario_menu_shot.tscn`).
  A scenario restarts the host into a FRESH game on `user://scenario_test.json` (`SaveManager.use_scenario_save`,
  `scenario_mode`); the real save is written once before and never touched; the main menu switches back
  (`use_real_save`). Helpers: `_kit(me, cash, [[id, count]...])` (exact inventory), `_place(me, pos, look_at, dn, hours)`,
  `_at_keeper(world, me, "Building", dn, hours)`.

## Map / prefabs
- Everything visual is a reusable prefab in `res://prefabs/` (procedural @tool scripts in `scripts/procgen/`).
- `tools/generators/*.py` regenerate materials, prefabs and the test map `world.tscn`; edit the generator, not the output.
- Markers that belong to a building (PotSpot, StoreSpot, ContactSpot...) live inside its prefab; find them with
  `world.get_marker(name)`.
- Doors and other networked props: group `net_state` (`get_net_state`/`apply_net_state`), synced to late joiners.
- Navmesh: cell 0.1 m (coarser cells left corners too tight -> NPCs stuck). Physics layers: 1 world (navmesh bakes from it), 2 doors + props like loot bags (not baked), 3 npcs, 4 players (players do not collide with npcs for now). Debug-only nodes (marker
  labels): group `debug_only`, hidden in game, F3 toggles.
- NPCs: `prefabs/npc/pedestrian.tscn` (`Pedestrian`): host runs AI/physics, clients get net_pos/net_yaw/
  anim_state via MultiplayerSynchronizer; spawned by World/NPCSpawner. Road tiles carve the asphalt (minus
  zebras) out of the navmesh with NavigationObstacle3D. Moving meshes: no SDFGI (environment uses SSIL).
  Point 29: off-navmesh straight walks `Pedestrian._go_direct` / `straight_way_clear`; `cross_road()` (jaywalk,
  `Pedestrian.jaywalk_chance`, `crossing_road` flag), police/Crows `_chase_to`; scenario road_crossing.
- Weapons: `WeaponData` (extends ItemData) in `data/items/` (pistol.tres); visual model `prefabs/weapons/*.tscn`
  (`WeaponModel`, origin = grip, barrel -Z, markers Muzzle/Ejection/RightHand/Support/MagazineDir). Shooting lives
  in Player/Combat (`PlayerCombat`): owner predicts + plays effects, host validates, raycasts, applies damage,
  sends effects to the others. First person = `Viewmodel` (copy of the player's character, gloved, arms by
  `ViewmodelIK`, procedural recoil/reload/draw, `viewmodel.gdshader` keeps it in front of walls). Effects:
  `WeaponFX` (flash, casings, impact decal/particles/sound per surface). Sounds: `tools/generators/gen_weapon_sounds.py`.
- Weapons are inventory items (pistol, smg, ak47, shotgun, sniper; `PlayerCombat.LOADOUT` = index order, models
  `prefabs/weapons/`, AK/SMG/shotgun procedural via `ProcGun`). Number keys 1-8 = hotbar slot (`select_slot`): a
  weapon there is drawn. Spare rounds are ammo items (`WeaponData.ammo_id`: ammo_9mm/762/12g/308); only magazines
  live in PlayerCombat (`_h_mags` on the host). New player/respawn: `GameState.give_starter_kit` (pistol + 24 9mm).
  Death: `host_unload` puts loaded rounds back as items before the loot bag. Gun shop: `prefabs/buildings/gun_shop.tscn`
  (Vince, `ItemData.pack_size` = ammo per box). F6 = debug +€1000. Third person aims at the camera's centre ray.
- Ragdoll: `Ragdoll` (`scripts/npc/ragdoll.gd`, SkeletonModifier3D) builds capsule RigidBody3Ds + ConeTwist joints
  from the pose on death (every peer, world layer only), drives the bones; host sends the shot push (`_ragdoll_push`).
- NPC combat: `Pedestrian.host_damage`/`is_head_hit`; dead -> anim DEAD (ragdoll), removed after `corpse_time`, World
  `respawn_pedestrian_later` spawns a new one after `respawn_time` (60 s). `hear_gunshot` (group call per shot) -> flee.
- Item models + icons: `ItemData.get_model()` (`model_scene`, else `prefabs/items/<id>.tscn`, procedural `ProcItem`) and
  `get_icon()` (`assets/icons/<id>.png`). After adding an item or changing a model run (window)
  `--path . --position 4000,40 --resolution 256x256 --script res://scripts/debug/render_icons.gd [-- --only=id,id]`,
  then `--import`. Poly Haven models: `python tools/fetch_polyhaven.py . <id>...`.
- Inventory: host-owned in GameState.player_data (8 slots, stacks up to ItemData.max_stack; `give` returns what
  didn't fit). The owner gets cash + items via `Player.send_wallet()` (call it after every change) -> HUD bar.
- Shops: `prefabs/npc/shopkeeper.tscn` (`Shopkeeper`, a stationary Pedestrian + layer-2 body) placed in building
  prefabs by `gen_prefabs.py` (`shopkeeper(...)`, stock = item ids). E opens the HUD shop window; `request_buy`
  -> host checks distance/stock/cash/space -> `buy_result`.
- Stations (`scripts/stations/`, prefabs in `prefabs/stations/`): `Station` base = StaticBody3D on layer 2,
  host-owned `state` Dictionary stored in GameState.world["stations"][station_id], E -> `do_action(player)` on
  the host, `tick(hours)` runs on every peer in in-game hours (DayNight.hours_per_second, F7 speeds it up), host
  re-sends every 3 s + late-join snapshot. GrowPot (soil -> seed -> water -> grow -> harvest Fresh Weed),
  GrowLamp (boost), DryingRack (Fresh Weed -> Dried Weed `weed_bud`). Plant visual: `WeedPlant` (procedural,
  atlas from `tools/generators/gen_weed_atlas.py`). `Player.show_message()` = host -> owner toast.
- Selling (step 7): `PackagingTable` station (weed_bud + baggie -> weed_bag). Customers are pedestrians with
  `wants`/`offer` (synced, group `customer` + `interactable`, "€" Label3D); World `_customer_loop`/`make_customer`
  (host), E -> `Pedestrian._server_sell` rolls fair/short/run (`Pedestrian.force_outcome` for tests). The interact
  ray hits layer 3 (npcs) too; clients enable a customer's collision only for that ray.
- Phone deals (point 34): customer text = proposal; phone buttons -> `Player.phone_reply(deal, "accept"|"decline"|"counter",
  price)` -> `Pedestrian.answer_text` (`COUNTER_STEPS`, `COUNTER_PICKY`, `force_counter` for tests, deal id "#fixed" = no
  second counter). Synced `deal_ok` (green/yellow €) + `customer_name`; `accept_deal()`; E -> `Player.open_deal` (HUD
  talk window) -> `confirm_deal()` -> host `_server_sell` (refuses without `deal_ok`; calls group "progression"
  `on_sale(seller, bags, paid, outcome)`).
- Phone (step 8): `Phone` (scenes/player/phone.gd, built in code, in the HUD) + `PhoneMap`; Tab = action `phone`.
  Host -> owner texts via `Player.phone_message(contact, text, deal)` / `World.phone_all`; answers go back with
  `Player.phone_reply` -> `Pedestrian.answer_text`. Webshop: `Player.webshop_buy` (legal items only) ->
  `DeliveryBox.order` (station in the Starter Room, group `delivery_box`).
- Save (step 9): `SaveManager` (JSON with `JSON.from_native` state, so ints/Vector3 survive), autosave + on Leave/
  quit; World `capture_for_save` / `_restore_from_save`, saved player pos/health/mags applied in `_spawn_player_for`.
  Test flags disable saving; `--save=user://x.json` (own file) + `--autosave=N` for save tests. Never touch the real save.
- Health/death: host-owned `health`/`dead` on Player (HostSync). Death -> `LootBag` (`prefabs/props/loot_bag.tscn`,
  World/LootSpawner) with the cash + carried items from GameState, respawn at a free hospital spawn point.
- In .tscn files a Transform3D basis is written as ROWS (x.x, y.x, z.x, x.y, ...), not columns.
- Traffic: World/Traffic (`scripts/traffic/traffic.gd`) holds the closed `TrafficRoute`s (corners + fillet radii,
  right-hand lanes at +-1.75 m) and spawns `prefabs/vehicles/car.tscn` (`Car`, AnimatableBody3D on layer 2, mesh by
  `ProcCar`) via World/CarSpawner. Host drives (sense boxes along the route ahead, junction reservation per square
  in `Traffic.JUNCTIONS`), clients smooth net_pos/net_yaw. `--cars=N` changes the count; the self-test spawns its own.
- Placement (point 6/17/18): placeable items have `ItemData.place_scene` (+ `category` station/furniture), made by
  `tools/generators/gen_items.py` (furniture = every `prefabs/interiors/` prefab). Owner: `PlayerPlacement` (ghost, grid,
  R/wheel rotate, LMB place, hold E pick up; point 36: only while `build_mode` (B, action `build_mode`,
  `set_build_mode`, HUD `set_build_mode`)) -> `Player.request_place`/`request_pick_up` -> host re-checks with
  `Placement.check` (inside a crew-owned `Property`, on a floor, nothing in the way). World/PlacedSpawner spawns
  `GameState.world["placed"]` records (`World.host_place`/`host_remove_placed`); placed stations use station_id
  `placed/<uid>`, furniture sits in a `PlacedFurniture`. Owned properties adopt their building's furniture
  (`Property.host_adopt_furniture`). `StorageLocker` station + HUD storage window
  (point 38: `BookshelfStorage` subclass = the "bookshelf" item, gen_items `FURNITURE_STATIONS`). Tests: `World.debug_weed_corner()`.
- Trash (point 39): items `empty_box` (DeliveryBox take) / `plant_waste` (harvest), category "trash"; `TrashBin` station
  (group `trash_bins`, `host_empty`), the only `Placement.OUTDOOR` item (in front of a crew-owned building,
  `outdoor_property`, `lane_distance` LANE_MIN/MAX). World/Garbage (`Garbage.dispatch()`, 08:00) spawns
  `Traffic.spawn_garbage_truck` (`Car.garbage`, `garbage_stops`, group `garbage_trucks`). Scenario trash, check trash.
- Laundering screen (point 40): `LaunderSafe.interact()` opens `Player.open_safe` -> HUD `open_safe` (ledger,
  `LaunderSafe.ledger()`, `eta_text`, Deposit = `deposit()`); `_done` texts the player. Screenshot flag `--safe`.
- Mouse wheel (point 41): `PlayerCombat.cycle(step)` = next/previous hotbar slot (`select_slot`).
- Work effects (point 42, changed by 58): `Station.work` set in do_action -> `Player.host_work(kind, at)` -> every peer
  `_play_work` (NO body clip / kneel any more; `WORK_FX` particles at the object or else `Poof.spawn`, the can tilts).
  Placing / picking up: `World.host_poof(pos)` (all peers).
- Storage/drop (point 20): `StorageLocker.request_move(to_locker, index, count)` (count 0 = stack), HUD slot grids
  with drag (`set_drag_forwarding`); `Player.request_drop(index, count)` -> `World.spawn_loot_bag(..., dropped=true)`
  (LootBag shows the item model). Free locker at the Starter Room's `LockerSpot` (world["free_locker"]).
- Black market (point 7): `prefabs/buildings/garage.tscn` (gen_prefabs `garage_extra`), `NightGate` (NetDoor subclass,
  locked by day from the workshop side) + Shopkeeper `night_only` (Rook). "Night" = `DayNight.is_night()` (lights on).
  The screenshot tour sets 23:00 for shots whose name contains "night".
- Real estate (point 8): `Property` (`for_sale`, `price`, `description`; `host_set_owned` adopts the furniture and tells
  every peer) inside buildings; `EstateAgent` (Shopkeeper subclass, `prefabs/buildings/real_estate.tscn`) lists them in
  the shop window. South Street (z 60) holds the agent, warehouse and police; the other properties sit in
  their own neighbourhoods (point 26); gen_world `property_node(...)` adds one. Moving a property later: add its old
  spot to `World.OLD_PROPERTY_SPOTS` and bump `LAYOUT_VERSION` (`migrate_layout` carries old saves along).
- Map icons (point 35): `PhoneMap` draws owned properties (green) + `show_for_sale` pins (orange) + `focus`
  (`PhoneMap.property_spot(p)`); the estate window (`PlayerHUD._fill_estate`) embeds one with "Where?" buttons.
  Screenshot flags for `--scenario-shot`: `--help`, `--deal`, `--shop` (nearest shopkeeper), `--phone-map`.
- Sleep (point 37): World/Sleep (`Sleep`, host): `Player.request_sleep(on)` -> `Sleep.host_set` (time window, own bed =
  PlacedFurniture item "bed", not wanted); all players in bed -> `_morning()` (07:00, stations `tick(skipped)`);
  owner `sleeping` + HUD `set_sleep`. Scenario sleep, self-test check sleep.
- Laundering (point 9): player_data "cash" = dirty, "clean" = laundered (`GameState.add_cash(name, -x, legal)` pays
  from both pots, legal = clean first; `add_clean`; death drops only dirty). `LaunderSafe` station
  (`prefabs/stations/launder_safe.tscn`, `daily_max`) in `prefabs/buildings/bakery|barber|laundromat.tscn`; its
  `property()` = the building's Property (must be crew owned). HUD shows "€ dirty   clean € x".
- Police (points 10/25): `PoliceOfficer` (Pedestrian subclass, `prefabs/npc/police_officer.tscn`, Anim AIM/RUN_GUN, cap +
  pistol in the fist) spawned by `World.spawn_police`/`add_officer` at `PoliceStation` OfficerSpawn markers (`--police=N`).
  Crimes: group call `report_crime(player, pos, murder)` on "police" from PlayerCombat (every shot, every kill).
  Patrol car = `Car.police` (+ synced `siren`), `Traffic.spawn_police_car` (`--police-cars=N`). NPCs can damage players:
  `Player.host_damage(amount, attacker: Node, from)`. Default: no foot patrols, 2 patrol cars (none with --netcheck)
  with `crew_size` 2 (`Car.crew_out`, `_police_come_back`); officers have `from_car` (LEASH 60 m). Arrest:
  `PoliceOfficer.resisting(p)` (`_hostile`, `Player.host_last_shot`, weapon drawn after warning, running) else
  `_try_arrest` -> `Player.host_arrest(by)` (confiscate illegal, fine, `ReleaseSpot` marker), group call `on_arrested`.
- Wanted level (point 28): `Wanted` (`scripts/police/wanted.gd`, node World/Wanted, host logic, `Wanted.current`),
  config `WantedConfig` in `data/police/wanted.tres`. Crimes: `Wanted.report(player, kind, pos)` (kinds heard,
  kill, kill_officer, kill_rival, assault, resist; round 4: holding a gun is no crime); search phase = one timer
  `search_time[stars]` then all stars go (`Wanted.search_left(p)`); `units_per_star` = extra dispatched cars; `Wanted.clear(p, why)` on arrest/death; synced
  `Player.wanted_stars` / `wanted_seen` -> HUD stars (`PlayerHUD.set_wanted`). Officers: `_should_shoot(p)` by stars,
  group call `on_wanted_cleared`, `heavy` (SMG, `data/npc/police_heavy.tres`, spawn-synced). Cars: `Car.respond`,
  `chase`, `dispatched`, `roadblock` (`start_roadblock`/`end_roadblock`), `Traffic.nearest` / `spot_ahead`,
  `spawn_police_car(r, prog, crew, heavy)`. `Wanted.enabled = false` = no stars (selftest default, `_no_police`),
  `Wanted.dispatch` off in selftest/netcheck. Tests: `wanted.debug_set(p, stars)`; scenarios wanted_one/three/five/hide.
- Police life (point 30): `PoliceOfficer.question(npc)` / `is_busy()` / `chats`, `Pedestrian.hold_for_talk` /
  `free_for_talk` / `face`, Anim.TALK; `Car.question_in` (patrol car stops to question, `_try_question`, `_in_car`);
  World POLICE_COUNT = 2 foot officers. `PoliceOfficer.talk_time` (tests shorten it). Scenario police_life.
- Black Crows (points 11/31): `Rival` (`scripts/npc/rival.gd`, PoliceOfficer subclass, group `rivals`, `prefabs/npc/rival.tscn`,
  profiles `data/npc/rival_combat.tres` / `rival_ak.tres`), house `prefabs/buildings/crows_house.tscn` (RivalSpawn markers) in
  the turf yard. `Rival.role` YARD/STREET, `Rival.turf/on_turf/yard_point`, `memory` + `remember(p)` (shared within 25 m).
  World `_rival_loop` (fills `rival_count` 6 in the yard, sends `rival_street` 2 out at night; `--rivals=N`; 0 in
  selftest/netcheck) / `add_rival(at, ak)` / `rival_died` (respawn 60-120 s). Officer hooks: `_group`, `_head_mesh`,
  `_target_off_limits`, `_log`, `_leash_center`/`_leash_range`; synced `gun` (weapon id). `Rival.obey_daylight` (tests). Point 59: clash clock `PoliceOfficer.clash_max`/`end_clash`/`in_truce()` (truce: no NPC fights, Crows go home).
  Scenarios rivals_night, crows_turf. Round 4 (31a): `PoliceOfficer.foe` (armed NPC of the other side, `set_foe`,
  `is_enemy`, `_rally`, `_fight_foe`), group call `report_npc_crime(shooter, origin)` on "police" (officers +
  `Car.respond(null, origin, npc)`); street Crows attack officers (`Rival.spot_cop`). 31b: World `rival_night_pool`
  (20) / `rival_pool_left` / `refill_rival_pool()` at dusk, `rival_respawn`. Scenarios wanted_timer, police_vs_crows.
- Park + agora (point 46): `ParkGoer` (`scripts/npc/park_goer.gd`, `prefabs/npc/park_goer.tscn`, Pedestrian subclass,
  group `park_goers`, spawn-synced `role` DOG/SMOKER/FOOTBALL + `team`, `leaving`), `ProcDog` (local visual child),
  World `add_park_goer(at, role, team)` / `park_path()` (Markers/ParkPath) / `_park_loop` (`park_dogs`, `park_smokers`,
  Markers/ParkSmokeSpot), `Pedestrian.can_be_customer()`. `Agora` (`scripts/world/agora.gd`, @tool, node NavRegion/Agora):
  host ball sim + `_apply_ball` RPC, `kick(dir, power, by)`, `start_match(n, minutes)` / `end_match`, `football_step(p)`,
  `kicks`/`goals`/`score`. Generator: `PARK_PATHS` / `AGORA_POS` in gen_world.py (own `prng`). Scenarios park, agora.
- Own cars (point 45): `PlayerCar` (`scripts/vehicles/player_car.gd`, CharacterBody3D layer 2, arcade model, ProcCar
  visuals; driver's peer simulates -> `_drive` RPC -> host checks -> synced net_pos/net_yaw/net_speed/net_steer + `seats`
  (seat 0 drives); `host_enter(p)`/`host_exit(p)`, `request_enter/exit`, `test_drive`/`test_input` for tests, host
  `_host_hits` (people hit at speed), `honk`). `Vehicles` (node World/Vehicles, own MultiplayerSpawner, `host_spawn`,
  `nearest`, `capture`/`restore` with GameState.world["vehicles"]). `CarCatalog` (models, prices), `CarDealer`
  (Shopkeeper subclass in `prefabs/buildings/car_dealer.tscn`, `request_buy_car`, markers CarDelivery1-4), `DisplayCar`.
  Player: `vehicle`/`seat`, `enter_vehicle`/`leave_vehicle`/`_ride`/`_car_input`; actions `vehicle` (F) + `horn` (H);
  HUD `set_car`/`update_car`/`_fill_cars`. Scenarios car_dealer, driving (`--drive` shot flag); self-test check vehicles.
- Grass cover (point 61): `GrassCover` (World child, not headless): chunks round the camera, tufts where a ray hits a
  `GroundArea` (`grass` export) minus GrassField + RoadTile + PavedArea squares (`field_rects(tree, world)`, `tuft_points`).
  Self-test check grass. Point 95: gen_world `PAVED_RECTS` / `GRASS_NODES` -> holes in grass fields under roads/paving;
  check grass_roads (map-wide), scenario grass_roads.
- Border + safety net (points 56/57): gen_world `PLAY` (x -193..75, z -133..106) = the playable area; border =
  BorderHedge ring 6 m out + Backdrop trees + Bounds walls 7 m out (Quay wall at the sea); one `Ground` (+ GroundSouth).
  Host safety net: `Player.FALL_Y` (-12), `Player.safe_pos`, `_host_fall_net` (player + PlayerCar). Self-test check
  ground (hole scan, wall sweep, net). Scenario open_border.
- West side (point 47a): gen_world section "the west side" (own `wrng`, helpers `paved`/`pbox`/`fence_line`/
  `container_stack`): Main Road to x -180, Industrial Road x -114, Quay Road z 84, quay apron z 90..104, sea =
  `Sea` (water.tres) south of z 104, Bounds W/NW/Quay/WestN/WestS, `GroundWest`, `BackdropWest` (+ `skip_rects` on
  Backdrop), properties lab_warehouse / harbor_storage, traffic route 2 via the quay, junction (-114, 0).
  PhoneMap.BOUNDS/SEA. Shots 80-86 (`80_west_top`). Scenario west_side. Point 60: South Street bends at (-66, 60) down to Quay Road (T `QuayJunction` at (-114, 84)); traffic routes 3/4 = the harbour loop both ways; shots 93/94, scenario harbour_road. 47b: section "the countryside" (`frng`):
  Country Lane x -150 (T at (-150, 0)), Hollow Farm (Barn = property `barn`, Farmhouse, Silo), Field0/1; shots 87-89,
  scenario countryside. 47c: Crows' pier: `Rival.post` (&"yard"/&"harbour"), `Rival.TURF_NODES` (TurfYard /
  HarbourTurf = Node3D with meta size), `turf(tree, post)`, `yard_point(from, post)`, World `rival_harbour` (3),
  `add_rival(at, ak, post)`, `_alive_rivals(post)`, `rival_died(post)`, Markers/HarbourCrows; scenario harbour_crows,
  self-test check harbour.
- Fuel (point 48 rest): `PlayerCar.fuel` (0-1, synced, saved; `FUEL_RANGE` 3 km, `TANK_LITRES`, `FUEL_PRICE`,
  `host_use_fuel(m)`, `host_refuel()`, `litres_missing()`; empty = no throttle). `FuelPump` (`scripts/vehicles/fuel_pump.gd`,
  group `fuel_pumps`, `car_here()`, `_host_fill(peer)`), gas station QuickFuel in gen_world (FuelPump1/2, Markers/GasStation).
  Scenario gas_station, self-test check fuel. Point 96: gen_world `gas_station(tag, ...)` -> nodes GasStationCity /
  GasStationDocks / GasStationPrison (children Pump1/Pump2, Spot); scenarios gas_city/gas_docks/gas_prison; shots G0-G2.
- Cover garage (point 52): `prefabs/buildings/cover_garage.tscn` (gen_prefabs `cover_garage_extra`, node CoverGarage on
  South Street, Property "cover_garage"; gen_world `SKIP_NODES` drops the row houses it replaced). `RepairBay` station
  (`scripts/stations/repair_bay.gd`, `new_job(i)`, JOBS, item `car_parts`), `HiddenShelfDoor` (NetDoor subclass, node
  SecretShelf, marker HiddenRoomSpot). Scenario cover_garage, self-test check garage.
- Territory (point 51): `Territory` (`scripts/world/territory.gd`, node World/Territory, `Territory.current`), state in
  GameState.world["territory"] {id: inf/held/warned}, districts = `Staff.config.districts` (nearest anchor,
  `district_at`), `crew_holds(pos)`, `host_add`, `debug_set`, `send_crow(p)` -> `Rival.send_after(p)`; group hooks
  `sale_hooks.on_sale(seller, npc, bags, paid, outcome)` (Pedestrian._server_sell) and `kill_hooks.on_kill(killer,
  victim)` (PlayerCombat, Player.host_damage for NPC killers); phone app Turf (`--turf` shot flag). Scenarios
  turf_take, turf_danger; self-test check territory.
- Prison intro (point 49): `Intro` (`scripts/story/intro.gd`, node World/Intro, `Intro.current`): GameState.world["story"]
  ["intro"] "running"/"done" (`_decide`: new game only; tests/scenarios skip; `--intro` forces), player_data
  intro_step/intro_stash/intro_cell, `host_on_spawn` (World._spawn_player_for), steps WALK/TALK/DESK/BUS/BOARDED,
  `request_talk(role)` / `request_board` / `request_skip` (F2), `debug_start(p)`. Point 50: `host_on_spawn(p, new_player)`
  -> `_begin_late` (short intro after the intro is done), `debug_late_join(p)`, `--late-intro` / `late_join_in_tests`. Prefab `prefabs/buildings/prison.tscn`
  (gen_prefabs `prison()`, node Prison at gen_world PRISON_POS, markers Cell1-4/DeskSpot/BusSpot, `CellDoor`
  NetDoor subclass, `IntroNPC` roles mentor/desk/guard, `ProcBus` boardable), marker Markers/BusStop. Point 93:
  complex (wall x -40..40, z -32..20 local; Block A = intro, Block B, canteen, visiting room, `PrisonBars` grilles,
  `BoomGate` (scripts/world/boom_gate.gd, local visual), Watchtowers); scenario prison_complex, shots K0-K6. HUD
  `set_tutorial` / `say` / `fade`. Scenario prison_intro (`--yard` shot flag), self-test check intro.
- Mountain pass (point 49b): `Mountain` (`scripts/procgen/mountain.gd`, node Mountain at the world root, StaticBody per
  part: Terrain heightmap / Road ribbon trimesh / Rails / Pines / Rocks) built from `data/mountain/mountain.json` +
  `height.bin` (made by `tools/generators/gen_mountain.py .`; export must include `data/mountain/*`). Statics
  `route_points()` (traffic route 5, `TrafficRoute.from_points`), `bus_points()`, `road_points()`, `on_road(p)`,
  `height_at(x, z)`, SNOW_LINE. Prison at gen_world PRISON_POS (-150, 0, -385); north hedge gap PASS_GAP; CAR_COUNT 6.
  Intro bus ride: `Intro._start_ride`/`_set_bus`/`bus_progress`/`ride_speed_scale` (tests), `Player.enter_bus`/
  `leave_bus`/`bus_ride`. Scenario mountain_pass, self-test check pass, shots 98/99/A0-A3.
- Product quality (milestone 3): `Quality` (scripts/products/quality.gd, tiers 1-3 = item ids `<id>_q2/_q3`,
  gen_quality_items.py), sources: GrowPot premium_seed + lamp, ProcessStation `quality_step` (`mix_id` pure_reagent /
  pure_solvent, `FumeHood`), `Products.pick_quality`, `Staff.dealer_goods()`. Scenario quality, self-test check quality.
- Shooting range (milestone 3): `RangeClub` autoload (GameState.world["range"] skill/best, drills, loaner guns
  `player_data.range_loan`, `covers(pos)` = legal gunfire, `spread_factor(name)` in PlayerCombat._spread), local build
  `ShootingRange` (marker `ShootingRangeSpot` or FALLBACK_POS) + `RangeTarget` + `RangeDesk` (Walt) + `RangeWindow`.
  Scenario shooting_range, self-test check range.
- Car sound (Roadmap 66): `Ambience` autoload attaches `VehicleSound` (engine loops by simulated rpm `rpm_for`; sounds
  from gen_engine_sounds.py) to every Car / PlayerCar. B part 40: NO tyre screech / brake squeal at all (user), only the
  engine (`VehicleSound.sound_players()`). Check engine_sound, scenario car_sounds. Run over (64): `PlayerCar.impact_speed` (any side), check run_over. Standing on cars (65):
  `CarShapes.add` (body + cabin boxes), check car_roof.
- Dogs (Roadmap 67): `Dog` (scripts/npc/dog.gd, layer 3, World/Dogs/Dog_<owner>, made by `Ambience` on every peer,
  host drives + `_net` RPC), `Dog.of(npc)`, `host_fetch`, `Dog.auto_fetch`, states FOLLOW/FETCH/MOURN/FLEE/DEAD,
  ProcDog `driven`. Scenario dogs, self-test check dogs.
- Animals (Roadmap 68): `Wildlife` (scripts/ambient/, World/Wildlife, local per peer via `Ambience`, `--animals=0`),
  `AmbientBird` BIRD/PIGEON/DUCK, `AmbientCat`, `CritterMesh`; roof spots from Building data, `Wildlife.scare_at`
  from `WeaponFX.flash`; threats = players, cars, group `wildlife_threats` (tests). Scenarios animals/ducks, check animals.
- Staff assignment (part 12): worker rec "locker"/"stations" (empty = automatic), `Staff._work_stations/_work_lockers`,
  `assign_kinds`, `StaffConfig.max_stations`, `route_text`, requests assign/locker/wages; `StaffLocker` (wage box
  state "wages", item staff_locker), CrewWindow modes worker/locker. Scenario staff_assign, check staff_assign.
- Bunker (map zone 8 + point 74): gen_mountain.py writes "side_road" (east off the summit at z -254) + "bunker"
  (x, y, z, yaw), flattens the pad under the hall and digs the shafts out; `Mountain._ribbon(pts, name)` builds both
  roads, `_build_bunker()` adds `BunkerComplex` (scripts/world/bunker_complex.gd, node Mountain/Bunker, local frame:
  -Z out, +X north; consts HALL/LIFT/STAIRS/ROOMS/OPENINGS, DEPTH 14) with `BunkerDoor` (Door, `locked`,
  `host_set_locked`), `BunkerLift` (Lift, open = down, `is_up`/`is_down`) + `BunkerLiftButton`s, `BunkerProperty`
  (Property "bunker", `rooms` AABBs, Furniture node), markers LabSpot1-6/StorageSpot1-4/BedSpot1-4/GarageSpot1-3/
  ControlSpot. `Mountain.bunker_spot()`. Scenarios bunker, bunker_inside; checks bunker, bunker_inside; shots F0-F6.
  Point 92: LIFT x -6..0 (2 m lane at the stair foot), pit = BunkerLift.THICK, `_build_workbenches` (Workbench1-6
  markers, body Workbenches under Furniture); check bunker_rooms walks stairs/garage -> every room; scenario
  bunker_rooms; shots F9-FC.
- Bunker fixes (82-84): lamps in `_build_lights` ([top pos, range, wall normal]), `EXTRA_LAMPS`/`EXTRA_LEGS`, room
  "generator" (`_build_generator_room`, body Machines, marker GeneratorSpot); terrain collision hole under the hall
  (`Mountain._collision_heights`, NaN = no collision). Check bunker_rooms; scenarios bunker_lamps/generator/garage.
- Detail round (points 98-101): quality hooks `WorldLod.max_shadows` / `set_range_scale(tree, f)`, `GrassCover.density_scale`
  / `radius_scale` / `rebuild()` (group grass_cover), `Traffic.count_scale` (B's `QualityProfile` drives them). Prison 99:
  `SlidingGate` (scripts/world/sliding_gate.gd, local; `needs_army_pass` = host-driven), `ProcStairs` (scripts/procgen/,
  gen_prefabs `stairs(...)`), `RazorWire` (`razor(...)`), Watchtower night beam, Block B two tiers, markers
  PrisonGuardPost1-4 / PrisonPatrol1-4; scenarios prison_gate / prison_block_b, check prison. Army 100: prefabs/army/
  barracks|armoury|command_post|hangar|sandbags (gen_prefabs `army_*`, `aprop(...)` = `ArmyProp` kinds), `hall()` takes
  (side, centre, width[, top[, sill]]) (sill > 0 = window), ArmyBase/BaseGate (SlidingGate) + BaseBoom (`follow_gate`),
  Armoury / CommandPost nodes; scenario army_inside, shots E3-E7. Shops 101: `ShopFront` (scripts/procgen/shop_front.gd,
  KINDS/INFO, `units`, `room_rect`), `Tower.shop_faces` / `open_shop` / `has_open_shop()`, markers ShopkeeperSpot (meta
  shop_kind/shop_name) + TerraceSeat, gen_world BlockPave; scenario city_shops, check city_shops, shots S0-S3. Sites 102:
  `BuildingSite` (scripts/procgen/building_site.gd, group building_sites, `flight(k)`, `slab_top(k)`, `skeleton_rect()`),
  gen_world `block_towers(..., site=True)`, nodes City/BuildingSite1-3, markers BuilderSpot1-6 / SiteGate / SiteDealSpot;
  scenario building_site, check building_sites, shots T0-T2.
- Graphics (point 103): `Weather` (scripts/world/weather.gd, World/Weather, `current`, `host_set`, `debug_set(on, wet)`,
  `drops_scale`, net_state; `--weather=rain|dry`), global shader param `wetness` + stylized `wet_receiver` (gen_materials),
  `DayNight.overcast` / `DayNight.volumetric` (High+ only) / height-fog mist / sky `overcast` + `cloud_offset`. Street detail:
  `PropScatter` (scripts/procgen/prop_scatter.gd, `prefab_path`, `spots` x,y,z,yaw; MultiMesh + collision), gen_world nodes
  City/Street* (drng), StreetProp `bikes` / `flowers` (prefabs bike_rack_bikes / flower_planter). Scenarios rain,
  dawn_mist, street_detail; checks weather, street_detail.
- City life (B 34-38): `DinerLife` (scripts/shops/diner_life.gd, DinerSeat markers), `CityWalker` roles (SHOPPER/JOGGER/
  PRAM/DOG/BUILDER/INMATE, synced `carry`), `SiteCrew` (BuilderSpot markers), `PrisonLife`, `ArmyLife` (Soldier errands);
  flags --no-diners / --no-builders / --no-prison-life / --no-army-life; scenarios diners, city_crowd, city_cafe, builders,
  prison_life, army_day. Perf: MID NPCs no shadows (`Pedestrian._lod_shadows`), WorldLod `INTERIOR_RANGE` + flat ground
  no shadows, perf probe `--perf-abl=proc:<Class>` + spot "bakery"; measure with `--quality=high`.
- Quality (B part 32): `QualityProfile` (scripts/perf/quality_profile.gd, `apply`, `auto_level()`), `--quality=low|medium|
  high|ultra`, `--render-scale=X`, scenario fps_busy, `--fps-measure` (FpsMeter -> screenshots/fps_log.txt), check
  quality_levels. Shop sellers (B part 33): `ShopStaff.populate` (till = cash_register or Marker3D `ShopkeeperSpot*` +
  meta shop_type), `ShopTypes` (TYPES, WORDS, MEAL_HEAL), `ShopSeller`; scenario shop_sellers, check shop_sellers.
- Mountains one style (point 73): `BorderRange.terrain_color` (both terrains), snow line 48; gen_border.py reads
  data/mountain (run it AFTER gen_mountain.py) and extrudes/pins the pass mountain's edges into the range.
- Border mountains (map zone 9): `BorderRange` (`scripts/procgen/border_range.gd`, node BorderRange) from
  `data/border/` (`tools/generators/gen_border.py .`, LAND rects = playable land + sea; add a rect for a new zone and
  keep it in step with gen_world's Ground slabs). `BorderRange.height_at(x, z)`, `land_rects()`. Ground slabs: Ground,
  GroundSouth, GroundEast (highway strip x 83..140), GroundCity (x -72.5..140, z 114..400). Bounds walls only at the
  water (Quay, SeaEast). Map blueprint: docs/map_blueprint.png + docs/map_zones.png, shot B0_blueprint (overview).
- City (map zone 7): gen_world section "the city" (`crng`, `road_tile(x, z, arms)` picks tile + rotation, `tower(...)`,
  `block_towers`, PLAN per block, `lane_route(nodes, uturn)`), node City (not under NavRegion). `Tower`
  (`scripts/procgen/tower.gd`, prefabs/city/tower.tscn, material tower_glass), `ParkingGarage` (drivable ramps).
  Traffic: routes 6-8 from data/city/city.json (`Traffic.load_city()`, `city_first_route`, static `JUNCTIONS`/`LIGHTS` =
  `VILLAGE_JUNCTIONS`/`VILLAGE_LIGHTS` + city), `spawn_cars(n, city)`. Scenario city, self-test check city, shots C0-C3.
- Map revision 104-108: `--map-dump` (headless, scripts/debug/map_review.gd -> screenshots/map_dump.json) +
  `python tools/map_plan.py dump out.png --scale= --crop=x0,z0,x1,z1 --labels` = top-down without a window;
  `--map-review` (window, bg_godot only) = aerial / oblique / eye-height shots. gen_world section "map revision"
  (`rrng`): `house_block`, `corner_shop`, `city_park`, Southgate, coast road x -66 + Market Street x 66, Eastside (East
  Lane x 126, `east_row`), Bayview (land to z 440, `big_villa`, Bayview Lane z 396, Bay Avenue x 6). SlidingGate `lazy`
  (checks only with a player / camera within 50 m), DisplayCar `price_card` / `paint`. Scenarios city, southgate,
  eastside, bayview. docs/map_review.md, map_before_top.png, map_plan.png, map_after_top.png.
- Rosehill Estate (point 80): in gen_world "new neighbourhoods" (`erng`), on the old junkyard (x 0..101, z -130..-62):
  Estate Lane z -84, x 18/54 inner loop, x 66 + Orchard Lane x 90 north end; `lamps_x(..., skip=junction xs)`.
  Scenario estate, shot H4.
- Roads (points 77-79): Dock Road x -186 (no dead ends; only the pass road leaves the tile grid), self-test check
  `roads` (open tile arms, centre lines, trees on asphalt). Scenarios dock_road, slum_road.
- Apartments (point 76): `Tower.style` "apartment" (+ `enterable`: lobby, stairwell, `ApartmentLift` (BunkerLift
  subclass, lobby <-> roof, `at_roof`/`at_lobby`), panels LiftButtonLobby/Roof, marker RoofSpot); gen_world
  `block_towers(..., enter)`, nodes `ApartmentBlock1-3` under City. Scenario apartments, self-test check apartments.
- Slums (map zone 3): gen_world section "the slums" (`srng`, loop SLUM_LOOP; point 77: centre lines on every road tile incl. the T through road),
  prefabs/slums/ (`Shack`, `Caravan`, `FireBarrel`), property slum_shack (SlumShack), traffic route 9 (appended to
  data/city/city.json). Scenario slums, self-test check slums, shots D0-D2. ShootingRangeSpot now (-145, -118).
- Neighbourhoods (point 71): gen_world section "new neighbourhoods" (`nrng`, helpers `nhouse` (non-enterable row
  house, facing S/N/E/W) / `nrow` / `villa` (set back + driveway + hedges) / `nshop` / `lamps_x` / `lamps_z`): Southfield
  (Garden Row z 84, side road x 30 on to it, park, square + shops), Orchard Lane x 90 + allotments, east park strip +
  tree belt; traffic routes Southfield loop + north-east loop (appended to city.json, "cars" 8). Scenario
  neighbourhoods, shots H0-H3.
- Army base (map zone 2): gen_world section "the army base" (`arng`, node ArmyBase at the root, AB rect x -104..236,
  z -442..-350 since point 85, `ab_fence`, marker ArmyBase/ArmyBaseSpot), prefabs/army/ (`Watchtower`, `ArmyTruck`).
  Pass road end (-106, -355.65). Scenario army_base, self-test check army, shots E0-E2.
- Airfield (point 85): east part of ArmyBase (gen_border LAND + `GroundAirfield`, x -30..240, z -445..-346; not under
  NavRegion): Runway (x -20..230, z -425), Taxiway z -404, TaxiLink1/2 (x -8 / 215), Apron, `JetHangar1-3`
  (scripts/procgen/jet_hangar.gd, door -Z, `jet_spot()`), control tower + OpsBuilding. `Airfield` (scripts/world/
  airfield.gd, node ArmyBase/Airfield, `Airfield.current`): one `ProcJet` (scripts/procgen/proc_jet.gd, `gear_down`,
  `burner`) per hangar, precomputed `tracks`, `sample(i, t)`, `phase(i)`, `set_phase(i, t)`, `event_time(i, name)`
  (taxi_out/line_up/roll/lift_off/gone/appear/touchdown/exit/parked), static `clock_offset` / `terrain_at`. Point 91:
  `event_every` (s between two movements; cycle derived), `sound_range`, `blocked_db` (camera->jet ray = muffled);
  scenario jet_sound. Local per
  peer from the system clock. Sound assets/audio/vehicles/jet_loop.ogg (gen_jet_sound.py). ArmyPost*/ArmyPatrol*
  markers for B's soldiers. Scenario airfield, check airfield, shots J0-J4.
- Performance (points 86/87/90): `--perf [--perf-spots=docks,city,army_base,village] [--perf-quick] [--perf-abl=a,b]
  [--perf-spikes] [--npc-cap=N]` (window, port 7790) = scripts/debug/perf_probe.gd: FPS / 1% low / ms / draws per spot +
  A-B-A ablations -> `screenshots/perf_report.txt`. `NpcStreamer` (World/NpcStreamer, every peer, config
  `NpcStreamConfig` data/npc/streaming.tres): `Pedestrian.lod` FULL / MID / ASLEEP via `set_lod` (asleep = process
  off, layer 0, hidden; wakes where it was), `pinned(npc)` (MissionNPC_*, meta mission, officer target/foe, Crow
  sent_target), `cap_override`, `update_now()`; traffic `Car.far`. Off in the self-test (check streaming drives it).
  `WorldLod` (World/WorldLod): visibility ranges + light fade + `Occluder` boxes in closed Building/Tower. F3 also
  toggles `PerfOverlay`. Scenarios fps_docks / fps_city / fps_army. Part 2: WorldLod shadow budget (`MAX_SHADOWS`,
  `update_budget`) + far-process LOD (`FAR_PROCESS_CLASSES`), NetDoor shared NPC scan, Ragdoll process only while
  falling, RoadTile mesh cache, `StaticBatcher` (off; `--batch`), perf probe draw census.
- Zones (B part 18): `Zones` autoload (`zone_at`, army_on/npcs_on, `ARMY_RECT` = the whole fence incl. the airfield (part 23)), `Soldier` (PoliceOfficer subclass, group soldiers,
  `Zones.guard_posts`/`army_hostile`/`allow_army`/`alarm_on`), slum/city residents (`residents(zone)`,
  `make_zone_customer`, `PRICE`), bunker sale + door lock (`Zones.bunker`, `bunker_door()`, `BUNKER_PRICE`,
  `bunker_lock_forced`), `Raids.RAID_FREE`. Scenarios army_gate, slum_life, city_customers, bunker_lab; check zones.
  Optional map markers B reads: ArmyBase `ArmyPost*` (name with "Chat" = chatting), `ArmyPatrolA*`/`B*` (straight
  legs, closed loop), city `CityBusStop*` / `TerraceSeat*`.
- Missions (B 19/22): `MissionData` / `MissionObjective` .tres in data/missions/, `Missions` autoload (host state
  GameState.world["missions"], `host_start`/`request_start`, `host_talk`, `host_end`, `view` + `changed`),
  `MissionHUD`, `MissionTalkBox` (NPC "MissionNPC_<id>"), `MissionMapPin`, `MissionLog` (phone app). Missions
  first_contact, pier_pressure, uptown, rosehill_shield. Check missions; scenarios mission_contact / mission_pier /
  mission_uptown / mission_rosehill (`--talk`).
- Dialogue (B 20): `DialogueData`/`DialogueNode`/`DialogueChoice` (.tres, conditions `DialogueNode.Show`, actions
  START_MISSION/FINISH_STEP), talkers `TalkNPCData` in data/dialogue/npcs/ (`talkers_on`), `DialogueBox.open_for`.
- City/army life (B 21): `CityLife` (sidewalk graph, `spots`, WALKERS_DAY/NIGHT, EXTRA_CARS), `Soldier.route` / `chatty` /
  MARKSMAN_PROFILE, `Zones.ARMY_MAN_RANGE` (220 m). Scenarios city_life, army_life.
- `Territory.spot_near(who, near, far, detour=1.35)`: only spots whose navmesh walk is short (sent Crows).
- Day rhythm (Roadmap 88, B part 25): `DayRhythm` (World/DayRhythm, host, `current`, config data/npc/day_rhythm.tres
  `DayRhythmConfig`), made by `World.spawn_pedestrians` (`--no-rhythm` = fixed crowd; never in the self-test); homes =
  residential Building front doors on the navmesh outside the Zones (`find_homes`); `Pedestrian.call_home` /
  `home_reached`; home deals `home_customer()`. Scenario day_rhythm, self-test check day_rhythm.
- NPC bench (Roadmap 89, B part 26): `NpcBench` (scripts/debug/npc_bench.gd), scenario npc_bench (window; `--bench-quit`,
  `--bench-step=S`), steers `NpcStreamer.cap_override`, writes screenshots/npc_bench.txt.
- Settings (B part 27): `Settings` autoload (user://settings.cfg; test runs use settings_test.cfg and skip display/
  quality), `Settings.open_menu()` -> `SettingsMenu`; buses Master/Music/SFX/Voice/Ambience (new players on Master ->
  SFX unless meta keep_bus); `Settings.fov`, `look_scale()`, `ACTIONS` (rebindable). Scenario settings_menu, check settings.
- Sound (B part 28): `Soundscape` autoload (`zone_key_at`, `music_key_for`, `heard_shot` from Wildlife.scare_at,
  buses Ambience/Music, assets/audio/ambience + music), `Footsteps` on every Player (`surface_of(hit)`, meta "surface").
  gen_ambience.py makes the loops. Scenarios soundscape / sound_snow / sound_city, self-test check soundscape.
- Menus (B part 29): title page in code (scenes/main_menu/main_menu.gd, `TitleArt`), save slots in SaveManager
  (`SLOTS`, `slot_path`, `use_slot`, `slot_info` from `<save>.info`, `delete_slot`, `slot_dir`; slot 1 = savegame.json;
  world["play_time"]), `Loading.go_to_world()` (loading screen with tips; use it instead of change_scene to the world),
  `PauseMenu` (World/PauseMenu, Esc, pauses solo; HUD/Panel hidden). `--menu-shots`; scenarios title_menu / pause_menu,
  self-test check menus.
- Steam co-op (B part 30): GodotSteam GDExtension in addons/godotsteam (app 480), `SteamNet` autoload (`start`,
  `host`, `join`, `find_lobbies`, `invite`, `friends`, `pending_lobby`, `in_steam_game`, never in test runs unless
  `--steam`; `--steam-check` = live check), Net `host_with_peer` / `join_with_peer` / `transport`; IP (ENet) stays
  the fallback (use `Net.is_online()` / `Net.transport`, never `is ENetMultiplayerPeer`). Scenario steam_host, check steam.
- Controller (B part 31): pad events in project.godot next to every key, `Gamepad` autoload (right stick = synthetic
  mouse motion, L3 sprint toggle, pointer + A click / B back in menus, `rumble`, `pad_kind`, `layout`), Settings
  `stick_sensitivity` / `vibration` + tab Controller. Scenario controller, self-test check gamepad.
- Ranks (milestone 3): `Progression` autoload (crew XP in GameState.world["progress"], host_add/host_sale/host_kill,
  item_lock/property_lock gates, off in selftest/scenarios unless `force_gates`), `RankConfig` in
  `data/progression/ranks.tres`, HUD `RankPanel`. F8 = +100 XP, `--xp=N`. Scenario ranks, self-test check ranks.
- Staff (milestone 3): `Staff` autoload (GameState.world["staff"], host tick in in-game hours, `request(...)` ->
  `answer`, `debug_hire`), `StaffConfig` in `data/staff/staff.tres` (roles, rates, districts), visuals
  `StaffViews`/`StaffNPC` (local), UI `CrewWindow` (phone app "Crew", E on a dealer). Scenarios staff_workers,
  dealers; self-test check staff.
- Meth (milestone 3): `ProcessStation` (generic timed machine, staff_load/take/attend), `CookStation` (stir at 40%),
  `CoolingPlate`; items lab_chemicals/activator/meth_tray/meth_shard/meth_bag; `PackagingTable.PACKS`; `Products`
  autoload (BAGS + prices, Rook's extra stock at runtime, `pick_customer_product`); Staff role cook (`_cook_step`),
  dealers carry `meth`. Scenarios meth_market/meth_lab/meth_cook/meth_dealer, self-test check meth.
- Cocaine (milestone 3): `CocaBed` (water at 50%), `LeafPress`, `Refinery` (vent at 60%) = ProcessStations; items
  coca_seedling/process_fluid/coca_leaves/coca_paste/cocaine/coke_bag; staff `_machine_step` (COOK_MACHINES,
  GROWER_MACHINES), dealers `DEALER_GOODS`. Scenarios coke_lab/coke_staff, self-test check cocaine.
- Courier/lawyer/bribes (milestone 3): Staff role courier (`_courier_step`, StaffConfig courier_*), `Legal` autoload
  (lawyer retainer + `on_player_arrested`, `host_bribe` -> Wanted.clear), CrewWindow tab "Services".
  Scenarios courier, bribe; self-test check services.
- Raids (milestone 3): `Raids` autoload (nightly roll from rank 2, `announce`/`start`, LIVE raid with World.add_rival
  when crew is near, else guards roll; `_lost` steals locker stock + a machine), Staff role guard (rank 4).
  Scenarios raid_live/raid_guards, self-test check raids.
- Bulk deals (milestone 3): `BulkDeals` autoload (GameState.world["bulk"], rank 4 offers every 20-30 h, `new_offer`,
  `host_sell`, `request_sell`, synced `offer`, `enabled` off in selftest), visual `BulkBuyerNPC`. Scenario bulk_deal,
  self-test check bulk. Dealers push turf (`StaffConfig.turf_per_dealer_bag`). Roadside: jerrycan to 15% (`Roadside.JERRYCAN`).
- Roadside team (milestone 3): `Roadside` (scripts/staff/roadside.gd, static: `host_tow`, `kerb_spot`, `tow_seconds`),
  CrewWindow tab "Services", request "tow". Scenario roadside, self-test check roadside.
- Traffic lights + overtaking (point 63): `Traffic.LIGHTS` (junction index -> arms, offset), `light_clock` (host
  re-sends, `_sync_lights`), `light_state(j, axis)`, `TrafficLight` (local pole visuals); `Car._junction_limit` stops at
  red/amber (blocked_by "light"); `Car._overtake` / `pass_car` / `lane_offset` / `overtakes`. CAR_COUNT 5. Check lights.
- Panic (point 32): panicking cars skip the junction limit and only crawl past people (`Car.PANIC_MIN_SPEED`);
  pedestrians `_flee_loop` until `flee_safe()` (40 m + out of sight, max 45 s). Scenario panic. Kerb check: `--only=kerb`.
- Car gunfire (points 23/24): `Car.hear_gunshot` -> `start_uturn` (Traffic.find_escape) or panic; no drivers get out;
  `abandon()` only for wrecks/tests; `honk` is rate-limited town-wide (`_last_honk_ms`). `Car.force_reaction` "panic"/"uturn".
- Players: `scenes/player/player.tscn` (`Player`), one per peer, spawned by the host via World/PlayerSpawner
  (spawn function `World._create_player`). The owner moves its body and syncs net_* state; the host checks the
  speed and corrects with `_teleport`. Crouch/look pitch on the model: `scripts/player/pose_modifier.gd`.
- Join order: a client sends `_client_world_ready` once its World is loaded; only then does the host make
  spawned nodes visible to it (`Net.limit_sync_to_world` on every synchronizer of a spawned node; players
  also have a host-owned `HostSync` for that).
