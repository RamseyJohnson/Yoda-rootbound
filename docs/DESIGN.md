# Yoda: Rootbound - design notes

Placeholder title. Alternative or tagline: "Discover the Force".
Private fan project for friends and family. Not for publication.

## Decided

- 2D pixel-art metroidvania, similar to Noreya: The Gold Project, with some of the feel of Ori.
- An origin story: Yoda's home planet and how he discovers his power.
- The planet was peaceful until an alien organisation began farming one side of it for resources without permission. Droids protect its plants.
- Enemies are mostly monsters. A droid factory sits at one end of the map.
- Moveset and play mechanics matter most. Story twists come later.

- The standing jump and the running jump are separate moves with their own animations.
- The run is a high-knee sprint with a forward lean, in the spirit of Dead Cells.
- His power is called "core", not "the Force". It comes from the core of the planet.
- The first jump is low, quick and heavy, a little like Madeline's in Celeste.
- Core jump: a second jump in the air, much higher than the first. He shoves down with both hands, knees high and apart. The stick sets the direction when jump is pressed, the direction is locked during the launch, then control returns in freefall as he somersaults. One per airtime.
- Core push-off: if a surface is close behind the launch (the floor, or a wall at his back), he shoves off it and goes much further. Jumping, dropping near the floor and then core jumping beats a core jump in mid-air.
- The stick always points where he wants to go, including for core jumps. Aiming at the surface instead was considered and rejected as fiddly.
- Keep a sense of forward travel in the air. When he falls while moving, his front leg reaches ahead to meet the landing, his back leg trails for balance and his arms are up.
- The camera stays level on small jumps and keeps up with big launches and falls.
- Air dodge: pressing jump again in the air makes him twist and dart a short way, always level and straight left or right. With no sideways input he only drifts slightly the way he is facing. His trail is faint, so it reads as a dodge and not a dash. He can't be hurt for most of it. One per airtime, separate from the core jump. Inspired by the air dodge in Super Smash Bros.
- Controls: A jumps, and dodges in the air. B core jumps in the air. Keyboard: Space and Shift.
- The hero is a grey placeholder called Shades for now. His final name and look are undecided.

## Proposed, not yet decided

Starting moves: run, floaty jump with strong air control, wall cling, dodge roll, three-hit staff combo.

| Order | Ability | Use |
| --- | --- | --- |
| 1 | Core jump | Decided and built, see above |
| 2 | Pull | Levers, ledges and small enemies |
| 3 | Push | Break barriers, shove enemies, return droid shots |
| 4 | Slingshot | Grab an enemy or projectile in mid-air and launch off it |
| 5 | Spin Dash | Spinning air attack that chains between targets |
| 6 | Stillness | Slow time to pass fast machinery |
| 7 | Lift | Move huge objects to open the last areas |

- Flow: hits and clean dodges refill core energy. Standing still does not.
- Monsters are fast and instinctive. Droids use patterns, shields and guns.
- The map runs from living forest to factory, with the land sicker in between.
- Escape sequences after major bosses test the newest power.
- Light or dark choice that changes abilities, bosses and the ending.

## Open questions

- Staff throughout, or a lightsaber eventually?
- Is the light or dark choice in?
- Final title.

## Build order

1. Test room, tuned until it feels good. Built: running, both jumps and the core jump. To come: wall cling, dodge and Slingshot.
2. Combat with one monster and one droid.
3. First connected area of the map.
