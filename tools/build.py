"""Generates the repetitive parts of the pack, then zips it.

  settings table below -> shaders/lib/settings.glsl, the menus in shaders.properties, lang/en_us.lang
  PROGRAMS below       -> the small wrapper files in shaders/world0 (Overworld), world-1 (Nether), world1 (End)
  shaders/             -> dist/Acid Burn.zip

Edit shaders/program and shaders/lib by hand; never edit the generated files.
"""
import pathlib, shutil, zipfile
import effects

ROOT = pathlib.Path(__file__).resolve().parent.parent
SH = ROOT / "shaders"

def rng(lo, hi, step):
    n = round((hi - lo) / step)
    return [round(lo + i * step, 4) for i in range(n + 1)]
def fmt(v): return v if isinstance(v, str) else str(v) if isinstance(v, int) else repr(float(v))

OPTS, SCREENS, LANG = [], {}, []
def also(key, title, *names):  # a page of settings that stand elsewhere too
    LANG.append(f"screen.{key}={title}")
    SCREENS[key] = list(names)
def screen(key, title, *opts, sub=()):
    LANG.append(f"screen.{key}={title}")
    names = []
    for o in opts:
        if o is None: names.append("<empty>"); continue
        name, kind, default, values, label = o[:5]
        comment = o[5] if len(o) > 5 else ""
        OPTS.append((name, kind, default, values))
        names.append(name)
        LANG.append(f"option.{name}={label}")
        if comment: LANG.append(f"option.{name}.comment={comment}")
        if isinstance(values, dict):
            for v, t in values.items(): LANG.append(f"value.{name}.{v}={t}")
    SCREENS[key] = [f"[{s}]" for s in sub] + names
def num(name, d, lo, hi, step, label, c=""): return (name, "def", d, rng(lo, hi, step), label, c)
def ints(name, d, vals, label, c=""): return (name, "def", d, vals, label, c)
def pick(name, d, vals, label, c=""): return (name, "def", d, vals, label, c)
def flag(name, d, label, c=""): return (name, "bool", d, None, label, c)
def cint(name, d, vals, label, c=""): return (name, "const int", d, vals, label, c)
def cflt(name, d, vals, label, c=""): return (name, "const float", d, vals, label, c)

LOOK_NAMES = ["Lighting only", "Subtle", "Acid", "Dreamy", "Tracers", "Melting", "Intense"]
OPTS.append(("lookPreset", "def", 1, dict(enumerate(LOOK_NAMES))))
LANG += ["option.lookPreset=Look", "option.lookPreset.comment=How it looks, not how fast it runs. The sliders still work on top of it. Acid: exactly what the sliders say. Lighting only: every acid effect off, whatever Intensity says."] + [f"value.lookPreset.{i}={t}" for i, t in enumerate(LOOK_NAMES)]
screen("ACID", "Acid",
    num("acid", 1.0, 0, 2, .05, "Intensity", "How strong the whole acid look is. 0: only the lighting is left."),
    num("surge", 0.5, 0, 1, .1, "Waves", "The intensity rises and falls in slow waves."),
    num("acidSpeed", 1.0, .2, 3, .1, "Speed", "How fast patterns grow and things breathe."),
    num("airBoost", 0.6, 0, 1.5, .1, "Falling boost", "The longer you fall or glide, the more intense it gets, settling after you land."),
    num("healthTrip", 0.5, 0, 2, .1, "Low health boost", "The closer to death, the more intense it gets."),
    sub=("VIBES", "POTIONS", "PATTERNS", "BREATHING", "TRACERS", "DEATH", "ACIDCOLOUR"))
