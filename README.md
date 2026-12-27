# Acid Burn

A shaderpack for Minecraft Java with **Iris**: a full featured shader pack with the acid look of MXB Acid (the
MX Bikes pack this is based on) on top of it. The photos don't do a justice as everything is animated, and I mean everything.

![Sunset over a cherry grove](screenshots/sunset.jpg)

| | |
|---|---|
| ![Cherry grove](screenshots/cherry-grove.jpg)<br>Cherry grove | ![Lake](screenshots/lake.jpg)<br>Lake |
| ![Water Effects](screenshots/underwater.jpg)<br>Water Effects | ![Kelp](screenshots/kelp.jpg)<br>Kelp |
| ![Lush cave](screenshots/lush-cave.jpg)<br>Lush cave | ![Glowing ores](screenshots/ores.jpg)<br>Glowing ores |
| ![The Nether](screenshots/nether.jpg)<br>The Nether | ![The End](screenshots/end.jpg)<br>The End |

Taken in the game with **Look** on Acid.

### Every look

The same pack with **Look** changed, from the full trip down to only the lighting (the Ultra profile):

| | |
|---|---|
| ![Badlands, Tracers](screenshots/look-tracers.jpg)<br>Badlands, **Tracers** | ![Badlands, Melting](screenshots/look-melting.jpg)<br>Badlands, **Melting** |
| ![Bamboo jungle, Intense](screenshots/look-intense.jpg)<br>Bamboo jungle, **Intense** | ![Frozen sunset, Dreamy](screenshots/look-dreamy.jpg)<br>Frozen sunset, **Dreamy** |
| ![Soul sand valley, Acid](screenshots/soul-valley.jpg)<br>Soul sand valley, **Acid** | ![End city, Acid](screenshots/end-city.jpg)<br>End city, **Acid** |
| ![Pale garden, Subtle](screenshots/pale-garden.jpg)<br>Pale garden, **Subtle** | ![Ice caves, Subtle](screenshots/ice-caves.jpg)<br>Ice caves, **Subtle** |
| ![Sulfur caves, Lighting only](screenshots/sulfur-caves.jpg)<br>Sulfur caves, **Lighting only** | ![Dappled forest, Lighting only](screenshots/dappled-forest.jpg)<br>Dappled forest, **Lighting only** |
| ![Ice spikes, Lighting only](screenshots/ice-spikes.jpg)<br>Ice spikes, **Lighting only** | ![Village at night, Lighting only](screenshots/village-night.jpg)<br>Village at night, **Lighting only** |

**Install:** put `Acid Burn.zip` in the instance's `shaderpacks` folder, then Options > Video Settings >
Shader Packs.

For all the potion effects, also put `acidburn-helper-*.jar` into `mods` beside Iris (optional, see below).

Distant Horizons is supported: its far land and water get the same light, patterns, haze and reflections. It
casts no shadows (it lies past the shadow map), and the pack draws its own clouds instead of its.

> **Warning:** this pack moves and shifts colours all the time. Nothing in it strobes on purpose, but don't use it if you
> have photosensitive epilepsy, or if moving patterns or flicker make you ill.

**Intensity** (first page of the settings) scales every acid effect at once; 0 leaves only the lighting.

**Profile** (Potato, Low, Medium, High, Very high, Ultra) sets how fast it runs and nothing about the look. What it
changes is under Performance; change one of those yourself and the profile shows as Custom. Potato has no sun shadows,
reflections, bloom, coloured block light, soft corners or anti-aliasing, and small clouds and fog. High is the default.

**Look** (Lighting only, Subtle, Acid, Dreamy, Tracers, Melting, Intense) multiplies the sliders, so every slider still
works on top of it. Subtle is the default; Acid is exactly what the sliders say. Both lists are in `tools/build.py` (`PROFILES`, `LOOKS`).

| What | Where |
|---|---|
| The hyperbolic tilings and their styles: Starfish, Geometric, Eyes, Fractal | `lib/hyper.glsl`, `lib/surface.glsl` |
| The whole world breathing and warping; plants, leaves and far land; swimming textures | `lib/move.glsl`, `program/gbuffers.glsl` |
| Every biome's and dimension's own mood: colours, fog, lights, movement | `lib/vibes.glsl` (the table), `program/state.glsl` |
| Tracers (frozen frames), lasting longer while you stand still, piling up when you die | `program/tracers.glsl`, `lib/tracing.glsl` |
| Melting view, auras | `program/melt.glsl` |
| Chromatic aberration, drifting colours, sun halo, eyelid patterns, tone curve | `program/finish.glsl` |
| What makes it stronger: slow waves, falling, low health | `program/state.glsl` |
| Sky, volumetric clouds, stars, the sky's tiling | `lib/sky.glsl`, `lib/skyview.glsl`, `lib/cloudlight.glsl` |
| Sun, soft rainbow-edged shadows, caustics, stained glass light | `lib/shadow.glsl`, `lib/lighting.glsl` |
| Coloured block light that spreads round corners | `lib/voxel.glsl`, `program/floodfill.glsl` |
| Hard lamp shadows (Voxel rays) | `lib/voxel.glsl`, `program/lamps.glsl`, `program/lamplists.glsl`, `hardLamps` in `lib/lighting.glsl` |
| Global illumination (Voxel probes) | `lib/voxel.glsl`, `program/probes.glsl` |
| Reflections, puddles, water, oil film | `program/reflect.glsl`, `program/translucent.glsl`, `lib/film.glsl` |
| Fog with sun rays; under water, shafts of light in the colours of the oil film | `program/fog.glsl`, `lib/film.glsl` |
| Distant Horizons' land and water | `program/dh.glsl`, `lib/space.glsl` (depth) |
| Which block is what (plants, metals, lamps) | `block.properties` |

