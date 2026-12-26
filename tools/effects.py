"""What each potion effect does to the picture. Writes shaders/lib/effectlist.glsl, and the mod's list of names,
from the same table, so that the two always agree.    (tools/build.py runs it)

Nothing is ever drawn on top of the view: an effect is a living pattern (the same tilings as the eyelid patterns)
that moves its own way and bends the picture's light and colours, a kind of waviness, and two colours that wash
through everything in tides. Every number is for a strong dose: level I gives 45 % of it, II 70 %, III 83 % ...

  ink ink2 dye               its two colours, and how far the picture's colours are pulled to them
  sat con light sharp        colour, contrast, stops of light, sharpness
  blur double warp melt      soft picture, double vision, the world breathing, the view melting
  trail speed fringe close   tracers last 2^x as long, everything 2^x as fast, colour fringes, dark edges (below 0: none)
  stretch swell sway bloom   the edges stream outward, the view slowly swells, it rolls, glow
  aura motes lift pattern    outlines, floating lights and which way they drift, the pack's own patterns
  see = (way, p, q, size)    its pattern: how it lies, p-sided tiles, q round a corner (p even, 1/p + 1/q < 1/2)
      DISK  centred on you: streams outward (rate > 0) or sinks in (rate < 0)
      RISE  climbs through the view (rate > 0) or sinks (rate < 0), shrinking toward the sides
      SIDE  the same, lying on its side
      RING  a band closed round the view that crawls round you (size: tiles round it)
  do = (rate, much, lines, geo, dark)   how fast; how strong; its thin lines; 0 starfish .. 1 geometric; how far it darkens
  wave = (kind, much, rate)  RISING (snakes climb), TWIST (rings turn to and fro), RIPPLE (from the middle out; rate < 0: in),
                             DRIP (columns sag), JELLY (everything sways)
"""
import pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent
DISK, RISE, SIDE, RING = range(4)
RISING, TWIST, RIPPLE, DRIP, JELLY = range(5)
ORDER = "sat con light sharp blur double warp melt trail speed fringe close stretch swell sway bloom aura motes lift pattern".split()
E = {
# --- good ones: the good part of the trip. Clearer, richer, everything alive
"speed":            dict(ink=(.25,.80,1), ink2=(.60,.30,1), dye=.30, sat=.2, sharp=.3, speed=.4, stretch=.45, fringe=.7, see=(DISK,6,4,1.0), do=(1.6,.8,.7,1,0), wave=(RIPPLE,.5,1.8)),
"haste":            dict(ink=(1,.72,.15), ink2=(1,.25,.45), dye=.28, sat=.2, con=.1, sharp=.7, speed=.5, see=(RING,8,4,4), do=(.45,.7,.8,1,0), wave=(TWIST,.35,1.7)),
"strength":         dict(ink=(1,.18,.12), ink2=(.55,.05,.75), dye=.27, sat=.2, con=.12, sharp=.3, swell=.7, melt=.3, see=(DISK,8,3,.85), do=(.35,.60,.25,0,.2), wave=(RIPPLE,.55,.55)),
"jump_boost":       dict(ink=(.30,1,.62), ink2=(.68,.45,1), dye=.28, sat=.15, light=.1, warp=.4, close=-.5, see=(RISE,6,4,1.55), do=(.16,.8,.45,0,0), wave=(RISING,.7,.9)),
"regeneration":     dict(ink=(1,.38,.62), ink2=(1,.70,.35), dye=.32, sat=.2, light=.08, bloom=.5, swell=.6, see=(DISK,10,3,.9), do=(.6,.75,.3,0,0), wave=(JELLY,.55,.6)),
"resistance":       dict(ink=(.30,.45,.95), ink2=(.25,.85,.80), dye=.28, con=.2, sharp=.5, warp=-.6, melt=-.6, see=(RING,6,4,6), do=(.07,.9,.8,1,0), wave=(TWIST,.2,.4)),
"fire_resistance":  dict(ink=(1,.50,.08), ink2=(.95,.12,.50), dye=.38, sat=.3, light=.08, bloom=.4, motes=.4, lift=.7, see=(RISE,10,3,1.4), do=(.30,.8,.5,1,0), wave=(RISING,.85,1.7)),
"water_breathing":  dict(ink=(.10,.80,.95), ink2=(.35,.30,1), dye=.32, sat=.2, sharp=.4, light=.08, see=(RISE,8,3,1.45), do=(.08,.85,.35,0,0), wave=(JELLY,.75,.8)),
"invisibility":     dict(ink=(.70,.85,1), ink2=(1,.70,.95), dye=.40, sat=-.4, light=.12, fringe=1.8, aura=1.2, see=(DISK,4,6,1.0), do=(-.5,.5,1,1,0), wave=(RIPPLE,.5,-.5)),
"night_vision":     dict(ink=(.20,1,.55), ink2=(.20,.60,1), dye=.22, sat=.2, sharp=.9, con=.15, light=.1, pattern=.7, close=-1, see=(DISK,12,3,.95), do=(.5,.7,1,0,0), wave=(RIPPLE,.2,.6)),
"health_boost":     dict(ink=(1,.22,.30), ink2=(1,.55,.75), dye=.28, sat=.3, bloom=.3, swell=.5, see=(RING,6,4,6), do=(.10,.75,.3,0,0), wave=(JELLY,.35,.6)),
"absorption":       dict(ink=(1,.76,.15), ink2=(1,.35,.55), dye=.30, sat=.25, sharp=.3, bloom=.3, see=(RING,10,3,5), do=(-.12,.85,.6,1,0), wave=(TWIST,.3,.6)),
"saturation":       dict(ink=(1,.6,.3), ink2=(1,.3,.6), dye=.1, sat=.9),
"luck":             dict(ink=(.25,1,.30), ink2=(1,.82,.15), dye=.25, sat=.5, sharp=.7, light=.1, fringe=.5, close=-.5, pattern=.4, see=(DISK,8,4,1.05), do=(.8,.8,.9,1,0), wave=(TWIST,.35,.7)),
"slow_falling":     dict(ink=(.60,.82,1), ink2=(1,.65,.88), dye=.35, sat=-.05, light=.12, bloom=.5, speed=-.5, motes=.4, lift=-.4, see=(RISE,10,3,1.6), do=(-.07,.75,.3,0,0), wave=(RISING,.6,-.45)),
"conduit_power":    dict(ink=(.05,.95,.80), ink2=(.15,.35,1), dye=.35, sat=.3, sharp=.8, light=.2, pattern=.5, see=(RING,12,3,4), do=(.12,.9,.7,0,0), wave=(TWIST,.6,.8)),
"dolphins_grace":   dict(ink=(.20,.65,1), ink2=(.25,1,.85), dye=.28, sat=.25, stretch=.3, speed=.3, see=(SIDE,8,3,1.3), do=(.28,.8,.4,0,0), wave=(JELLY,.75,1.5)),
"breath_of_the_nautilus": dict(ink=(.55,.30,1), ink2=(.10,.85,.75), dye=.32, sat=.2, sharp=.3, speed=-.35, see=(RING,10,3,5), do=(-.08,.85,.5,0,0), wave=(TWIST,.75,.4)),
"hero_of_the_village": dict(ink=(.30,1,.35), ink2=(1,.65,.20), dye=.28, sat=.4, light=.12, bloom=.4, see=(DISK,6,5,.9), do=(.5,.8,.6,0,0), wave=(JELLY,.35,.7)),
"glowing":          dict(ink=(1,.92,.55), ink2=(1,.50,.85), dye=.22, bloom=.7, aura=3, pattern=.5, see=(DISK,4,6,.9), do=(.7,.7,1,0,0), wave=(RIPPLE,.3,.8)),
# --- harmful ones: the other part. The mind slips
"slowness":         dict(ink=(.25,.35,.75), ink2=(.45,.45,.60), dye=.40, sat=-.2, trail=1.8, speed=-1, blur=.12, close=.45, see=(RISE,4,5,1.5), do=(-.04,.9,.25,0,.35), wave=(JELLY,.9,.28)),
"mining_fatigue":   dict(ink=(.55,.42,.25), ink2=(.30,.38,.52), dye=.45, sat=-.3, light=-.25, trail=.7, close=.6, see=(RISE,4,6,1.5), do=(-.06,.9,.35,1,.6), wave=(DRIP,.6,.4)),
"weakness":         dict(ink=(.62,.52,.72), ink2=(.50,.60,.62), dye=.45, sat=-.5, con=-.25, blur=.3, bloom=.3, sway=.2, see=(DISK,10,3,.85), do=(-.35,.7,.2,0,.15), wave=(JELLY,.9,.4)),
"poison":           dict(ink=(.45,1,.05), ink2=(.55,.05,.85), dye=.55, sat=.1, warp=1.2, melt=1.2, sway=.3, trail=.6, fringe=.8, pattern=.4, swell=.4, see=(RISE,6,5,1.45), do=(.07,1,.6,0,.35), wave=(JELLY,1,.75)),
"wither":           dict(ink=(.30,.08,.45), ink2=(.50,.46,.40), dye=.55, sat=-.7, con=.2, light=-.35, trail=1, close=.7, swell=.4, see=(DISK,8,3,.95), do=(-.6,1,.35,1,1), wave=(RIPPLE,.7,-.5)),
"nausea":           dict(ink=(1,.15,.75), ink2=(.25,.95,.35), dye=.40, warp=1.5, melt=1.8, double=.8, sway=1, fringe=1.5, trail=1, pattern=.4, see=(RING,10,3,5), do=(.22,1,.5,0,.1), wave=(TWIST,1.5,.8)),
"blindness":        dict(ink=(.25,.15,.70), ink2=(.60,.10,.60), dye=.45, light=-.4, close=1.1, aura=1.8, pattern=.6, blur=.3, see=(DISK,12,3,.9), do=(-.5,1,.9,0,.9), wave=(RIPPLE,.4,-.4)),
"darkness":         dict(ink=(.02,.65,.65), ink2=(.12,.12,.50), dye=.50, light=-.25, sat=-.2, close=.9, swell=.9, pattern=.7, see=(DISK,4,5,.85), do=(-.4,1,.8,1,.9), wave=(RIPPLE,.8,-.35)),
"hunger":           dict(ink=(.72,.52,.10), ink2=(.40,.50,.08), dye=.50, sat=-.2, con=-.1, close=.5, swell=.6, melt=.5, see=(RISE,8,3,1.4), do=(-.07,.9,.3,0,.4), wave=(RIPPLE,.75,-.45)),
"levitation":       dict(ink=(.72,.45,1), ink2=(.30,.95,1), dye=.36, light=.08, sway=.5, warp=.9, bloom=.4, motes=.4, lift=2, close=-.4, see=(RISE,4,6,1.5), do=(.26,.85,.6,1,0), wave=(RISING,1.1,1.3)),
"unluck":           dict(ink=(.50,.60,.12), ink2=(.42,.32,.52), dye=.40, sat=-.3, double=.35, sway=.2, sharp=-.3, see=(RING,6,5,5), do=(-.10,.9,.4,1,.4), wave=(TWIST,.7,-.5)),
"freezing":         dict(ink=(.35,.75,1), ink2=(.65,.50,1), dye=.48, sat=-.2, light=.05, speed=-.7, fringe=1.2, blur=.1, motes=.4, lift=-.6, see=(RING,12,3,4), do=(.025,1,1,1,0), wave=(TWIST,.25,.25)),
"bad_omen":         dict(ink=(.70,.05,.20), ink2=(.35,.10,.65), dye=.40, con=.15, close=.4, swell=.3, see=(RING,8,3,7), do=(.06,.9,.5,1,.5), wave=(TWIST,.5,.35)),
"raid_omen":        dict(ink=(1,.10,.05), ink2=(.85,.40,.02), dye=.45, con=.2, close=.4, swell=.7, trail=.4, see=(DISK,6,4,.95), do=(-1.0,.95,.6,1,.45), wave=(RIPPLE,.6,-.9)),
"trial_omen":       dict(ink=(.08,.55,1), ink2=(1,.50,.10), dye=.36, con=.15, sharp=.3, swell=.3, pattern=.4, see=(RING,6,4,6), do=(.14,.95,.9,0,.2), wave=(TWIST,.5,.7)),
"wind_charged":     dict(ink=(.60,.95,1), ink2=(.80,.75,1), dye=.25, stretch=.25, sway=.3, speed=.3, motes=.3, lift=.6, see=(SIDE,10,3,1.35), do=(.45,.75,.5,0,0), wave=(RISING,.8,2.0)),
"weaving":          dict(ink=(.78,.78,.90), ink2=(.50,.35,.72), dye=.32, sat=-.25, trail=.9, blur=.1, see=(SIDE,4,6,1.5), do=(.04,.8,1.4,1,.2), wave=(DRIP,.55,.35)),
"oozing":           dict(ink=(.25,1,.25), ink2=(.05,.75,.65), dye=.45, sat=.1, melt=1, trail=.6, see=(RISE,6,4,1.5), do=(-.13,1,.4,0,.1), wave=(DRIP,1.3,.8)),
"infested":         dict(ink=(.60,.58,.25), ink2=(.70,.25,.15), dye=.38, sat=-.1, melt=.6, pattern=.9, speed=.3, see=(DISK,4,5,1.25), do=(.9,.95,.8,1,.4), wave=(JELLY,.7,2.0)),
}
# effects of other mods, by whether the game calls them good
OTHER = [("other_good", dict(ink=(.4,.75,1), ink2=(1,.6,.9), dye=.2, sat=.25, sharp=.4, bloom=.3, see=(DISK,8,3,.95), do=(.6,.7,.5,0,0), wave=(JELLY,.4,.7))),
         ("other_bad", dict(ink=(.55,.3,.4), ink2=(.3,.35,.55), dye=.4, sat=-.3, blur=.2, close=.4, trail=.5, see=(RISE,6,4,1.5), do=(-.08,.9,.3,1,.5), wave=(DRIP,.7,.5)))]