screen("PATTERNS", "Patterns",
    pick("patternStyle", 0, {0: "Starfish", 1: "Geometric", 2: "Eyes", 3: "Fractal"}, "Style", "Starfish: petals and arms. Geometric: diamonds and eyes streaming outward. Eyes: a checkerboard of eyes that watch you. Fractal: an endless zoom into the Mandelbrot set (uses 300 MB of video memory)."),
    num("groundPattern", 1.0, 0, 2, .1, "On surfaces", "Hyperbolic tilings growing over the ground, walls and trees."),
    num("skyPattern", 1.0, 0, 2, .1, "On the sky", "The whole sky as one hyperbolic tiling, drifting and changing."),
    num("mobPattern", 0.35, 0, 1, .05, "On mobs and players"),
    num("handPattern", 0.2, 0, 1, .05, "On your hand and items"),
    num("littlePatterns", 1.0, 0, 2, .1, "Little patterns", "Small tilings, veins and beads inside the big ones."),
    num("patternSize", 1.0, .4, 3, .1, "Pattern size"),
    num("patternGlow", 1.0, 0, 4, .25, "Pattern glow", "How much the pattern's lines shine by themselves, at night and in caves."))
screen("BREATHING", "Breathing",
    num("worldBreath", 1.0, 0, 2, .1, "The whole world", "Everything around you breathes, leans and warps a little, from your feet to the horizon."),
    num("textureBreath", 1.0, 0, 2, .1, "Textures", "Blocks swell and shrink under their own texture."),
    num("plantBreath", 1.0, 0, 2, .1, "Plants", "Grass, flowers and leaves inflate, deflate and bend instead of waving."),
    num("groundBreath", 0.5, 0, 2, .1, "Far land", "The land rolls in slow swells. Blocks near you stay put."),
    num("screenMelt", 1.0, 0, 2, .1, "Melting view", "Far things sway and melt. Your hand stays still."))
screen("VIBES", "Biome moods",
    num("biomeVibes", 1.0, 0, 1.5, .1, "Biome moods", "Every biome and dimension has colours, fog, lights and movement of its own, and they blend as you travel. 0: the same everywhere."),
    num("biomeColours", 1.0, 0, 1.5, .1, "Colours", "How far patterns, sky and light lean to the place's own colours."),
    num("biomeFog", 1.0, 0, 3, .1, "Fog"),
    num("floatingLights", 1.0, 0, 2, .1, "Floating lights", "Pollen, fireflies, spores, embers, glittering snow."),
    num("auroras", 1.0, 0, 2, .1, "Northern lights", "At night in snowy places, and in the End."),
    ("vibeTime", "def", 8.0, [2.0, 4.0, 6.0, 8.0, 12.0, 20.0, 30.0], "Change over", "Seconds it takes one mood to turn into the next."))
screen("POTIONS", "Potion effects",
    num("potionEffects", 1.0, 0, 2, .1, "Potion effects", "Every potion effect changes what you see, more with its level, on top of the biome's mood. Needs the small mod acidburn-helper: without it only night vision, blindness, darkness and invisibility are known."),
    num("potionGood", 1.0, 0, 1.5, .1, "Good effects", "Speed, strength, luck ... mostly make the world look better."),
    num("potionBad", 1.0, 0, 1.5, .1, "Harmful effects", "Poison, wither, nausea ... mostly make it harder to see."),
    num("potionPatterns", 1.0, 0, 2, .1, "Their patterns", "Each effect has a pattern of its own that rises, sinks, circles or streams through the edges of the view."),
    pick("potionTry", 0, {0: "None", **{i + 1: t for i, t in enumerate(effects.LABELS.values())}}, "Try one", "Shows an effect without drinking anything. Set it back to None afterwards."),
    ints("potionTryLevel", 1, [1, 2, 3, 4, 5], "Its level"))
