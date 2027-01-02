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
- Second jump: jumping again straight after landing from a jump goes much higher, as in most Mario games. Going sideways it is a quick tucked somersault. Straight up it looks like a regular jump. A pike was tried and dropped. About 56 pixels against 31, because a smaller gap didn't feel different enough, and he has 0.13 s after landing. It matters most early on, before he has the core. There is no third jump: the next one is a first jump again. Wall jumps, core pushes and bouncing off things don't lead to one.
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
- Knocking shots back: any core push, on the ground or in the air, sends back a shot that is close in front of him as it goes off. The outward burst does it all round him. A tap is the quick way. It bends towards whatever fired it, flies nearly twice as fast, does 3 damage, and choking on its own coal puts the Stoker's furnace out, which opens it up. Good timing gives back the energy a tap costs. Absorbing is the safe choice, and this is the bold one.
- Core on the ground (B). If his weapon is out from a fight, it stays in his right hand through all of these, and the core alone never gets it out. Every one uses core energy, which has its own bar. Costs and recharge speed are first guesses.
  - Tap: a quick one-handed push the way he faces, or up or diagonally up if the stick is held that way.
  - Down and B: the down smash, on the ground only. In the air, down and B is still the core push. He winds up with both hands over his head, and flashes white when it is fully charged, after 1.1 s. It throws weak things near him out to both sides and slightly up, hurts them a little, and costs a lot of energy. Only a full charge breaks cracked floors. He will have to learn it.
- Core absorb (left trigger). It reaches out in a cone about 60 degrees wide, in any of 16 directions, and his upper body matches. With the stick centred it points ahead. Shots and electricity in the cone bend in to his hand and shrink as they come, and feed his gimer. It does nothing against teeth, claws or other close attacks.
  - Holding it drains core energy slowly. While he does he can't walk, steer or jump.
  - He can start it in mid-air. It cuts a somersault short, he carries on the way he was going, and his legs look airborne.
  - He can hold on to what he absorbs for a while, and B then shoots it back the way he aims. One coal is one shot, for 5 s. Each more adds 2 s. Shooting takes an equal share of the time left. The limit is 3, and a big coal counts as 2. His aim bends slightly towards an enemy close to it. Each shot does 2 damage.
  - Reaching the limit flashes him and the icon white. After that nothing more is absorbed, and shots get through.
  - A small icon under the gauges shows the kind of energy, how many shots are left, and the time left round its edge. The user doesn't want too much on the HUD, as it takes from the experience. Saved for later: hide the icon, and show what he holds with a coloured outline or tint on him instead.
  - How long he holds energy, and how long the smash charges, are fine for now and will be tuned later.
- Energy. There are four kinds to absorb, and two different ones combine, even when he is already full. Two of the same don't. All of it is built, and every number is a first guess. The icon's colours are for the icon only.

| Kind (icon) | Made from | Left trigger and B sends out | Left trigger and X is a power-up |
| --- | --- | --- | --- |
| Fire (red) | | A flamethrower stream. Living things burn. Clears thorns, lights braziers | Weapon: hits burn, and it lights dark places |
| Electricity (yellow) | | A narrow blue stream. Droids take more and are stunned. Wakes machines | Weapon: hits shock, and wake machines |
| Frost (blue) | | Ice blocks that fall. One slows, a second freezes. Holds boxes and lifts in place, freezes the top of water | Him: armour that takes one hit, then shatters and chills whatever is near. Water freezes under his feet |
| Spores (green) | | Floating specks that put living things to sleep until they are hurt. Core pushes and pulls blow them about | Him: he falls slowly, and core pushes carry him further |
| Plasma (orange) | Fire, electricity | A thin, quick red bolt with a small explosion. Goes through enemies, cuts sealed doors | Weapon: longer reach, cuts sealed doors, and swings knock shots back |
| Water (purple) | Fire, frost | A jet that pushes things, puts out fires and furnaces, and fills basins | Him: swims fast and leaps out, skids far, and fire can't hurt him |
| Smoke (brown) | Fire, spores | Napalm: a bomb that leaves the floor burning | Him: enemies lose sight of him. His first hit does triple damage and gives him away |
| Storm (white) | Electricity, frost | Lightning strikes every enemy in view, again and again for 5 s | Him: armour that takes three hits, zaps whoever hit him, and lasts longer than the ice |
| Flash (lime) | Electricity, spores | A flash that stuns every enemy it lights up | Him: core speed is free |
| Growth (teal) | Frost, spores | Roots an enemy to the spot. On a floor or ceiling, a vine to climb. On a wall, a bridge | Weapon: a vine whip that reaches further, and grabs hooks to swing from |

  - Streams use one stored unit a second. Everything else uses one each time.
  - Fire does half as much again to living things, and electricity to droids. Plasma does to both.
  - Healing puts out energy in his weapon, as he can't bite a burning stick.
  - The vine whip uses the gimer stick. He still carries that once he has the laser sword, so the whip has to work then too.
  - The plasma power-up is close to a laser sword. Perhaps only keep the door cutting, so the sword is still a surprise. To be decided.
  - Smoke's stealth is only the start of it. The user may have more in mind.