LABELS = {n: n.replace("_", " ").capitalize() for n in E if n != "saturation"}
f = lambda x: repr(round(float(x), 4))
def vec(*t): assert len(t) == 4; return "vec4(" + ", ".join(f(x) for x in t) + ")"
def main():
    names = [n for n in E if n != "saturation"]  # (over in an instant)
    all_ = [(n, E[n]) for n in names] + OTHER; assert len(all_) == 40
    out = ["// lib/effectlist.glsl: GENERATED by tools/effects.py from its table: change it there.",
           "const int " + ", ".join(f"FX_{n.upper()} = {i}" for i, (n, _) in enumerate(all_)) + ";",
           f"const int FX_FIRST_BAD = {names.index('slowness')}, FX_ROWS = 10;",
           "#ifdef EFFECT_TABLE", "const vec4 effectTable[400] = vec4[400]("]
    for i, (n, d) in enumerate(all_):
        assert set(d) <= set(ORDER) | {"ink", "ink2", "dye", "see", "do", "wave"}, n
        way, p, q, size = d["see"]; assert p % 2 == 0 and 1 / p + 1 / q < .5, n
        rate, much, lines, geo, dark = d["do"]
        k = [d.get(o, 0) for o in ORDER]
        rows = [vec(*d["ink"], d["dye"]), vec(*d["ink2"], dark)] + [vec(*k[j:j+4]) for j in range(0, 20, 4)] + [vec(way, p, q, size), vec(rate, much, lines, geo), vec(*d["wave"], 0)]
        out.append(f"    // {n}\n    " + ", ".join(rows) + ("," if i < 39 else ");"))
    out.append("#endif")
    (ROOT / "shaders/lib/effectlist.glsl").write_text("\n".join(out) + "\n", newline="\n")
    p = ROOT / "mod/src/acidburnhelper/Slots.java"
    p.write_text("package acidburnhelper;\n\n/** GENERATED by tools/effects.py: the order in which the shader expects them. */\nfinal class Slots {\n    static final String[] NAMES = {\n"
        + "".join(f'        "{n}",\n' for n in names) + "    };\n}\n", newline="\n")
    print(len(names), "potion effects")
if __name__ == "__main__": main()