screen("TRACERS", "Tracers",
    num("tracers", 0.8, 0, 1, .1, "Tracers", "Things leave frozen frames hanging where they were."),
    ints("tracerRate", 15, [2,4,6,8,10,12,15,20,25,30], "Frames a second", "Fewer: separate frozen frames. More: one smooth trail."),
    ("tracerFade", "def", 0.37, [.1,.2,.3,.37,.5,.75,.94,1.25,1.5,2.0,3.0], "Fade", "Seconds a frame takes to fall to half."),
    num("tracerStill", 10.0, 1.0, 20, 1.0, "Longer when still", "How many times longer tracers last while the camera neither moves nor turns. 1: always the same."),
    pick("tracerFilter", 3, {0: "High pass", 1: "Low pass", 2: "Both ends", 3: "Band", 4: "Everything"}, "Filter", "High pass: bright things leave tracers. Low pass: dark things. Both ends: bright and dark. Band: what lies between the two positions."),
    num("tracerThreshold", 0.35, 0, 2, .05, "High position"),
    num("tracerLow", 0.12, 0, 1, .02, "Low position"),
    num("tracerEdge", 0.35, .05, 1, .05, "Edge softness"),
    pick("tracerBlend", 0, {0: "See-through", 1: "Glow", 2: "Solid"}, "Blending", "See-through: frozen frames only turn the colours of what is behind them, and their outlines shine. Glow: mostly light. Solid: they cover it."),
    num("tracerSolid", 0.5, 0, 1, .1, "Solidness", "How much of the frozen picture itself hangs there. 0: only its colours. (See-through and Glow)"),
    num("tracerTint", 1.0, 0, 2.5, .1, "Colourfulness", "How strongly tracers are coloured. (See-through and Glow)"),
    pick("tracerLook", 0, {0: "Natural", 1: "Rainbow", 2: "Outlines", 3: "Opposite colours", 4: "Heat"}, "Look"),
    pick("tracerMove", 0, {0: "Stay put", 1: "Fly outward", 2: "Fall inward", 3: "Spiral", 4: "Swirl", 5: "Drip"}, "Movement", "What frozen frames do while they fade."),
    num("tracerMoveSpeed", 1.0, .2, 4, .2, "Movement speed"),
    num("tracerSplit", 0.0, 0, 2, .1, "Colours drift apart"),
    num("tracerGlow", 1.0, .3, 3, .1, "Brightness"),
    num("tracerSoft", 0.5, 0, 1, .1, "Softening"),
    flag("TRACER_DETAIL", True, "Tracer outlines", "Shining outlines, and smoother colours. Off: faster."),
    num("tracerColour", 0.7, 0, 1, .1, "Colour shift", "Frames slide through the rainbow as they fade."))
screen("DEATH", "When you die",
    pick("deathEffect", 2, {0: "Nothing", 1: "Fade to grey", 2: "Immortal tracers"}, "When you die", "Immortal tracers: frozen frames stop fading and pile up until you respawn."),
    ints("deathRate", 12, [2,4,6,8,10,12,15,20,30], "Frames a second"),
    num("deathStrength", 1.0, .2, 1, .1, "Strength"),
    num("deathColour", 0.8, 0, 1, .1, "Colours"))
screen("ACIDCOLOUR", "Colours",
    num("hueDrift", 1.0, 0, 2, .1, "Drifting colours", "Colours slide a little through the rainbow, differently across the view."),
    num("colourBoost", 1.0, 0, 2, .1, "Vivid colours"),
    num("fringes", 0.6, 0, 3, .1, "Chromatic aberration"),
    num("rainbowShadows", 0.8, 0, 1, .1, "Rainbow shadows", "The soft edge of a shadow splits into colours."),
    num("aura", 0.6, 0, 2, .1, "Auras", "Shimmering outlines around things."),
    num("eyelids", 0.5, 0, 2, .1, "Eyelid patterns", "Faint geometry over the edges of the view, stronger when you fall or get hurt."),
    num("oilFilm", 1.0, 0, 2, .1, "Oil film", "Rainbows on puddles and water."),
    num("fogColour", 0.6, 0, 1, .1, "Coloured fog"),
    num("cloudColour", 0.6, 0, 1.5, .1, "Pearly clouds"))
screen("LIGHT", "Light",
    num("sunStrength", 1.0, 0, 3, .1, "Sun"),
    num("skyStrength", 1.0, 0, 3, .1, "Sky light"),
    num("torchStrength", 1.0, 0, 3, .1, "Block light"),
    num("caveLight", 1.0, 0, 5, .25, "Darkest light", "How much you can see where no light reaches."),
    flag("HAND_LIGHT", True, "Held light", "Torches light the way in your hand."),
    num("glowStrength", 1.0, 0, 3, .1, "Glowing blocks"),
    flag("GLOWING_ORES", True, "Glowing ores", "Ores glow softly in their own colours in the dark."),
    num("oreGlow", 1.0, .2, 3, .2, "Ore glow strength"),
    num("cornerShading", 1.2, 0, 2, .1, "Ambient occlusion"),
    flag("CORNERS", True, "Soft ambient occlusion", "Off: only the game's own corner shading, and no bounced light."),
    ints("cornerSamples", 9, [4, 6, 9, 12, 16], "Occlusion samples"),
    num("bounceStrength", 0.7, 0, 2, .1, "Bounced light", "Lit surfaces colour what stands near them."),
    num("shine", 1.0, 0, 2, .1, "Highlights"),
    sub=("BLOCKLIGHT", "SHADOWS", "SURFACES", "UNDERWATER"))
