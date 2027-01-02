# Yoda: Rootbound

2D pixel-art metroidvania in Godot 4.8, using GDScript.

- Read `docs/DESIGN.md` first. Treat "Proposed" items as undecided, and update the file when the user decides something.
- Base resolution is 480x270, scaled by whole numbers with nearest filtering.
- Scenes go in `scenes/`, code in `scripts/`, art and sound in `assets/`.
- Load sprites from separate image files, so art can change without code changes.
- The user often works from a phone and playtests on a laptop. Say what to playtest after each change.
- Check for errors with `godot --headless --path . --import`, then `godot --headless --path . --quit-after 60`.
- After changing movement or the test room, run `godot --headless --path . --fixed-fps 60 -s tests/test_movement.gd`.
- `scenes/test_room.tscn` is the main scene. Movement values are exported on `scenes/player.tscn`.
- The placeholder hero is called Shades. He is drawn by `tools/hero_template.py`. Frames are 48x48, facing right, feet on row 47.
- Weapon sheets live in `assets/weapons/<name>/` and are drawn over or behind his body by `scripts/weapon.gd`. Sheets are `<pose>_<near|far>_<front|back>.png`: `near` is for facing right, `far` for facing left, and front and back are the layers either side of his body. The same tool draws them all.
- Anything hittable has a `struck(direction, power)` method. Anything the core push can move has `core_pushed(direction, speed)`.
- Attacks are data in `scripts/melee.gd` (`ATTACKS`), and their poses are in `GROUND`, `AIR`, `KICKS` and `SIDE_KICK` in `tools/hero_template.py`. The frame counts must match. After changing them, run `godot --headless --path . --fixed-fps 60 -s tests/test_melee.gd`.
- `scenes/hud.tscn` is the game's HUD. The help text in the test room is separate and only for testing. Core speed's numbers are on the `CoreSpeed` node in `scenes/player.tscn`.
- Attacks made on the move are drawn as an upper body only. His legs are a separate layer (`assets/hero/run_legs.png`, the `Legs` node), so any running attack needs just its own upper-body frames.
- `skidding` on the player is true during a skid, for moves that start from one. Trails and dust go through the `Specks` node.
- He is 26 tall standing and 17 tall crouched or skidding, and about 22 as drawn. Make skid-through gaps 22 high. `cramped` on the player is true while something low is overhead.
- Wall moves are in `scripts/wall_moves.gd` (the `WallMoves` node in `scenes/player.tscn`), with sprites in `assets/hero/wall/`. After changing them, or anything that gives back air moves, run `godot --headless --path . --fixed-fps 60 -s tests/test_wall.gd`. It checks that one wall can't be climbed endlessly.
- The ledge climb is part of `scripts/wall_moves.gd`. Its drawings are posed round the ledge's corner, so he is drawn at `climb_spot()` and not at his own position. Call `player.wall.let_go()` whenever something else moves him.
- The second jump's numbers are in the "Second jump" group on the player. Anything new that throws him into the air should set `_first_jump` to false, so landing from it doesn't lead to one. It is a somersault when he goes sideways, and looks like a regular jump when he goes straight up.
- Thin floors are blocks with `one_way` on. `_drop_through()` in `scripts/player.gd` checks for a `one_way` property on the floor.
- `tests/same_wall_player.gd` is a simulated player who tries to climb one wall with each air move in turn.
- The core on the ground is `scripts/core_power.gd` (`CorePower`), its energy is `scripts/core_energy.gd` (`CoreEnergy`), and its sprites are in `assets/hero/core/`, drawn by `core_moves()` in `tools/hero_template.py`. After changing them, run `godot --headless --path . --fixed-fps 60 -s tests/test_core.gd`. Try it in `scenes/core_room.tscn`.
- `scripts/core_object.gd` (`CoreObject`) is a box or ball for the core to move. Its header lists the methods that anything else needs: `core_outline` and `core_pushed` to be affected, `core_hold`, `core_drop` and `core_thrown` to be lifted, and `core_hurt` to take damage.
- Physics layers: 1 is solid ground and Shades, 2 is enemies and targets he can walk past, 3 is loose objects.
- Shots and electricity should call `player.power.draw_in(point, size, colour)` as they travel, and remove themselves if it returns true. Anything that hurts him calls `player.take_hit(from, damage)`, which returns false if he dodged it or is still safe from the last hit. `player.body_area()` is the space he takes up.
- Shots that can be knocked back also call `player.power.knock_back(point)` each frame, before `draw_in`. It returns the way to send them, or zero. Every push calls `open_return()`, which opens that moment.
- `_rest_weapon()` in `scripts/player.gd` puts his weapon away in peace, and sends the `weapon_going_away` signal as it starts. Its sound effect should hang on that. Core poses have weapon sheets too, set by `core_sticks()` in `tools/hero_template.py`, and new ones need an entry there. Enemies say whether they are after him with `fighting()`.
- `scripts/core_warble.gd` and `shaders/core_warble.gdshader` bend the picture behind them, faintly, around things the core is moving. `tools/backdrop.py` draws the core room's wall.
- `scripts/health.gd` (`Health`) and `scripts/gimer.gd` (`Gimer`, the heal) are on the player. `scripts/gauge.gd` draws both bars. `heal.png` faces the screen and is never flipped.
- The Burr is `scripts/burr.gd`, drawn by `tools/burr.py` into `assets/monsters/burr/` (48x32, facing right, feet on row 31). Try it in `scenes/monster_room.tscn`. After changing it, his health or the heal, run `godot --headless --path . --fixed-fps 60 -s tests/test_fight.gd`.
- Enemies go on layer 2, call `add_collision_exception_with(player)`, and find him through the `player` group. When one dies it gives him gimer.
- Every enemy extends `scripts/enemy.gd` (`Enemy`), which holds health, senses, stuns, being moved by the core, dying and drawing. A new kind fills in the functions under "For each kind to fill in". After changing it, run both the fight and droid tests.
- The Stoker is `scripts/stoker.gd`, drawn by `tools/stoker.py` into `assets/monsters/stoker/` (48x40, wheel on row 39, one row per spout angle). Its shots are `scripts/coal.gd`. Try it in `scenes/droid_room.tscn`. After changing it or core levels, run `godot --headless --path . --fixed-fps 60 -s tests/test_droid.gd`.
- Coloured attacks: start one with `_threaten(state, Danger.X)`, and move to its next part with `_carry_on(state)`. A plain `_go()` ends it. `Enemy` handles the outline, damage and what can stop it. `scripts/danger_zone.gd` draws how far a red one reaches. After changing any, run `godot --headless --path . --fixed-fps 60 -s tests/test_danger.gd`.
- Core levels: `core_level` on `CorePower`, and `core_needs` on each enemy. L or the right stick changes the level in the test rooms.
- T or Menu goes round the test rooms: movement, monster, droid, core.
