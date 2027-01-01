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
- Core push (B, airborne only for now): he shoves hard with both hands and is thrown the opposite way. The stick points where his hands push, in 16 directions. With no direction he pushes down and goes up. The direction is locked during the launch, then control returns in freefall as he somersaults. One per airtime.
- Push-off: with a surface in front of his hands he shoves off it and goes much further. Jumping, dropping near the floor and then pushing down beats a push in mid-air.
- Open air: with nothing to push off, he only gets a small kick back. Real height and distance come from surfaces.
  He holds the push pose and drifts back. The flying pose and somersault are only for push-offs.
- Blast: the same push shoves objects and enemies in front of his hands.
- Core speed (hold right trigger): he runs faster, on the ground and in the air, while a small stamina bar lasts. It refills slowly. The bar is in the HUD, never over his head. Upgrades will raise the stamina and the recharge speed. It does not put his weapon away.
  - He leans much further forward than in a normal run. His air poses stay the same.
  - X makes quick swipes without slowing him. They alternate forehand and backhand, even after a break.
  - Pressing down makes him skid to a halt and then crouch. He skids as low as he crouches: one knee folded under, front leg stretched ahead, one hand on the floor and the weapon arm trailing. Later, some moves will only work from a skid, like Mario's long jump.
  - He cannot crawl or creep while crouched, so a skid is how he gets through low gaps, and it needs a run-up. Under a low ceiling he keeps sliding until he can stand, and if he ends up stopped there, pressing a direction slides him out.
  - The skid may be made faster later, possibly as a power-up.
- Walls:
  - On the ground, holding towards a wall makes him push it, straining slowly.
  - In the air, holding straight at a wall makes him cling and slide down slowly. Down and towards it slides faster.
  - Up and towards it runs up the wall for about half a second, then he clings. It is timed, so core speed takes him further. There is no bar for it.
  - He can only start a wall run while rising or nearly level. Falling any faster, he clings instead, and a cling never turns into a run.
  - He scrambles up with his hands on the wall, looking up.
- Ledges: reaching the top of a wall, from a jump, a fall or a wall run, makes him pull himself up onto it automatically while he holds towards it. Holding down lets it go by.
- Thin floors: he can jump up through them. Down and jump slips him down through one by tipping flat and rolling sideways over its front edge, towards the camera, then swinging his feet down.
  - Jumping from a wall throws him away from it. He can't steer for a moment, then he has full control. The first kick off a wall gives back his air attack, air dodge and core push.
  - He can cling, slide and kick off the same wall as often as he likes, but never climb it that way. Until he lands or kicks off a different wall, later kicks can't carry him above the top of his first one, they don't give back his air moves, and he can't run up that wall again.
  - He can climb between two facing walls for as long as he likes.
- Aiming where he pushes is on trial. `aim_where_he_pushes` on the player switches it back to aiming where he wants to go.
- B will do something different on the ground. Not decided yet.
- The launch angles off surfaces may need more work.
- Keep a sense of forward travel in the air. When he falls while moving, his front leg reaches ahead to meet the landing, his back leg trails for balance and his arms are up.
- The camera stays level on small jumps and keeps up with big launches and falls.
- Air dodge: pressing jump again in the air makes him twist and dart a short way, always level and straight left or right. With no sideways input he only drifts slightly the way he is facing. His trail is faint, so it reads as a dodge and not a dash. He can't be hurt for most of it. One per airtime, separate from the core push. Inspired by the air dodge in Super Smash Bros.
- Weapon: a stick early on, a laser sword later. It is drawn on its own layer so it can be swapped.
- Melee (X) mixes Hollow Knight's feel with Super Smash Bros' inputs. Each swing has one smear line.
  - Ground: tapping loops a three-hit combo, and the third hit is slower and stronger. Holding X charges any of them.
  - Flicking a direction together with X gives a strong side, up or down attack. These hit harder, can be charged, and leave him open for longer before and after.
  - The sideways one is a dash slash: he darts forward low and fast, then slashes. He stops short if something is in the way. Charging it takes him further.
  - Holding forward with X is a quicker, weaker dash slash, and the next taps carry on into the combo. Holding up with X is a quicker, weaker upward swing. Neither can be charged.
  - Crouch: hold down while standing still. X then does a single fast, weak, low attack.
  - Air: eight directions. Ahead, above and below use the stick. Straight back is a karate side kick with no smear. Up-back and down-back are roundhouse kicks where he spins right round.
  - Swings start and end with the stick behind him, like a golf swing. His hips and shoulders wind up, unwind and carry on through.
  - He keeps his facing in the air, so "behind" always means something.
  - One air attack per airtime, given back when it hits something. Each one makes him float briefly.
  - Pogo: a downward air attack that connects bounces him up and gives back his air dodge and core push too.
- The weapon appears when he attacks and stays in his hand until he uses the core or talks to someone. He holds it halfway along in one hand, always his right, so left-facing and right-facing sprites differ.
- Controls: X attacks. A jumps, and dodges in the air. B core pushes in the air. Right trigger is core speed. Keyboard: Space, C and Shift.
- The hero is a grey placeholder called Shades for now. His final name and look are undecided.

## Proposed, not yet decided

Starting moves: run, floaty jump with strong air control, dodge roll, three-hit staff combo.

| Order | Ability | Use |
| --- | --- | --- |
| 1 | Core push | Decided and built, see above |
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

1. Test room, tuned until it feels good. Built: running, both jumps, the air dodge, the core push and wall moves. To come: dodge and Slingshot.
2. Combat with one monster and one droid.
3. First connected area of the map.