LIGHTS = {0: "Spread", 1: "Voxel rays", 2: "Voxel probes"}
screen("BLOCKLIGHT", "Block light",
    pick("blockLight", 0, LIGHTS, "Kind of block light", "Spread: fastest, soft, goes round corners, but casts no shadows. Voxel rays: lamps cast hard shadows. Costs more the larger your screen is. Voxel probes: light bounces between blocks and lava glows from far away, with or without hard shadows. The slowest. All of it within 64 blocks (32 up and down)."),
    flag("COLOURED_LIGHT", True, "Coloured block light", "Every light source shines in its own texture's colour. All three kinds need it. Off: the game's own block light."),
    sub=("LIGHTSPREAD", "LIGHTRAYS", "LIGHTPROBES"))
screen("LIGHTSPREAD", "Spread",
    ("spreadReach", "def", 1.0, [.25, .5, .75, 1.0, 1.5, 2.0, 3.0, 5.0], "Reach", "How far a lamp's colour carries before it thins out."),
    num("spreadColour", 1.0, 0, 2, .1, "Colourfulness", "0: white light."))
screen("LIGHTRAYS", "Voxel rays",
    ints("rayLamps", 127, [1, 2, 3, 4, 6, 8, 12, 16, 24, 32, 127], "Lamps with shadows", "How many lamps cast shadows on the same spot. All: every lamp whose light reaches it. Fewer: faster where there are many. The lamps left out still give soft light."),
    num("raySoftness", 0.5, 0, 1, .1, "Shadow softness", "0: as sharp as a knife. Softer edges can show a little grain. Smoothest with Temporal anti-aliasing on."),
    num("rayShadow", 1.0, 0, 1, .1, "Shadow strength"),
    num("rayFill", 0.2, 0, .6, .05, "Light in the shadows", "Only for Voxel rays: with Voxel probes, bounced light fills the shadows."))
LANG.append("value.rayLamps.127=All")
screen("LIGHTPROBES", "Voxel probes",
    flag("PROBE_SHADOWS", True, "Hard lamp shadows", "Adds the shadows of Voxel rays, with the settings on that page. Off: soft light only, and faster."),
    num("probeStrength", 1.0, 0, 3, .1, "Bounced light"),
    num("probeSun", 1.0, 0, 2, .1, "Sunlight bounce", "How much sunlight comes in through doors and windows and lights the room."),
    num("probeGlow", 1.0, 0, 3, .1, "Far glow", "Lava lakes and large groups of glowing blocks light the land far beyond the game's 15 blocks."),
    ints("probeRays", 8, [4, 8, 16, 32], "Rays", "For each probe, every frame. More: steadier light, slower."),
    ints("probeReach", 48, [16, 24, 32, 48, 64], "Reach", "Blocks a ray goes. Shorter: faster."),
    ("probeSettle", "def", 0.7, [.2, .4, .7, 1.0, 1.5, 2.5], "Settling time", "Seconds light takes to follow a change. Longer: steadier."))
screen("SHADOWS", "Shadows",
    flag("SHADOWS", True, "Sun shadows", "Off, together with Coloured block light, saves the most on a slow computer: the world is then drawn once, not twice."),
    flag("ENTITY_SHADOWS", True, "Shadows of mobs"),
    cint("shadowMapResolution", 3072, [1024, 2048, 3072, 4096, 6144, 8192], "Shadow resolution"),
    cflt("shadowDistance", 128.0, [64.0, 96.0, 128.0, 160.0, 192.0, 256.0], "Shadow distance"),
    ints("shadowSamples", 12, [4, 8, 12, 16, 24, 32], "Shadow samples"),
    num("shadowSoftness", 1.0, 0, 3, .1, "Shadow softness", "Shadows blur with distance from what casts them."),
    cflt("sunPathRotation", -30.0, [-60.0, -45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 45.0, 60.0], "Sun angle"))
