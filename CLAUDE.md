# Yoda: Rootbound

2D pixel-art metroidvania in Godot 4.5, using GDScript.

- Read `docs/DESIGN.md` first. Treat "Proposed" items as undecided, and update the file when the user decides something.
- Base resolution is 480x270, scaled by whole numbers with nearest filtering.
- Scenes go in `scenes/`, code in `scripts/`, art and sound in `assets/`.
- Load sprites from separate image files, so art can change without code changes.
- The user often works from a phone and playtests on a laptop. Say what to playtest after each change.
- Check for errors with `godot --headless --path . --import`, then `godot --headless --path . --quit-after 60`.
- After changing movement or the test room, run `godot --headless --path . --fixed-fps 60 -s tests/test_movement.gd`.
- `scenes/test_room.tscn` is the main scene. Movement values are exported on `scenes/player.tscn`.
- The placeholder hero is called Shades. He is drawn by `tools/hero_template.py`. Frames are 48x48, facing right, feet on row 47.
