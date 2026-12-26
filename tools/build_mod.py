"""Builds the companion mod (mod/ -> dist/acid-effects-<version>.jar) with nothing but a JDK and the jars Prism has.
    python tools/build_mod.py <prism folder> <instance>"""
import pathlib, subprocess, sys, tempfile, zipfile, json, os
ROOT = pathlib.Path(__file__).resolve().parent.parent
prism, inst = pathlib.Path(sys.argv[1]), sys.argv[2]
VERSION = "1.0.0"
lib = prism / "libraries"
game = json.loads((prism / "instances" / inst / "mmc-pack.json").read_text())
mc = next(c["version"] for c in game["components"] if c["uid"] == "net.minecraft")
skip = ("minecraft-", "forge", "neoform", "client-", "mergetool")  # (other versions of the game)
rest = [p for p in lib.rglob("*.jar") if "natives" not in p.name and not p.name.startswith(skip) and "forge" not in p.as_posix()]
rest.sort(key=lambda p: p.stat().st_mtime, reverse=True)  # (the newest of each comes first)
cp = [next(lib.rglob(f"minecraft-{mc}-client.jar")), *(prism / "instances" / inst / "minecraft/mods").glob("iris*.jar"), *rest]
src = [str(p) for p in (ROOT / "mod/src").rglob("*.java")]
with tempfile.TemporaryDirectory() as t:
    javac = prism / "java/java-runtime-epsilon/bin/javac.exe"
    args = pathlib.Path(t) / "args"
    args.write_text('-cp "' + os.pathsep.join(p.as_posix() for p in cp) + '"')  # (too long for a command line)
    r = subprocess.run([str(javac), "-proc:none", "--release", "21", "-Xlint:-options", "-d", t, f"@{args}", *src], capture_output=True, text=True)
    print((r.stdout + r.stderr)[-3000:]); r.check_returncode()
    out = ROOT / f"dist/acid-effects-{VERSION}+mc{mc}.jar"
    meta = dict(schemaVersion=1, id="acid_effects", version=VERSION, name="Acid Effects", description="Tells shader packs which potion effects you have, and at what level. Made for AcidMC Shader. Changes nothing else.",
        license="GPL-3.0-only", contact=dict(sources="https://github.com/snca1/acidmc-shader"), environment="client", mixins=["acid_effects.mixins.json"], depends=dict(minecraft=f"~{mc}", iris="*"))
    mix = dict(required=False, minVersion="0.8", package="acideffects.mixin", compatibilityLevel="JAVA_21", client=["IrisUniformsMixin"], injectors=dict(defaultRequire=0))
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("META-INF/MANIFEST.MF", "Manifest-Version: 1.0\r\nFabric-Mapping-Namespace: official\r\n\r\n")
        z.writestr("fabric.mod.json", json.dumps(meta, indent=2)); z.writestr("acid_effects.mixins.json", json.dumps(mix, indent=2))
        z.write(ROOT / "LICENSE", "LICENSE")
        for p in sorted(pathlib.Path(t).rglob("*.class")): z.write(p, p.relative_to(t).as_posix())
print(out.name, out.stat().st_size, "bytes")