screen("SURFACES", "Reflections and water",
    flag("REFLECTIONS", True, "Reflections"),
    num("reflectionStrength", 1.0, 0, 2, .1, "Reflection strength"),
    ints("reflectionSteps", 20, [8, 12, 16, 20, 28, 36, 48], "Reflection steps"),
    num("puddles", 0.7, 0, 1, .1, "Puddles", "Rain water standing on flat ground."),
    num("puddleRipples", 1.0, 0, 2, .1, "Ripples"),
    num("waterWaves", 1.0, 0, 2, .1, "Water waves"),
    flag("RELIEF", False, "Relief", "Depth in textures (parallax). Needs a resource pack with labPBR height maps. It breathes too."),
    num("reliefDepth", 0.2, .05, .5, .05, "Relief depth"))
screen("UNDERWATER", "Underwater",
    num("waterMurk", 1.0, 0, 3, .1, "Underwater fog", "Clouds of murk in the oil's colours, folding and drifting in the current."),
    num("waterWarp", 1.0, 0, 2, .1, "Distortion", "The view bends and ripples under water, and runs off your eyes when you come up."),
    num("waterFog", 1.0, .2, 3, .1, "Water murkiness"),
    num("waterRays", 1.0, 0, 3, .1, "Underwater light rays", "Shafts of light coming down through the water, each in a colour of the oil film (Oil film sets how colourful)."),
    num("causticStrength", 1.0, 0, 2, .1, "Caustics"))
screen("SKY", "Sky and fog",
    num("cloudAmount", 0.45, 0, 1, .05, "Clouds", "Altocumulus: a high sheet of small puffs in rows. More: wider fields, smaller gaps."),
    num("cloudTrip", 1.0, 0, 2, .1, "Cloud trippiness", "Clouds curl through themselves, the sky's pattern shows in them, and oil colours run over them."),
    flag("CLOUD_SHADOWS", True, "Cloud shadows", "The clouds' shadows drift over the land. (Off: they still dim the sun and break up its rays.)"),
    num("cloudShade", 0.7, .1, 1, .1, "Cloud shadow strength"),
    pick("cloudScale", 2, {2: "Half", 3: "A third", 4: "A quarter"}, "Cloud resolution"),
    ints("cloudSteps", 28, [8, 12, 16, 20, 24, 28, 36, 48, 64], "Cloud steps"),
    num("cloudSpeed", 1.0, 0, 8, .5, "Cloud speed"),
    num("haze", 0.35, 0, 1, .05, "Distance haze"),
    num("fogAmount", 0.2, 0, 1, .05, "Fog"),
    ("fogHeight", "def", 20.0, [5.0, 10.0, 15.0, 20.0, 30.0, 40.0, 60.0], "Fog height"),
    num("sunRays", 0.4, 0, 1, .1, "Sun rays"),
    pick("fogScale", 2, {2: "Half", 3: "A third", 4: "A quarter"}, "Fog resolution"),
    ints("fogSteps", 12, [4, 6, 8, 10, 12, 16, 24, 32], "Fog steps"),
    num("halo", 0.6, 0, 2, .1, "Rainbow halo", "Rings of colour around the sun."))
screen("CAMERA", "Camera",
    flag("TAA", True, "Temporal anti-aliasing"),
    flag("FAST_TAA", False, "Fast anti-aliasing", "Cheaper and a little softer."),
    ints("fringeSamples", 7, [3, 5, 7, 9, 13], "Colour split samples"),
    ints("blurSamples", 20, [8, 12, 20, 28], "Blur samples", "For blurred vision under water and from potions."),
    num("sharpness", 0.3, 0, 1, .1, "Sharpen"),
    num("autoExposure", 0.6, 0, 1, .1, "Auto exposure"),
    num("adaptSpeed", 1.0, .2, 4, .2, "Adaptation speed"),
    num("exposureBias", 0.0, -3, 3, .25, "Exposure"),
    flag("BLOOM", True, "Bloom"),
    num("bloomStrength", 0.6, 0, 2, .1, "Bloom strength"),
    num("bloomThreshold", 0.9, 0, 4, .1, "Bloom threshold"),
    num("bloomSpread", 0.7, .2, .9, .1, "Bloom size"),
    flag("MOTION_BLUR", False, "Motion blur"),
    num("motionBlurStrength", 0.4, .1, 1.5, .1, "Motion blur strength"),
    flag("DEPTH_OF_FIELD", False, "Depth of field"),
    num("focusBlur", 0.5, .1, 1, .1, "Blur strength"),
    num("vignette", 0.25, 0, 1, .05, "Dark corners"))
