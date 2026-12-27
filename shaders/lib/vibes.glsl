// lib/vibes.glsl: every kind of place has a mood of its own. Only program/state.glsl reads this: it blends
// from one to the next while you travel, and lib/uniforms.glsl says what the numbers are (vibe[0..6]).
uniform int biome, biome_category;
uniform float temperature;
// (a biome or category this version of the game doesn't have: a number nothing has)
#ifndef BIOME_CHERRY_GROVE
#define BIOME_CHERRY_GROVE -99
#endif
#ifndef BIOME_BIRCH_FOREST
#define BIOME_BIRCH_FOREST -99
#endif
#ifndef BIOME_OLD_GROWTH_BIRCH_FOREST
#define BIOME_OLD_GROWTH_BIRCH_FOREST -99
#endif
#ifndef BIOME_FLOWER_FOREST
#define BIOME_FLOWER_FOREST -99
#endif
#ifndef BIOME_DARK_FOREST
#define BIOME_DARK_FOREST -99
#endif
#ifndef BIOME_PALE_GARDEN
#define BIOME_PALE_GARDEN -99
#endif
#ifndef BIOME_GROVE
#define BIOME_GROVE -99
#endif
#ifndef BIOME_SNOWY_SLOPES
#define BIOME_SNOWY_SLOPES -99
#endif
#ifndef BIOME_FROZEN_PEAKS
#define BIOME_FROZEN_PEAKS -99
#endif
#ifndef BIOME_JAGGED_PEAKS
#define BIOME_JAGGED_PEAKS -99
#endif
#ifndef BIOME_STONY_PEAKS
#define BIOME_STONY_PEAKS -99
#endif
#ifndef BIOME_MEADOW
#define BIOME_MEADOW -99
#endif
#ifndef BIOME_SNOWY_TAIGA
#define BIOME_SNOWY_TAIGA -99
#endif
#ifndef BIOME_FROZEN_OCEAN
#define BIOME_FROZEN_OCEAN -99
#endif
#ifndef BIOME_DEEP_FROZEN_OCEAN
#define BIOME_DEEP_FROZEN_OCEAN -99
#endif
#ifndef BIOME_FROZEN_RIVER
#define BIOME_FROZEN_RIVER -99
#endif
#ifndef BIOME_SNOWY_BEACH
#define BIOME_SNOWY_BEACH -99
#endif
#ifndef BIOME_SNOWY_PLAINS
#define BIOME_SNOWY_PLAINS -99
#endif
#ifndef BIOME_ICE_SPIKES
#define BIOME_ICE_SPIKES -99
#endif
#ifndef BIOME_MANGROVE_SWAMP
#define BIOME_MANGROVE_SWAMP -99
#endif
#ifndef BIOME_LUSH_CAVES
#define BIOME_LUSH_CAVES -99
#endif
#ifndef BIOME_DRIPSTONE_CAVES
#define BIOME_DRIPSTONE_CAVES -99
#endif
#ifndef BIOME_DEEP_DARK
#define BIOME_DEEP_DARK -99
#endif
#ifndef BIOME_SULFUR_CAVES
#define BIOME_SULFUR_CAVES -99
#endif
#ifndef BIOME_ICE_CAVES
#define BIOME_ICE_CAVES -99
#endif
#ifndef BIOME_WARM_OCEAN
#define BIOME_WARM_OCEAN -99
#endif
#ifndef BIOME_LUKEWARM_OCEAN
#define BIOME_LUKEWARM_OCEAN -99
#endif
#ifndef BIOME_DEEP_LUKEWARM_OCEAN
#define BIOME_DEEP_LUKEWARM_OCEAN -99
#endif
#ifndef BIOME_CRIMSON_FOREST
#define BIOME_CRIMSON_FOREST -99
#endif
#ifndef BIOME_WARPED_FOREST
#define BIOME_WARPED_FOREST -99
#endif
#ifndef BIOME_SOUL_SAND_VALLEY
#define BIOME_SOUL_SAND_VALLEY -99
#endif
#ifndef BIOME_BASALT_DELTAS
#define BIOME_BASALT_DELTAS -99
#endif
#ifndef BIOME_SUNFLOWER_PLAINS
#define BIOME_SUNFLOWER_PLAINS -99
#endif
#ifndef CAT_TAIGA
#define CAT_TAIGA -99
#endif
#ifndef CAT_EXTREME_HILLS
#define CAT_EXTREME_HILLS -99
#endif
#ifndef CAT_JUNGLE
#define CAT_JUNGLE -99
#endif
#ifndef CAT_MESA
#define CAT_MESA -99
#endif
#ifndef CAT_PLAINS
#define CAT_PLAINS -99
#endif
#ifndef CAT_SAVANNA
#define CAT_SAVANNA -99
#endif
#ifndef CAT_ICY
#define CAT_ICY -99
#endif
#ifndef CAT_THE_END
#define CAT_THE_END -99
#endif
#ifndef CAT_BEACH
#define CAT_BEACH -99
#endif
#ifndef CAT_FOREST
#define CAT_FOREST -99
#endif
#ifndef CAT_OCEAN
#define CAT_OCEAN -99
#endif
#ifndef CAT_DESERT
#define CAT_DESERT -99
#endif
#ifndef CAT_RIVER
#define CAT_RIVER -99
#endif
#ifndef CAT_SWAMP
#define CAT_SWAMP -99
#endif
#ifndef CAT_MUSHROOM
#define CAT_MUSHROOM -99
#endif
#ifndef CAT_NETHER
#define CAT_NETHER -99
#endif
#ifndef CAT_MOUNTAIN
#define CAT_MOUNTAIN -99
#endif
#ifndef CAT_UNDERGROUND
#define CAT_UNDERGROUND -99
#endif
const int V_PLAINS = 0, V_FOREST = 1, V_BLOSSOM = 2, V_DARKWOOD = 3, V_PALE = 4, V_TAIGA = 5, V_SNOW = 6, V_JUNGLE = 7, V_SWAMP = 8, V_MUSHROOM = 9, V_DESERT = 10, V_SAVANNA = 11, V_MESA = 12, V_OCEAN = 13, V_REEF = 14, V_SHORE = 15, V_HEIGHTS = 16, V_CAVE = 17, V_LUSH = 18, V_DRIP = 19, V_DEEP = 20, V_SULFUR = 21, V_NETHER = 22, V_CRIMSON = 23, V_WARPED = 24, V_SOUL = 25, V_BASALT = 26, V_END = 27;