- Where he absorbs energy from, so far:
  - Fire: coals, flamethrowers, live fires.
  - Water: small waterfalls on walls or in the background, shallow water he can walk in, and the edge of deep water, aiming down at it. So he can get it without mixing.
  - Spores: floating green specks in forest areas.
  - Electricity: electric attacks, dead droids, which buzz now and then where they fell, and power sources such as boxes on walls. A wreck holds 3.
  - Frost: not decided.
- Swimming, built for the water power-up: without it he floats, paddles slowly and can dive. Nothing drowns him.
- More of B on the ground:
  - Hold: he charges in a wide, low lunge: front knee over a flat foot, back leg planted well behind him, left hand open and reaching out, and his weapon arm raised behind him. Lifting uses the same stance, and absorbing is based on it. It goes off when B is released, or after 2 seconds. Less charge means less power. Jumping or being hurt cancels it.
  - Everything he can reach ahead of him gets a white outline. Upgrades will extend his reach. The core works through thin walls and floors.
  - The first tilt being up lifts everything in range and holds it there, with one hand raised. The tilt is what takes hold, not the press, so he can catch things in mid-air. If he misses, he can centre the stick and try again.
  - The stick then launches what he lifted in any of 16 directions: a two-handed throw ahead, up or down, or a two-handed pull if it points behind him. Pulled things pass through him.
  - With the stick centred, lifted things drop.
  - Without lifting first, a direction still pushes, pulls or launches, but more weakly.
  - With nothing lifted and the stick centred, he shoves outwards with both arms, and a burst blasts everything around him, even through a thin floor. Things only the burst would reach get a fainter outline.
  - If up was already held when B was pressed, that is a weak launch upwards and not a lift.
  - Core strength has levels, which power upgrades will raise. Stronger enemies need a higher level to be held and lifted, and a higher level holds them for longer. A little like Star Wars Jedi: Survivor. The Burr needs level 1, the Stoker level 2. Numbers for now: an enemy struggles free after 1.6 s, plus 0.8 s for each level above what it needs. Below its level it strains on the spot, which spoils its attack, and pushes barely move it. The upgrades themselves don't exist yet; the test rooms have a button for it.
  - Heavier things rise less, move slower and hit harder. Thrown things hurt enemies.
  - The air warps faintly around things while the core is moving them, and never around him. Target outlines are thin and quiet. The rings from a push are pale grey-white. The exceptions are the heal, where it builds up around him, and the absorb, where it starts at his palm and only spreads outwards, never over him.
- The air core push also uses a little core energy.
- Health: 5 points, in a red bar. A hit knocks him back with no control for a moment, then he can't be hurt for a second. With none left he falls over backwards and starts again.
- There is no block against close attacks. He is nimble, agile and quick, so fights are about dodging and moving.
- Gimer: his stick is cut from a gimer bush, whose wood is full of goodness and regrows after it is uprooted. Holding Y for 2 seconds makes him face the screen and bite it, which heals 3 points. It needs a full green gimer gauge and empties it. Upgrades will make it faster. The gauge regrows slowly. Being hurt or letting go early stops it, and he keeps the gimer.
- Yoda also eats critters, which will refill some health. To come later.
- Gauges, top to bottom: health red, gimer green, core energy teal, core speed yellow.
- Ways to refill them so far, on trial: absorbing shots and defeating enemies give gimer, and a clean dodge through an attack gives core energy.
- Special attacks are colour-coded. The enemy flashes, then keeps an outline and a faint tint in that colour until the attack is over. One flash for yellow, two for orange and three for red, so it doesn't rest on colour alone. The redder it is, the harder it hits, the longer the warning and the wider its reach. Ordinary attacks have no colour, and any hit stops them.
  - Yellow: X doesn't stop it, the core (B) does. He can dodge it, and absorb it if it is a shot. Hits for 1.5. Stopping one leaves the enemy dazed for a second. All shots that can be absorbed are yellow.
  - Orange: neither X nor B stops it. He can dodge it. Hits for 2.
  - Red: nothing stops it and he can't dodge it, so he has to get out of its reach, which is drawn round it. Hits for 3.