labPBR resource packs work (normals, smoothness, metals, glow; Relief for parallax).

**Changing it:** edit `shaders/program` and `shaders/lib`, then run `python tools/build.py`. It writes the
settings, menus and the small files in `world0`, `world-1` and `world1` (don't edit those), and zips the
pack into `dist`. `python tools/check.py` compiles everything without starting the game
(add `+DISTANT_HORIZONS` to check it that way too).

The patterns, tracers, sky and lighting come from MXB Acid. No code comes from another Minecraft pack. Well-known published
formulas in it: Stephen Hill's and Krzysztof Narkowicz's fits of the ACES curve, John Hable's filmic curve, Dave Hoskins' hash
without sine, and Jorge Jimenez' interleaved gradient noise.

## Tracers you can see through

Frozen frames are laid on as colour, not as a picture (`seenThrough` in `program/melt.glsl`): what is behind keeps its light and
detail, its hue is turned to the frame's, always pure, and the frame's outlines shine on top. Each frame has its own place on a
rainbow. The tint flows after the frames in a layer of its own (`veilImg`, `ghostImg`), so the stamping never flickers. The middle of the view clears while you move. Setting: Tracers > Blending (See-through, Glow, Solid as it was before).

## Clouds and the sun

`program/cloudmap.glsl` works out once a frame how much sun gets through the clouds you see, on the 2 km around you. The shadows on
the land, the shafts in the air (each in its own colour), the light under water, the glitter on it and the halo all read it.
Settings: Sky and fog > Cloud trippiness, Cloud shadows, Cloud shadow strength.

## Block light

Light > Block light has three kinds, each with its own page of settings. They reach 64 blocks (32 up and down). Ultra uses
Voxel probes, every other profile Spread.

| | Good | Bad |
|---|---|---|
| **Spread** | Fastest. Soft, goes round corners | No shadows |
| **Voxel rays** | Every lamp whose light reaches a spot casts hard shadows there, in its own colour. Lamps with shadows can limit how many | Only whole blocks cast them. Slower on large screens |
| **Voxel probes** | Light bounces between blocks, sunlight fills rooms, lava glows from far away. Hard shadows too, if you like | Slowest. Light takes about a second to follow a change |

## Glowing ores

Every ore glows softly in its own colour, strongest in the dark, and lights the rock around it a little (`oreGlowAt` in `lib/surface.glsl`, `oreColour` in `lib/move.glsl`). Settings: Light > Glowing ores, Ore glow strength.

## The sky under you

The sky's tiling goes on below the horizon, all the way round (`hyperSky` in `lib/hyper.glsl`), winding as it goes down. From the
void (`inVoid` in `lib/sky.glsl`) the fog clears and the horizon shows it too.

## Under water

Clouds of murk in the oil film's colours fold and drift in the current (`program/fog.glsl`), light shafts show most where they
cross them, a net of rippling light runs over everything (`program/light.glsl`), and the view bends
in slow crossing waves and runs off your eyes when you come up (`program/melt.glsl`). Settings: Light > Underwater.

## Potion effects

Every potion effect has a look of its own that grows with its level (I: 45 %, II: 70 %, III: 83 % of its full strength) and
lies over the biome's mood: a living tiling of its own that rises, sinks, circles or streams through the edges of the view and
bends the picture's light and colours, a kind of waviness, and two colours that wash through everything. Several at once add
up, within limits; the patterns of the two strongest show.

Iris itself only tells shaders about night vision, blindness, darkness and invisibility. The small client mod in `mod/`
(`acidburn-helper-*.jar`, goes into `mods` beside Iris) passes on all of them with their levels, as `acidEffects0..9`.
Without it the pack works as before, with those four at level I.

The helper never refers to the game directly, so one jar fits many versions. If it can't read a version, it says so in the log and changes nothing.

- Settings: Acid > Potion effects. "Try one" shows an effect without drinking anything.
- What each effect does: the table in `tools/effects.py`. Their patterns and colours: `shaders/lib/effects.glsl`; the waves: `program/melt.glsl`.
- After changing the table: `python tools/build.py`. After changing the *names* in it, or the mod, also
  `python tools/build_mod.py <PrismLauncher folder> "<instance>"`.

## Licence

GNU General Public License, version 3 (`LICENSE`): you may use, change and share this, as long as what you share stays under the
same licence and comes with its source.
