"""Builds the helper mod (mod/ -> dist/acidburn-helper-<version>.jar) with nothing but a JDK and jars Prism has. One jar for every
version of the game, for Fabric, Quilt and NeoForge: it is compiled against Iris and the loaders only, never against the game.
    python tools/build_mod.py <prism folder> <an instance with Iris>"""
import pathlib, subprocess, sys, tempfile, zipfile, json, os
ROOT = pathlib.Path(__file__).resolve().parent.parent
prism, inst = pathlib.Path(sys.argv[1]), sys.argv[2]
VERSION, OLDEST = "1.1.0", "1.20.1"
ABOUT = "Tells shader packs which potion effects you have, and at what level. Made for Acid Burn. Changes nothing else."
SOURCE = "https://github.com/snca1/acid-burn"
lib = prism / "libraries"
newest = lambda pattern: max(lib.rglob(pattern), key=lambda p: p.stat().st_mtime)
cp = [*(prism / "instances" / inst / "minecraft/mods").glob("iris*.jar"), newest("sponge-mixin-*.jar"), newest("joml-*.jar"), newest("fancymodloader/loader/*/loader-*.jar")]
src = [str(p) for p in (ROOT / "mod/src").rglob("*.java")]
toml = f"""modLoader = "javafml"
loaderVersion = "[1,)"
license = "GPL-3.0-only"
[[mods]]
modId = "acidburn_helper"
version = "{VERSION}"
displayName = "acidburn-helper"
displayURL = "{SOURCE}"
description = "{ABOUT}"
[[mixins]]
config = "acidburn_helper.mixins.json"
[[dependencies.acidburn_helper]]
modId = "iris"
type = "required"
versionRange = "[1.7,)"
ordering = "NONE"
side = "CLIENT"
"""
with tempfile.TemporaryDirectory() as t:
    javac = prism / "java/java-runtime-epsilon/bin/javac.exe"
    r = subprocess.run([str(javac), "-proc:none", "--release", "17", "-Xlint:-options", "-cp", os.pathsep.join(map(str, cp)), "-d", t, *src], capture_output=True, text=True)
    print((r.stdout + r.stderr)[-3000:]); r.check_returncode()
    out = ROOT / f"dist/acidburn-helper-{VERSION}.jar"
    meta = dict(schemaVersion=1, id="acidburn-helper", version=VERSION, name="acidburn-helper", description=ABOUT, license="GPL-3.0-only", contact=dict(sources=SOURCE),
        environment="client", mixins=["acidburn_helper.mixins.json"], depends=dict(minecraft=f">={OLDEST}", iris=">=1.7"))
    mix = dict(required=False, minVersion="0.8", package="acidburnhelper.mixin", compatibilityLevel="JAVA_17", client=["IrisUniformsMixin"], injectors=dict(defaultRequire=0))
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        # (names of the game are looked up while it runs, so there is nothing in here for Fabric to translate)
        z.writestr("META-INF/MANIFEST.MF", "Manifest-Version: 1.0\r\nFabric-Mapping-Namespace: official\r\n\r\n")
        z.writestr("fabric.mod.json", json.dumps(meta, indent=2)); z.writestr("acidburn_helper.mixins.json", json.dumps(mix, indent=2))
        z.writestr("META-INF/neoforge.mods.toml", toml)
        z.write(ROOT / "LICENSE", "LICENSE")
        for p in sorted(pathlib.Path(t).rglob("*.class")): z.write(p, p.relative_to(t).as_posix())
print(out.name, out.stat().st_size, "bytes")