- The Burr (placeholder name): a small, aggressive four-legged monster with thorns down its back. It prowls, runs him down, crouches as a warning, then pounces, or bites if he is right next to it. Then it pants for a moment, which is the time to hit it. His weapon doesn't knock it back. Each hit stuns it on the spot for a moment, and after three quick hits it springs away. Every third pounce is a yellow one: a longer crouch, then a longer, harder leap. It has 14 points, and no bar. The core can push, lift and throw it, and hitting a wall hard hurts it.
- The Stoker (placeholder name): a factory droid, a boiler balanced on one fat wheel. It keeps its distance, glows white as it takes aim, then fires a burst of three hot coals. He can absorb them, dodge through them, jump them or hide behind something. Then it is burnt out for about two seconds, and hitting it doesn't wake it: that is the opening. Close to it while it is hot, or hit it three times quickly, and it swells up and blasts steam, which is an orange attack and can't be absorbed. Its attacks go round in turn: a burst, one big yellow coal, a burst, then a red overload, for which it rolls in close. After that it is burnt out for longer. It has 15 points. When it breaks its wheel comes off, and he can throw it.
- The launch angles off surfaces may need more work.
- Keep a sense of forward travel in the air. When he falls while moving, his front leg reaches ahead to meet the landing, his back leg trails for balance and his arms are up.
- The camera stays level on small jumps and keeps up with big launches and falls.
- Air dodge: pressing jump again in the air makes him twist and dart a short way, always level and straight left or right. With no sideways input he only drifts slightly the way he is facing. His trail is faint, so it reads as a dodge and not a dash. He can't be hurt for most of it. One per airtime, separate from the core push. Inspired by the air dodge in Super Smash Bros.
- He puts his weapon away 4 seconds after a fight, because it will become a laser sword, which is too noisy and dangerous to have out all the time. He never does while an enemy nearby has noticed him. Standing still, he swings it over his shoulder and behind his back. On the move it just fades. It needs a small sound effect later.
- Weapon: a straight stick at first, then the gimer stick, which has a curve at one end, and a laser sword later. Getting the gimer stick is what unlocks the heal. Tests use the gimer stick until the user says otherwise, and the straight one is kept. The weapon is drawn on its own layer so it can be swapped.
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
- The weapon appears when he attacks and stays in his hand until the fight is over, or he talks to someone. He holds it halfway along in one hand, always his right, so left-facing and right-facing sprites differ.
- Controls: X attacks. A jumps, and dodges in the air. B uses the core. Right trigger is core speed. Keyboard: Space, C and Shift.
- The hero is a grey placeholder called Shades for now. His final name and look are undecided.

## Proposed, not yet decided

Starting moves: run, floaty jump with strong air control, dodge roll, three-hit staff combo.

| Order | Ability | Use |
| --- | --- | --- |
| 1 | Core push | Decided and built, see above |
| 2 | Pull | Levers, ledges and small enemies |
| 3 | Push | Break barriers, shove enemies |
| 4 | Slingshot | Grab an enemy or projectile in mid-air and launch off it |
| 5 | Spin Dash | Spinning air attack that chains between targets |
| 6 | Stillness | Slow time to pass fast machinery |
| 7 | Lift | Move huge objects to open the last areas |

The user's ideas for abilities that open up the map, being weighed up before the map is started. They should give different ways to set off triggers, climb, and break walls and barriers:

- A large floor slam. Built, as the down smash.
- Swimming. Built, see the energy table.
- Burn and electrify. Built, see the energy table.
- Perhaps a precise core move: something out of reach is lifted and placed exactly.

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
2. Combat with one monster and one droid. Built: the Burr and the Stoker.
3. Abilities that open up different areas.
4. First connected area of the map. It waits for those, as it is a huge undertaking.