// what place this is. The named biomes first, then the kind of biome, then (for the biomes of mods) how hot it is
int vibeHere() {
#ifdef DIM_NETHER
    if (biome == BIOME_CRIMSON_FOREST) return V_CRIMSON;
    if (biome == BIOME_WARPED_FOREST) return V_WARPED;
    if (biome == BIOME_SOUL_SAND_VALLEY) return V_SOUL;
    if (biome == BIOME_BASALT_DELTAS) return V_BASALT;
    return V_NETHER;
#elif defined DIM_END
    return V_END;
#else
    if (biome == BIOME_DEEP_DARK) return V_DEEP;
    if (biome == BIOME_LUSH_CAVES) return V_LUSH;
    if (biome == BIOME_DRIPSTONE_CAVES) return V_DRIP;
    if (biome == BIOME_SULFUR_CAVES) return V_SULFUR;
    if (biome == BIOME_PALE_GARDEN) return V_PALE;
    if (biome == BIOME_DARK_FOREST) return V_DARKWOOD;
    if (biome == BIOME_CHERRY_GROVE || biome == BIOME_FLOWER_FOREST) return V_BLOSSOM;
    if (biome == BIOME_GROVE || biome == BIOME_SNOWY_SLOPES || biome == BIOME_FROZEN_PEAKS || biome == BIOME_JAGGED_PEAKS || biome == BIOME_SNOWY_TAIGA || biome == BIOME_FROZEN_OCEAN || biome == BIOME_DEEP_FROZEN_OCEAN || biome == BIOME_FROZEN_RIVER || biome == BIOME_SNOWY_BEACH || biome == BIOME_SNOWY_PLAINS || biome == BIOME_ICE_SPIKES || biome == BIOME_ICE_CAVES) return V_SNOW;
    if (biome == BIOME_WARM_OCEAN || biome == BIOME_LUKEWARM_OCEAN || biome == BIOME_DEEP_LUKEWARM_OCEAN) return V_REEF;
    if (biome == BIOME_STONY_PEAKS) return V_HEIGHTS;
    if (biome == BIOME_MANGROVE_SWAMP) return V_SWAMP;
    if (biome == BIOME_MEADOW || biome == BIOME_SUNFLOWER_PLAINS) return V_PLAINS;
    if (biome_category == CAT_ICY) return V_SNOW;
    if (biome_category == CAT_TAIGA) return V_TAIGA;
    if (biome_category == CAT_JUNGLE) return V_JUNGLE;
    if (biome_category == CAT_MESA) return V_MESA;
    if (biome_category == CAT_SAVANNA) return V_SAVANNA;
    if (biome_category == CAT_DESERT) return V_DESERT;
    if (biome_category == CAT_SWAMP) return V_SWAMP;
    if (biome_category == CAT_MUSHROOM) return V_MUSHROOM;
    if (biome_category == CAT_OCEAN) return V_OCEAN;
    if (biome_category == CAT_RIVER) return V_SHORE;
    if (biome_category == CAT_BEACH) return V_SHORE;
    if (biome_category == CAT_FOREST) return V_FOREST;
    if (biome_category == CAT_EXTREME_HILLS) return V_HEIGHTS;
    if (biome_category == CAT_MOUNTAIN) return V_HEIGHTS;
    if (biome_category == CAT_UNDERGROUND) return V_CAVE;
    if (temperature < 0.15) return V_SNOW;
    if (temperature > 1.5) return V_DESERT;
    return V_PLAINS;
#endif
}

