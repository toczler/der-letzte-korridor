# Changelog

## 0.4.0 – 2026-12-09

- New enemy on map 4 (island), from wave 3: the swimmer rises from the sea beside the road, swims to the
  shore (slower, half under water, with ripples and a wake) and walks on from there, dripping and
  covered in seaweed. Guarding only the start of the road is no longer enough.
- Enemies no longer just vanish: walkers burst into a splat with flying chunks, flyers explode into a small
  fireball with debris. The stain fades away after a moment.
- New hit effects: sparks for normal hits; grenade and missile hits get a fireball, a shock ring, smoke,
  debris and a scorch mark.
- The colossus has a new look: a hunched back with vertebrae, bone stubs and a scar instead of a row of
  white spikes.
- Fixed: new enemies first turned on the spot before walking off.
- New drops: each one is a small object floating over a glowing ring with a soft beam of light: a crate
  (supplies), a repair case (bunker), a scope (range), a golden bullet (critical hits) and an energy cell
  (EMP). Only supplies still show a number.
- The markers above enemies are now outlined badges: a snowflake for slowed (instead of a plain plus),
  a cracked plate for armour broken and a burst for splash damage.

## 0.3.5 – 2026-12-09

- Much smoother during waves on laptop hardware (Intel UHD 620, 1920×1080, all build spots used, wave 20):
  from about 24 FPS with stutters of up to 160 ms to 47–55 FPS with VSync, worst frames around 60–85 ms.
- Fixed: every tower redrew its whole look every frame, even when nothing on it moved.
- Animations (enemies, tower radars and rotors, bunker flag) are redrawn 30 times a second instead of every
  frame; parts that never move (eyes, armour, sandbags, the bunker itself) are drawn once.
- Fixed stutters the first time a sound was needed (first explosion, a newly built tower type): all effect
  sounds are now built in the background when a map loads.

## 0.3.4 – 2026-12-09

- Fixed: a light vertical seam across the meadow on map 1. The ground shader's random hash used sin(), which
  some GPUs compute imprecisely for large values; it now uses plain arithmetic.
- New icons in the HUD and menus, in one style: chevrons for the wave (instead of two sine waves), a skull for
  enemies (instead of a smiley), an ammo crate for supplies, a cog for admin, a sledgehammer for demolish, a
  power symbol for quit, and cleaner restart and main menu icons.

## 0.3.3 – 2026-12-09

- Faster on laptop graphics: the ground and road shaders now run once when a map or the menu loads, and the
  game shows the stored picture after that. On an Intel UHD 620 a map went from about 8 FPS to 40–60 FPS at
  1920×1080 (19 → 54–88 FPS at 1280×720). The look is the same, but water ripples and cloud shadows no longer
  move. The picture is drawn again when the window size changes.

## 0.3.2 – 2026-12-09

- Fixed: shots were drawn pointing up for their first frame, so the long sniper tracer came out sideways.
- New projectiles: glowing tracers with a fading tail (machine gun, sniper, AA tank), a mortar shell and a missile
  with exhaust flame and smoke trail, a flickering fireball with embers, a pulsing energy bolt for the defence drone.
- New sounds: shots are noise cracks with a falling thump instead of sine beeps (echo for the sniper, whoosh
  for flamethrower and missiles, a zap for the defence drone); the old noise repeated every 2048 samples and
  added a buzz. No sound reaches full scale any more.
- New music: a 32 s loop per mood (calm, pressure, alarm) with chords, bass, an arpeggio that changes over four
  sections, light drums and an echo, instead of an 8 s loop of sine tones. It is built on a worker thread, so
  starting a map does not freeze.
- Map 3 (air defence) is harder: drones get more health per wave, grow a little faster late on and come in
  denser; before, every build plan held all 60 waves.

## 0.3.1 – 2026-12-09

- Renamed the air defence towers to generic names: "Gepard" is now the Flakpanzer (AA tank) and "Roland" the
  Raketenwerfer (missile launcher). Balance and looks are unchanged.
- New screenshots in the README.

## 0.3.0 – 2026-12-09

- Smooth roads: road and zombie route are curves through the same points instead of straight pieces with corners
  (tower targeting still measures progress in the original waypoints, so the balance stays the same).
  The islands, sandbank and surf on map 4 have round outlines.
- New look for the background: a meadow with grass streaks, tufts, small flowers and stones (cloud shadows drift
  over it on the air defence map), a shaded sea, no more grid lines; the grey blocks on the loop map are gone,
  its crates and barricade are now wooden crates and a fence.
- New look for the road: a dirt track with wheel ruts, a lighter middle strip, pebbles and frayed edges
  (map colours kept); the pale grey halo is now a faint grass fringe.
- New look for the end station: a concrete bunker in a sandbag ring that opens towards the road, with a door,
  firing slits, turning radar, blinking antenna and a waving flag; cracks and smoke show damage.
- New look for the build spots: a cleared earth pad with stakes, a dashed outline and a plus; it pulses under
  the mouse.
- New look for the enemies: walkers swing their arms, the panzer has armour plates, the colossus spikes and the
  burner flames; drones have spinning rotors, position lights and a shadow on the ground, the bomber is a plane
  with propellers. All enemies face their direction of travel.
- New look for the towers: sandbag pits with soldiers (machine gun, prone sniper, mortar, flamethrower),
  tracked vehicles with twin cannons or missile containers and a turning radar, and a hovering defence drone
  on a landing pad. Shots start at the muzzle; the level badge moved to the lower corner.
- Interface: the main menu shows the meadow and dirt road at dusk instead of angular shapes; the build buttons
  show a small drawing of each tower; panels are a little more opaque and have a soft shadow.
- Fixed: the target mode "Nearest" shot the enemy furthest along the road (the same as Automatic); it now
  shoots the closest enemy. "Sprinter" ignored sprinters that were a few steps behind other enemies; sprinters
  now always come first. New check: `godot --headless --path godot -s res://werkzeuge/zielmodus_test.gd`.
- Fixed: the range circle of a selected tower grew with the tower level (level 3: 16 %, level 6: 40 % too big).
- Fixed: the selection ring was scaled twice and was almost twice as big at level 6.
- Fixed: range and crit drops picked up during a wave lasted one wave too short ("for the next wave" ended
  with the current one).
- Fixed: waves ending through the fallback check did not count down the drop bonuses.
- Fixed: "wave repelled" was not translated; supply drops are only called flotsam on the island map.
- The window is centred again when switching from fullscreen to a window size.

## 0.2.0 – 2026-12-09

- English interface: language selection (Deutsch/English) under Settings in the main menu; the first start
  follows the system language. Tower, enemy, wave and specialisation names, messages and tooltips are translated.
- Decimal numbers use a point in English and a comma in German.

## 0.1.0 – 2026-12-09

First public release, desktop only (Windows and Linux).

- Four maps: classic corridor, loop with faster and heavier enemies, air defence, island with a bridge.
- Seven towers with six upgrade levels and a free specialisation from level 3; eight enemy types; random drops.
- Synthesized sounds and music (no audio files); local best waves per map.
- Export scripts find Godot via `$env:GODOT` or `PATH`; no web export preset.
- Code comments in English.