screen("COLOUR", "Colour",
    pick("toneCurve", 1, {0: "ACES", 1: "Filmic", 2: "Soft"}, "Tone curve"),
    num("saturation", 1.05, 0, 2, .05, "Saturation"),
    num("contrast", 1.0, .7, 1.4, .05, "Contrast"),
    ints("whitePoint", 6500, list(range(3500, 9501, 500)), "White balance"))

also("PERFORMANCE", "Performance", "SHADOWS", "shadowMapResolution", "shadowDistance", "shadowSamples", "ENTITY_SHADOWS", "COLOURED_LIGHT", "blockLight", "CORNERS", "cornerSamples",
    "REFLECTIONS", "reflectionSteps", "cloudScale", "cloudSteps", "fogScale", "fogSteps", "BLOOM", "TRACER_DETAIL", "TAA", "FAST_TAA", "fringeSamples", "blurSamples")

# How fast, and nothing about the look. Every profile sets the same options, so that Iris can tell which one is on.
# (High is what the settings start with: nothing in it may differ from the table above)
QUALITY = ["SHADOWS", "shadowMapResolution", "shadowDistance", "shadowSamples", "ENTITY_SHADOWS", "COLOURED_LIGHT", "blockLight", "CORNERS", "cornerSamples", "REFLECTIONS", "reflectionSteps", "cloudScale", "cloudSteps", "fogScale", "fogSteps", "BLOOM", "TRACER_DETAIL", "TAA", "FAST_TAA", "fringeSamples", "blurSamples"]
PROFILES = [(k, t, dict(zip(QUALITY, v))) for k, t, *v in [
    ("POTATO",    "Potato",    False, 1024, 64.0, 4, False, False, 0, False, 4, False, 8, 4, 8, 4, 4, False, False, False, True, 3, 8),
    ("LOW",       "Low",       True, 1024, 64.0, 4, False, False, 0, True, 4, False, 8, 4, 12, 4, 6, True, False, True, True, 3, 8),
    ("MEDIUM",    "Medium",    True, 2048, 96.0, 8, True, True, 0, True, 6, True, 12, 3, 20, 3, 8, True, True, True, True, 5, 12),
    ("HIGH",      "High",      True, 3072, 128.0, 12, True, True, 0, True, 9, True, 20, 2, 28, 2, 12, True, True, True, False, 7, 20),
    ("VERY_HIGH", "Very high", True, 4096, 160.0, 16, True, True, 0, True, 12, True, 28, 2, 36, 2, 16, True, True, True, False, 9, 20),
    ("ULTRA",     "Ultra",     True, 6144, 192.0, 24, True, True, 2, True, 16, True, 36, 2, 48, 2, 24, True, True, True, False, 13, 28)]]

# The look, and nothing about speed: each multiplies the sliders, so those still work on top of it.
LOOKS = [
    ("Lighting only", dict(acid=0.0)),
    ("Subtle", dict(acid=0.35)),
    ("Acid", {}),
    ("Dreamy", dict(acid=0.75, tracerFade=2.0, groundPattern=0.6, skyPattern=0.8, worldBreath=1.3, screenMelt=1.2, hueDrift=1.4, bloomStrength=1.6, floatingLights=1.6)),
    ("Tracers", dict(acid=0.6, tracers=1.25, tracerFade=2.54, tracerRate=0.667)),
    ("Melting", dict(acid=1.2, groundPattern=0.8, worldBreath=1.7, textureBreath=1.6, plantBreath=1.5, groundBreath=1.6, screenMelt=1.9)),
    ("Intense", dict(acid=1.8, surge=1.6, tracerFade=2.03, groundPattern=1.4, skyPattern=1.4)),
]