const vec4 vibeTable[196] = vec4[196](
    // plains: soft gold and sky blue, pollen on the wind
    vec4(0.78, 0.62, 0.18, 0.25), vec4(0.25, 0.6, 0.72, 0.0), vec4(0.62, 0.62, 0.42, 0.0008), vec4(0.025, 0.0, 0.0, 0.0),
    vec4(1.0, 1.0, 1.0, 1.0), vec4(1.0, 0.85, 0.35, 0.3), vec4(0.35, 0.05, 0.1, 1.0),
    // forest: emerald and amber, fireflies
    vec4(0.2, 0.7, 0.32, 0.45), vec4(0.82, 0.58, 0.14, 0.0), vec4(0.42, 0.68, 0.36, 0.0025), vec4(0.03333, 0.0, 0.0, 0.0),
    vec4(1.1, 1.1, 1.0, 1.05), vec4(0.75, 1.0, 0.25, 0.55), vec4(0.12, 0.05, 0.08, 0.9),
    // blossom: rose and pearl, petals of light coming down
    vec4(0.95, 0.4, 0.62, 0.6), vec4(0.7, 0.62, 0.88, 0.0), vec4(0.9, 0.55, 0.7, 0.0028), vec4(0.01667, 0.0, 0.0, 0.0),
    vec4(1.1, 1.5, 1.1, 1.1), vec4(1.0, 0.45, 0.7, 0.8), vec4(0.35, -0.35, 0.15, 0.8),
    // darkwood: violet under black green, thick and slow
    vec4(0.46, 0.2, 0.78, 0.65), vec4(0.1, 0.56, 0.36, 0.0), vec4(0.34, 0.28, 0.52, 0.0065), vec4(0.025, 0.001, 0.0, 0.0),
    vec4(1.3, 1.6, 1.3, 1.2), vec4(0.6, 0.3, 1.0, 0.6), vec4(0.08, 0.06, 0.05, 0.75),
    // pale: the colour drains away and everything lingers
    vec4(0.56, 0.56, 0.55, 0.92), vec4(0.42, 0.44, 0.47, 0.0), vec4(0.62, 0.63, 0.64, 0.0085), vec4(0.02222, 0.0004, 0.0, 0.0),
    vec4(1.4, 2.2, 1.5, 1.1), vec4(0.9, 0.92, 1.0, 0.35), vec4(0.05, -0.05, 0.05, 0.5),
    // taiga: teal and pine, cold banks of mist
    vec4(0.1, 0.56, 0.52, 0.5), vec4(0.3, 0.4, 0.78, 0.3), vec4(0.4, 0.6, 0.62, 0.0038), vec4(0.02857, 0.0, 0.0, 0.35),
    vec4(0.95, 1.2, 1.0, 1.0), vec4(0.45, 1.0, 0.85, 0.3), vec4(0.2, 0.0, 0.1, 0.85),
    // snow: ice blue crystals, glitter, northern lights
    vec4(0.45, 0.72, 0.98, 0.65), vec4(0.68, 0.52, 0.95, 1.0), vec4(0.68, 0.82, 1.0, 0.0032), vec4(0.01429, 0.0, 0.0, 1.0),
    vec4(0.75, 1.6, 0.8, 1.1), vec4(0.75, 0.92, 1.0, 0.9), vec4(0.3, -0.45, 0.2, 0.65),
    // jungle: electric lime and magenta, everything alive
    vec4(0.45, 0.92, 0.12, 0.6), vec4(0.9, 0.18, 0.62, 0.0), vec4(0.42, 0.78, 0.34, 0.0045), vec4(0.02222, 0.0, 0.1, 0.0),
    vec4(1.4, 1.1, 1.25, 1.35), vec4(0.6, 1.0, 0.2, 0.75), vec4(0.1, 0.22, 0.1, 1.35),
    // swamp: poison green and purple, mist round your legs
    vec4(0.42, 0.72, 0.12, 0.7), vec4(0.55, 0.18, 0.7, 0.0), vec4(0.45, 0.62, 0.25, 0.012), vec4(0.11111, 0.0006, 0.0, 0.0),
    vec4(1.55, 1.8, 1.8, 1.15), vec4(0.45, 1.0, 0.3, 0.7), vec4(0.06, 0.08, 0.05, 0.7),
    // mushroom: every colour at once, spores
    vec4(0.9, 0.25, 0.65, 0.15), vec4(0.25, 0.6, 0.95, 0.0), vec4(0.8, 0.42, 0.75, 0.004), vec4(0.02, 0.0005, 0.0, 0.3),
    vec4(1.7, 2.0, 1.7, 1.6), vec4(1.0, 0.5, 0.9, 1.0), vec4(0.1, 0.3, 0.12, 1.45),
    // desert: orange and turquoise, blowing sand, hot air
    vec4(0.98, 0.52, 0.14, 0.6), vec4(0.1, 0.62, 0.66, 1.0), vec4(0.92, 0.7, 0.42, 0.0034), vec4(0.03333, 0.0, 1.0, 0.0),
    vec4(1.0, 1.0, 1.3, 1.05), vec4(1.0, 0.75, 0.35, 0.35), vec4(1.6, 0.05, 0.5, 0.9),
    // savanna: amber and crimson, dry haze
    vec4(0.92, 0.6, 0.14, 0.5), vec4(0.8, 0.22, 0.24, 0.6), vec4(0.86, 0.66, 0.38, 0.0018), vec4(0.025, 0.0, 0.5, 0.0),
    vec4(1.05, 1.0, 1.15, 1.0), vec4(1.0, 0.7, 0.25, 0.35), vec4(0.7, 0.05, 0.25, 1.0),
    // mesa: layers of rust, plum and teal
    vec4(0.92, 0.34, 0.14, 0.65), vec4(0.14, 0.52, 0.6, 0.9), vec4(0.88, 0.5, 0.34, 0.0022), vec4(0.01429, 0.0, 0.7, 0.0),
    vec4(1.2, 1.2, 1.3, 1.25), vec4(1.0, 0.45, 0.2, 0.3), vec4(0.9, 0.05, 0.3, 0.95),
    // ocean: deep blue and aqua, long swells
    vec4(0.1, 0.45, 0.92, 0.55), vec4(0.12, 0.78, 0.72, 0.0), vec4(0.42, 0.62, 0.82, 0.0024), vec4(0.03333, 0.0, 0.0, 0.15),
    vec4(1.25, 1.3, 1.2, 1.0), vec4(0.4, 0.8, 1.0, 0.25), vec4(0.5, 0.05, 0.25, 0.85),
    // reef: coral and turquoise
    vec4(0.98, 0.45, 0.36, 0.55), vec4(0.08, 0.76, 0.74, 0.0), vec4(0.48, 0.78, 0.8, 0.0014), vec4(0.03333, 0.0, 0.15, 0.0),
    vec4(1.25, 1.3, 1.2, 1.15), vec4(1.0, 0.6, 0.5, 0.35), vec4(0.35, 0.05, 0.2, 1.05),
    // shore: aqua and sand
    vec4(0.2, 0.7, 0.76, 0.35), vec4(0.86, 0.72, 0.4, 0.0), vec4(0.62, 0.74, 0.76, 0.0014), vec4(0.04, 0.0, 0.1, 0.0),
    vec4(1.05, 1.05, 1.0, 1.0), vec4(0.6, 0.95, 1.0, 0.25), vec4(0.5, 0.03, 0.2, 0.95),
    // heights: rose dawn on cold blue, thin air
    vec4(0.5, 0.6, 0.95, 0.45), vec4(0.92, 0.55, 0.62, 0.7), vec4(0.66, 0.74, 0.92, 0.0012), vec4(0.00625, 0.0, 0.0, 0.6),
    vec4(0.85, 1.25, 0.8, 1.0), vec4(0.85, 0.9, 1.0, 0.3), vec4(0.9, 0.1, 0.4, 0.8),
    // cave: amethyst in the dark
    vec4(0.44, 0.26, 0.86, 0.55), vec4(0.16, 0.56, 0.8, 0.4), vec4(0.36, 0.32, 0.62, 0.006), vec4(0.0025, 0.0012, 0.0, 0.0),
    vec4(1.1, 1.4, 1.1, 1.1), vec4(0.55, 0.5, 1.0, 0.35), vec4(0.04, 0.05, 0.03, 0.8),
    // lush: glowing green and pink, spores rising
    vec4(0.32, 0.86, 0.32, 0.65), vec4(0.95, 0.4, 0.7, 0.0), vec4(0.36, 0.72, 0.38, 0.0065), vec4(0.0025, 0.0035, 0.0, 0.0),
    vec4(1.35, 1.4, 1.3, 1.3), vec4(0.6, 1.0, 0.4, 1.0), vec4(0.06, 0.2, 0.05, 1.05),
    // drip: amber and iron, falling drops of light
    vec4(0.86, 0.52, 0.22, 0.6), vec4(0.42, 0.28, 0.22, 0.8), vec4(0.62, 0.46, 0.34, 0.0055), vec4(0.0025, 0.001, 0.0, 0.0),
    vec4(1.0, 1.3, 1.6, 1.1), vec4(1.0, 0.6, 0.3, 0.45), vec4(0.02, -0.6, 0.02, 0.8),
    // deep: black and cyan, one very slow heart
    vec4(0.04, 0.44, 0.56, 0.9), vec4(0.05, 0.16, 0.36, 0.0), vec4(0.06, 0.34, 0.44, 0.011), vec4(0.0025, 0.003, 0.0, 0.0),
    vec4(1.6, 2.6, 1.8, 1.35), vec4(0.1, 0.9, 1.0, 0.6), vec4(0.02, 0.04, 0.02, 0.4),
    // sulfur: sharp yellow and green
    vec4(0.9, 0.86, 0.12, 0.7), vec4(0.36, 0.72, 0.2, 0.5), vec4(0.72, 0.72, 0.22, 0.01), vec4(0.0025, 0.0025, 0.4, 0.0),
    vec4(1.4, 1.4, 1.6, 1.25), vec4(1.0, 0.95, 0.3, 0.7), vec4(0.08, 0.18, 0.05, 1.1),
    // nether: red and orange, embers going up
    vec4(0.98, 0.3, 0.08, 0.7), vec4(0.92, 0.62, 0.1, 0.3), vec4(0.95, 0.34, 0.12, 0.006), vec4(0.0025, 0.006, 0.8, 0.0),
    vec4(1.3, 1.2, 1.5, 1.2), vec4(1.0, 0.42, 0.08, 0.9), vec4(0.15, 0.9, 0.1, 1.15),
    // crimson: blood and hot pink, thick with spores
    vec4(0.92, 0.1, 0.16, 0.75), vec4(0.96, 0.3, 0.62, 0.0), vec4(0.85, 0.16, 0.2, 0.0085), vec4(0.0025, 0.008, 0.4, 0.0),
    vec4(1.5, 1.5, 1.6, 1.4), vec4(1.0, 0.2, 0.3, 1.0), vec4(0.1, 0.15, 0.1, 1.25),
    // warped: cyan and violet, upside down
    vec4(0.06, 0.8, 0.72, 0.75), vec4(0.55, 0.2, 0.9, 0.0), vec4(0.12, 0.62, 0.62, 0.0085), vec4(0.0025, 0.007, 0.2, 0.0),
    vec4(1.65, 1.7, 1.7, 1.4), vec4(0.2, 1.0, 0.85, 0.95), vec4(-0.1, 0.25, -0.1, 0.95),
    // soul: ghost blue, slow, nothing lets go
    vec4(0.22, 0.56, 0.8, 0.85), vec4(0.52, 0.7, 0.74, 0.2), vec4(0.26, 0.52, 0.66, 0.015), vec4(0.0025, 0.008, 0.2, 0.0),
    vec4(1.2, 2.5, 1.7, 1.1), vec4(0.35, 0.8, 1.0, 0.7), vec4(0.25, 0.1, 0.2, 0.55),
    // basalt: ash, violet and a red glow
    vec4(0.56, 0.44, 0.66, 0.75), vec4(0.84, 0.26, 0.16, 1.0), vec4(0.46, 0.4, 0.48, 0.013), vec4(0.0025, 0.005, 0.5, 0.0),
    vec4(1.1, 1.3, 1.3, 1.2), vec4(0.9, 0.85, 0.95, 1.0), vec4(0.8, -0.5, 0.5, 0.8),
    // end: violet and sick yellow green, out of time
    vec4(0.6, 0.24, 0.92, 0.75), vec4(0.76, 0.88, 0.32, 1.0), vec4(0.5, 0.3, 0.72, 0.0042), vec4(0.0025, 0.003, 0.0, 1.0),
    vec4(1.25, 2.0, 1.4, 1.3), vec4(0.8, 0.45, 1.0, 0.6), vec4(0.1, 0.12, -0.1, 0.6));
