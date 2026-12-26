"""Compiles and links every program on this computer's graphics driver, without Minecraft.
    python tools/check.py [option=value ...] [+FLAG] [-FLAG] [+DISTANT_HORIZONS]      (needs: pip install moderngl)
"""
import pathlib, re, sys
import moderngl
SH = pathlib.Path(__file__).resolve().parent.parent / "shaders"
MC = """#define MC_VERSION 12108
#define IS_IRIS
#define MC_HAND_DEPTH 0.125
#define MC_NORMAL_MAP
#define MC_SPECULAR_MAP
#define MC_RENDER_STAGE_TERRAIN_SOLID 8
#define MC_RENDER_STAGE_TERRAIN_CUTOUT_MIPPED 9
#define MC_RENDER_STAGE_TERRAIN_CUTOUT 10
#define MC_RENDER_STAGE_TERRAIN_TRANSLUCENT 17
#define IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
"""
DH = "#define DISTANT_HORIZONS\n" + "".join(f"#define DH_BLOCK_{n} {i}\n" for i, n in enumerate(
    "UNKNOWN LEAVES STONE WOOD METAL DIRT LAVA DEEPSLATE SNOW SAND TERRACOTTA NETHER_STONE WATER GRASS AIR ILLUMINATED".split()))
over = dict(a.split("=") for a in sys.argv[1:] if "=" in a)
flags = {a[1:]: a[0] == "+" for a in sys.argv[1:] if a[0] in "+-"}
def load(f):
    out = []
    for i, l in enumerate(f.read_text(encoding="utf8").split("\n"), 1):
        m = re.match(r'\s*#include "(.+)"', l)
        if m: out.append(load(SH / m[1].lstrip("/"))); continue
        m = re.match(r"(//)?#define (\w+)(?: (\S+) // \[)?", l)
        if f.name == "settings.glsl" and m:
            if m[2] in over: l = f"#define {m[2]} {over[m[2]]}"
            elif m[2] in flags: l = ("" if flags[m[2]] else "//") + f"#define {m[2]}"
        out.append(l)
    return "\n".join(out)
def source(f):
    rest = load(f).split("#version 430 compatibility", 1)[1]
    far = f.name.startswith("dh_")  # (these only run with Distant Horizons; Iris declares dhMaterialId itself)
    head = MC + (DH if far or flags.get("DISTANT_HORIZONS") else "") + ("in int dhMaterialId;\n" if far and f.suffix == ".vsh" else "")
    return "#version 430 compatibility\n" + head + rest + "\n"
# (NVIDIA lets a function have the name of one that GLSL itself has; AMD refuses the whole program)
OWN = """radians degrees sin cos tan asin acos atan sinh cosh tanh asinh acosh atanh pow exp log exp2 log2 sqrt inversesqrt abs sign floor
trunc round roundEven ceil fract mod modf min max clamp mix step smoothstep isnan isinf fma frexp ldexp length distance dot cross normalize
ftransform faceforward reflect refract matrixCompMult outerProduct transpose determinant inverse any all not texture textureLod textureGrad
textureGather texelFetch textureSize dFdx dFdy fwidth noise1 noise2 noise3 noise4 shadow1D shadow2D barrier""".split()
clash = [f"{f.relative_to(SH)}: {m[1]}" for f in SH.glob("*/*.glsl") for m in re.finditer(r"(?m)^(?:void|float|int|bool|[iu]?vec[234]|mat[234])\s+(\w+)\(", f.read_text(encoding="utf8")) if m[1] in OWN]
if clash: sys.exit("these functions have the name of one GLSL has itself, which AMD doesn't allow: " + ", ".join(clash))
ctx = moderngl.create_standalone_context(require=430)
bad = n = 0
seen = {}
for f in sorted(SH.glob("world*/*.[fc]sh")):
    n += 1
    try:
        s = source(f)
        if f.suffix == ".csh": ctx.compute_shader(s).release()
        else: ctx.program(vertex_shader=source(f.with_suffix(".vsh")), fragment_shader=s).release()
    except Exception as e:
        bad += 1
        vs = "" if f.suffix == ".csh" else source(f.with_suffix(".vsh"))
        t, part = "", s
        for l in str(e).split("\n"):
            if l.startswith("vertex_shader"): part = vs
            if l.startswith("fragment_shader"): part = s
            m = re.search(r"\((\d+)\)\s*:\s*error (.*)", l)
            if m: t += f"  {m[2]}\n      > {part.split(chr(10))[int(m[1]) - 1].strip()[:150]}\n"
            elif "error" in l.lower(): t += "  " + l + "\n"
        t = t[:1500] or str(e)[:600]
        if t not in seen: print(f.relative_to(SH)); print(t)
        seen[t] = 1
print(" ".join(sys.argv[1:]) or "defaults", f": {n - bad} of {n} programs compile and link")
sys.exit(bad > 0)