assert [n for n, _ in LOOKS] == LOOK_NAMES

def settings():
    out = ["// lib/settings.glsl: GENERATED by tools/build.py from its table: change it there."]
    for name, kind, d, vals in OPTS:
        if kind == "bool": out.append(f"{'' if d else '//'}#define {name}")
        else:
            vs = " ".join(fmt(v) for v in vals)
            assert fmt(d) in vs.split(), (name, d)
            out.append(f"#define {name} {fmt(d)} // [{vs}]" if kind == "def" else f"{kind} {name} = {fmt(d)}; // [{vs}]")
    # the look: each option it changes gets its slider's value times the look's (LOOKS in tools/build.py)
    keys = sorted({k for _, l in LOOKS for k in l})
    assert all(kind == "def" for name, kind, *_ in OPTS if name in keys)
    out += [f"const float set_{k} = float({k});\n#undef {k}" for k in keys]
    for i, (_, l) in enumerate(LOOKS):
        out.append(f"#{'el' if i else ''}if lookPreset == {i}")
        out += [f"#define {k} " + (f"(set_{k} * {fmt(float(l[k]))})" if k in l else f"set_{k}") for k in keys]
    out.append("#endif")
    # (Iris only offers an on/off option that some #ifdef asks about)
    out += [f"#ifdef {n}\n#endif" for n, k, *_ in OPTS if k == "bool"]
    (SH / "lib/settings.glsl").write_text("\n".join(out) + "\n", newline="\n")

def properties():
    keys = sorted({k for _, _, p in PROFILES for k in p})
    default = {n: d for n, _, d, _ in OPTS}
    L = []
    for key, _, p in PROFILES:
        vals = []
        for k in keys:
            v = p.get(k, default[k])
            vals.append(("" if v else "!") + k if isinstance(v, bool) else f"{k}={fmt(v)}")
        L.append(f"profile.{key}=" + " ".join(vals))
    high = next(p for k, _, p in PROFILES if k == "HIGH")
    assert all(default[k] == v for k, v in high.items()), [k for k, v in high.items() if default[k] != v]
    L.append("screen=<profile> lookPreset acid patternStyle [PERFORMANCE] [ACID] [LIGHT] [SKY] [CAMERA] [COLOUR]")
    L.append("screen.columns=2")
    for k, names in SCREENS.items(): L.append(f"screen.{k}=" + " ".join(names))
    L.append("sliders=" + " ".join(n for n, k, _, v in OPTS if v and not isinstance(v, dict)))
    head = (ROOT / "tools/shaders.properties.in").read_text()
    (SH / "shaders.properties").write_text(head.replace("@MENUS@", "\n".join(L)), newline="\n")
    lang = LANG + [f"profile.{k}={t}" for k, t, _ in PROFILES] + ["profile.comment=Performance: how fast it runs, not how it looks (that is Look). Potato is for the slowest computers. Custom: you changed something under Performance yourself."]
    (SH / "lang/en_us.lang").write_text("\n".join(lang) + "\n", newline="\n")

# program file name -> (source in shaders/program, extra defines, stages)
VF = ("vsh", "fsh")
P = {}
def gb(name, *defs): P["gbuffers_" + name] = ("gbuffers", defs, VF)
gb("terrain", "GB_TERRAIN"); gb("entities", "GB_ENTITY"); gb("entities_glowing", "GB_ENTITY"); gb("block", "GB_ENTITY", "GB_BLOCK")
gb("hand", "GB_ENTITY", "GB_HAND"); gb("textured", "GB_PARTICLE"); gb("textured_lit", "GB_PARTICLE")
gb("entities_translucent", "GB_ENTITY", "GB_LATE"); gb("block_translucent", "GB_ENTITY", "GB_BLOCK", "GB_LATE"); gb("particles_translucent", "GB_PARTICLE", "GB_LATE")
gb("spidereyes", "GB_ENTITY", "GB_GLOW", "GB_LATE"); gb("beaconbeam", "GB_ENTITY", "GB_GLOW", "GB_BEAM")
gb("basic", "GB_BASIC"); gb("line", "GB_BASIC", "GB_LATE"); gb("lightning", "GB_BASIC", "GB_GLOW", "GB_LATE")
for n in ("armor_glint", "damagedblock"): P["gbuffers_" + n] = ("overlay", ("OV_" + n.upper(),), VF)
P["gbuffers_weather"] = ("weather", (), VF)
for n in ("skybasic", "skytextured", "clouds"): P["gbuffers_" + n] = ("nothing", (), VF)
P["gbuffers_water"] = ("water", (), VF); P["gbuffers_hand_water"] = ("water", ("GB_HAND",), VF)
P["dh_terrain"] = ("dh", (), VF); P["dh_water"] = ("dh", ("DH_WATER",), VF); P["dh_generic"] = ("dh", ("DH_GENERIC",), VF)
P["shadow"] = ("shadow", (), VF)
P["begin"] = ("state", (), ("csh",)); P["begin1"] = ("fractalclock", (), ("csh",)); P["begin2"] = ("fractal", (), ("csh",))
P["shadowcomp"] = ("floodfill", (), ("csh",)); P["shadowcomp1"] = ("lamps", (), ("csh",)); P["shadowcomp2"] = ("lamplists", (), ("csh",)); P["shadowcomp3"] = ("probes", (), ("csh",))
P["prepare"] = ("air", (), ("csh",)); P["prepare1"] = ("dome", (), ("csh",)); P["prepare2"] = ("ambient", (), ("csh",)); P["prepare3"] = ("cloudmap", (), ("csh",))
P["deferred"] = ("clouds", (), VF); P["deferred1"] = ("corners", (), VF); P["deferred2"] = ("light", (), VF); P["deferred3"] = ("reflect", (), VF)
P["composite"] = ("fog", (), VF); P["composite1"] = ("translucent", (), VF); P["composite2"] = ("taa", (), VF)
P["composite3"] = ("focus", (), VF); P["composite4"] = ("motion", (), VF); P["composite5"] = ("tracers", (), VF + ("csh",))
P["composite6"] = ("melt", (), VF); P["composite7"] = ("prefilter", (), VF)
for i in range(4): P[f"composite{8+i}"] = ("bloomchain", (f"FROM colortex{11+i}", f"BLOOM_TARGET {12+i}"), VF)
for i in range(4): P[f"composite{12+i}"] = ("bloomchain", (f"FROM colortex{15-i}", f"TO colortex{14-i}", f"BLOOM_TARGET {14-i}", "BLOOM_UP"), VF)
P["composite16"] = ("eyelids", (), VF); P["composite17"] = ("finish", (), VF); P["final"] = ("final", (), VF)

def wrappers():
    for d, dim in (("world0", "DIM_OVERWORLD"), ("world-1", "DIM_NETHER"), ("world1", "DIM_END")):
        p = SH / d
        if p.exists(): shutil.rmtree(p)   # (only generated files live there)
        p.mkdir()
        for name, (src, defs, stages) in P.items():
            for st in stages:
                s = "exposure" if (src, st) == ("tracers", "csh") else src
                t = ["#version 430 compatibility", f"#define {dim}", f"#define {st.upper()}"] + [f"#define {x}" for x in defs]
                # (the target comment must be spelled out for each buffer: Iris reads it before macros)
                if src == "bloomchain" and st == "fsh":
                    t.append(f"/* RENDERTARGETS: {[x for x in defs if x.startswith('BLOOM_TARGET')][0].split()[1]} */")
                if src == "gbuffers" and st == "fsh": t.append(f"/* RENDERTARGETS: 1,2,3,4{',0' if 'GB_LATE' in defs else ''} */")
                (p / f"{name}.{st}").write_text("\n".join(t) + f'\n#include "/program/{s}.glsl"\n', newline="\n")

def pack():
    out = ROOT / "dist"; out.mkdir(exist_ok=True)
    with zipfile.ZipFile(out / "Acid Burn.zip", "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(SH.rglob("*")):
            if f.is_file(): z.write(f, f.relative_to(ROOT).as_posix())
        for n in ("README.md", "LICENSE"): z.write(ROOT / n, n)

if __name__ == "__main__":
    effects.main(); settings(); properties(); wrappers(); pack()
    print(len(OPTS), "settings,", len(P) * 3, "programs")
