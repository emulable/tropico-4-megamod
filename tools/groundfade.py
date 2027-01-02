"""The mod's changes to the game's shaders. The ground fade (mod/t4gfx.lua, G.fade): at night the moon and sky fade toward
the ground. And the night minimum: trees, palms, bushes and crops don't go below a little of their own color, and
neither do shadows. Moonlit ground and walls are left as they are, so that the night keeps its contrast.

    python -I tools/groundfade.py "<game folder>"          put it in
    python -I tools/groundfade.py "<game folder>" --off    take it out again

It takes the game's own shader files from Packs/boot/persist/Shaders.hpk in that folder, changes a few lines and writes
them as loose files, which the game reads in place of its own. The game only reads loose shaders when it has no
ready-made ones, so Packs/ShaderCache.hpk is renamed to ShaderCache.hpk.aside (the game then builds its shaders itself,
once). None of the game's shader text is kept here beyond the few lines that mark where the changes go.

How a plant is told apart: the game draws everything into hidden pictures first and lights it in one step afterwards
(DeferredShading.fx). The shaders that draw plants leave a mark there, in the channel that says how much a surface glows
by itself: 2 of 255, which is too little to see and is taken off again before the light is counted.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hpk import Hpk

MARK = "Tropico 4 Megamod"
# The night minimum, in parts of the surface's own color (a look that cuts the darkest to black: the night does, the day
# does not). T4_LEAST in the environment tries another one.
LEAST = os.environ.get("T4_LEAST", "0.03")
# Low foliage (bushes, small palms, the foot of a trunk) has its own curve, since the flat minimum painted it one tone:
# how bright, how steep (more makes dark leaves darker and lit ones lighter), where it levels off, and the least left in
# the deepest shade. The first and third are counted in multiples of the night's black point. T4_BUSH="a,k,top,least".
BUSH = [float(x) for x in os.environ.get("T4_BUSH", "2.2,1.9,2.6,0.007").split(",")]
# How high up its own model (the game's units there) a plant's dot still counts as low. A ficus bush ends below this, a
# tall palm's fronds begin above it.
LOW = "2.5"
# A plant's mark, in the self-light channel: one for the high parts, one for the low.
PLANT = "2.0 / 255"
BUSHMARK = "3.0 / 255"
# Files an earlier form of this tool wrote: taken out again wherever they still lie.
RETIRED = ("Common.fh", "StdShading.fh", "DL_Grass.fx")


def original(game, name):
    pack = Hpk(os.path.join(game, "Packs", "boot", "persist", "Shaders.hpk"))
    for entry in pack.walk():
        if entry[0].replace("\\", "/").lower().endswith("hr/" + name.lower()):
            data = pack.read(entry[1])
            return data.decode("latin-1")
    sys.exit(name + " is not in the game's shader pack")


def edited(text, edits):
    nl = "\r\n" if "\r\n" in text else "\n"
    text = text.replace("\r\n", "\n")

    def swap(old, new):
        nonlocal text
        if text.count(old) != 1:
            sys.exit("the game's shader is not the one this was made for: " + old.strip().split("\n")[0])
        text = text.replace(old, new)

    edits(swap)
    return text.replace("\n", nl)


def deferred(swap):
    swap("float4 PS_Shade( v2p IN, float2 vpos : VPOS ) : COLOR\n",
         "// " + MARK + ": the night look cuts everything under a certain darkness to black. This is a little of a\n"
         "// surface's own color above that point. By day the point is nought and nothing is changed.\n"
         "float3 T4Floor( float3 color, float3 surface )\n"
         "{\n"
         "\tfloat3 black = max( 0, -Lift.xyz / (1 - Lift.xyz) );\n"
         "\treturn max( color, (black + " + LEAST + " * surface) * step( 0.00001, dot( black, 1 ) ) );\n"
         "}\n"
         "\n"
         "float4 PS_Shade( v2p IN, float2 vpos : VPOS ) : COLOR\n")
    swap("\tfloat4 tex_diffuse = tex2D( SamplerName(GBufferDiffuse), screen );\n",
         "\tfloat4 tex_diffuse = tex2D( SamplerName(GBufferDiffuse), screen );\n"
         "\tfloat t4plant = step( abs( tex_diffuse.w * 255 - 2.5 ), 0.9 );\t// " + MARK + ": a plant's mark (2 high up, 3 low)\n"
         "\tfloat t4bush = step( abs( tex_diffuse.w * 255 - 3 ), 0.4 );\n"
         "\ttex_diffuse.w *= 1 - t4plant;\n")
    swap("float2 hsao = tex2D( SamplerName( HSAOMap ), screen).xy;", "float4 hsao = tex2D( SamplerName( HSAOMap ), screen);")
    swap("#ifdef SUNLIGHT\n\n\t#ifdef SHADOW",
         "\t// " + MARK + ": the moon and the sky fade toward the ground, down to a floor (see the mod's picture effect)\n"
         "\tfloat3 t4moon = 0, t4faded = 0;\n"
         "\tfloat t4ground = 0, t4least = 0;\n"
         "\n#ifdef SUNLIGHT\n\n\t#ifdef SHADOW")
    swap("\t\tif( material != MAT_SKIN )\n\t\t\tssao -= hsao.y;\n",
         "\t\tif( material != MAT_SKIN )\n\t\t\tssao -= hsao.y;\n\t\tt4ground = hsao.z;\n\t\tt4least = hsao.w;\n")
    swap("\tcSunContrib *= ssao;\n\n",
         "\tt4moon = cSunContrib * ssao;\n\tcSunContrib *= ssao * (1 - t4ground);\n\tt4faded = cSunContrib;\n\n")
    swap("\tfloat3 fragment = diffuse*tex_diffuse.xyz + specular;\n",
         "\tfloat3 fragment = diffuse*tex_diffuse.xyz + specular;\n"
         "\n"
         "\t// " + MARK + ": the floor. The night look cuts everything under a certain darkness to black, so the floor is\n"
         "\t// counted above that point: no dot drops below the wanted part of the brightness it would have without the fade.\n"
         "\tif( t4ground > 0 )\n"
         "\t{\n"
         "\t\tfloat3 black = max( 0, -Lift.xyz / (1 - Lift.xyz) );\n"
         "\t\tfloat3 was = fragment + (t4moon - t4faded) * tex_diffuse.xyz * (1 - tex_diffuse.w);\n"
         "\t\tfloat3 least = black + pow( max( t4least, 0.001 ), 1 / Gamma.xyz ) * max( 0, was - black );\n"
         "\t\tfragment = lerp( fragment, max( fragment, least ), saturate( t4ground * 3 ) );\n"
         "\t}\n"
         "\n"
         "\t// " + MARK + ": the night minimum for shadows. Where less of the moon arrives than on flat ground in the open,\n"
         "\t// no dot drops below a little of its own color, and it never gets brighter than it would be out in the open.\n"
         "\t#ifdef SUNLIGHT\n"
         "\t{\n"
         "\t\tfloat open = max( dotSun, L.z );\n"
         "\t\tfloat3 more = (lerp( cSky, SunColor, open ) - lerp( cSky, SunColor, dotSun )) * ssao * (1 - t4ground);\n"
         "\t\tfloat3 lit = fragment + more * tex_diffuse.xyz * (1 - tex_diffuse.w);\n"
         "\t\tfragment = max( fragment, (1 - t4bush) * min( lit, T4Floor( 0, tex_diffuse.xyz ) ) );\n"
         "\t}\n"
         "\t#endif\n"
         "\n"
         "\t// " + MARK + ": and for plants, lit or not. (Their color times itself, over its strongest part: a plain share\n"
         "\t// of the color comes out gray once the night look has had it.)\n"
         "\tfloat t4most = max( 0.001, max( tex_diffuse.x, max( tex_diffuse.y, tex_diffuse.z ) ) );\n"
         "\tfragment = max( fragment, (t4plant - t4bush) * T4Floor( 0, tex_diffuse.xyz * tex_diffuse.xyz / t4most ) );\n" +
         "\n"
         "\t// " + MARK + ": low foliage. A flat minimum gives every leaf the same tone, so here the minimum follows the\n"
         "\t// leaf's own light instead: a curve from nearly black in the deepest parts to clearly lit on the leaves that\n"
         "\t// face the moon. Where a leaf is brighter than the curve anyway (a lamp), it stays as it is.\n"
         "\tif( t4bush > 0 )\n"
         "\t{\n"
         "\t\tfloat3 black = max( 0, -Lift.xyz / (1 - Lift.xyz) );\n"
         "\t\tfloat3 own = min( fragment, max( 0, diffuse * tex_diffuse.xyz ) );\t// without the shine, which is gray\n"
         "\t\tfloat top = max( 0.000001, max( own.x, max( own.y, own.z ) ) );\n"
         "\t\tfloat light = %r * pow( top / max( 0.0001, max( black.x, max( black.y, black.z ) ) ), %r );\n"
         "\t\tlight /= 1 + light / %r;\n"
         "\t\tfloat3 deep = %r * tex_diffuse.xyz * tex_diffuse.xyz / t4most;\n"
         "\t\tfloat3 leaf = black * (1 + light * own * own / (top * top)) + deep;\n"
         "\t\tfragment = lerp( fragment, max( fragment, leaf ), step( 0.00001, dot( black, 1 ) ) );\n"
         "\t}\n" % tuple(BUSH))


def mesh(swap):
    # plants are the meshes that sway (WIND: trees, palms, bushes) and those lit from the sun's side (crops)
    swap("\t#ifdef ROAD\n\t\tfloat2 wpos\n",
         "\t#ifdef WIND\t// " + MARK + ": how high up the plant's model a dot is\n\t\tfloat t4z\n\t\t#include \"texcoord.fh\"\n"
         "\t#endif\n\n\t#ifdef ROAD\n\t\tfloat2 wpos\n")
    swap("\tfloat4 wpos = mul( IN.pos, world );\n",
         "\tfloat4 wpos = mul( IN.pos, world );\n\n\t#ifdef WIND\t// " + MARK + "\n\t\tOUT.t4z = IN.pos.z;\n\t#endif\n")
    swap("\t\t\t#ifdef BBLEND\n\t\t\t\tOUT.fragment2.w = alpha;\n\t\t\t#endif\n\t\t#endif\n\t\treturn OUT;\n",
         "\t\t\t#ifdef BBLEND\n\t\t\t\tOUT.fragment2.w = alpha;\n"
         "\t\t\t#elif defined(WIND) || defined(SUNFACINGSHADING)\t// " + MARK + ": a plant's mark\n"
         "\t\t\t\t#ifdef WIND\n"
         "\t\t\t\t\tOUT.fragment2.w = IN.t4z < " + LOW + " ? " + BUSHMARK + " : " + PLANT + ";\n"
         "\t\t\t\t#else\n"
         "\t\t\t\t\tOUT.fragment2.w = " + PLANT + ";\n"
         "\t\t\t\t#endif\n"
         "\t\t\t#endif\n\t\t#endif\n\t\treturn OUT;\n")
    swap("\tpass p0\n\t{\n\t\t#ifdef PASS_SHADE_DS\n",
         "\tpass p0\n\t{\n"
         "\t\t#if defined(WIND) || defined(SUNFACINGSHADING)\t// " + MARK + "\n"
         "\t\t\tColorWriteEnable1 = Red|Green|Blue|Alpha;\n"
         "\t\t#endif\n"
         "\t\t#ifdef PASS_SHADE_DS\n")


def pitched(swap):
    # far trees drawn as flat pictures, seen from above (this one writes the channel already)
    swap("\t\tOUT.fragment2 = diffuse;\n",
         "\t\tOUT.fragment2 = diffuse;\n\t\tOUT.fragment2.w = " + PLANT + ";\t// " + MARK + ": a plant's mark\n")


def billboard(swap):
    # far trees drawn as flat pictures, seen from the side
    pitched(swap)
    swap("ColorWriteEnable1 = Red|Green|Blue;", "ColorWriteEnable1 = Red|Green|Blue|Alpha;\t// " + MARK)


# The menus and panels are drawn by UIL.fx. Brightness and contrast for them ("UI brightness", "UI contrast") are two
# numbers that mod/t4gfx.lua puts into constant register c31 with every picture, each as the change from the game's own,
# so that nought (nothing written yet) leaves everything as it was. The shader is written out by hand (asm) because one
# the compiler makes takes its registers where it likes, and the game's effect framework then writes over them.
INTERFACE_ASM = """asm {
			ps_2_0
			def c0, 0.299, 0.587, 0.114, 0.5
			dcl t0
			dcl v0
			dcl v1
			dcl_2d s0
			dcl_2d s1
			mov r2, t0.x
			mov r2.x, t0.z
			mov r2.y, t0.w
			texld r0, t0, s0
			texld r1, r2, s1
			dp3 r3, r0, c0
			lrp r6.xyz, v1.x, r3.x, r0
			mov r6.w, r0.w
			mul r0, r6, r1
			mul r0, r0, v0
			// contrast around a middle gray (c31.y), then brightness (c31.x); the colors carry their own see-through
			mul r4, r0.w, c0.w
			sub r5.xyz, r0, r4
			mad r5.xyz, r5, c31.y, r5
			add r5.xyz, r5, r4
			mad r0.xyz, r5, c31.x, r5
			mov oC0, r0
		};"""


def interface(swap):
    for old, second in (("PixelShader = compile ps_2_0  ps(SamplerName(tex2clamp));", "tex2clamp"),
                        ("PixelShader = compile ps_2_0 ps(SamplerName(tex2wrap));", "tex2wrap")):
        swap(old, "// " + MARK + ": brightness and contrast for the menus and panels\n"
                  "\t\tSampler[0] = (SamplerName(tex));\n"
                  "\t\tSampler[1] = (SamplerName(%s));\n"
                  "\t\tPixelShader = " % second + INTERFACE_ASM)


CHANGED = {"DeferredShading.fx": deferred, "DL_Mesh.fx": mesh,
           "DL_bbobject.fx": billboard, "DL_bbobjectPitch.fx": pitched, "UIL.fx": interface}


def main(argv):
    if len(argv) < 2 or argv[2:] not in ([], ["--off"]):
        sys.exit(__doc__)
    game = argv[1]
    cache = os.path.join(game, "Packs", "ShaderCache.hpk")
    aside = cache + ".aside"
    folder = os.path.join(game, "Shaders", "HR")
    files = {name: os.path.join(folder, name) for name in tuple(CHANGED) + RETIRED}
    for loose in files.values():
        if os.path.exists(loose):
            with open(loose, "rb") as f:
                if MARK.encode() not in f.read():
                    sys.exit(loose + " is somebody else's: left as it is")
    if argv[2:] == ["--off"]:
        for loose in files.values():
            if os.path.exists(loose):
                os.remove(loose)
        for d in (folder, os.path.dirname(folder)):
            if os.path.isdir(d) and not os.listdir(d):
                os.rmdir(d)
        if os.path.exists(aside) and not os.path.exists(cache):
            os.rename(aside, cache)
        print("the mod's shaders are out; the game's ready-made shaders are back")
        return
    texts = {name: edited(original(game, name), edits) for name, edits in CHANGED.items()}
    os.makedirs(folder, exist_ok=True)
    for name, text in texts.items():
        with open(files[name], "wb") as f:
            f.write(text.encode("latin-1"))
    for name in RETIRED:
        if os.path.exists(files[name]):
            os.remove(files[name])
    if os.path.exists(cache):
        if os.path.exists(aside):
            sys.exit("both ShaderCache.hpk and ShaderCache.hpk.aside are there: look at them first")
        os.rename(cache, aside)
    print("the mod's shaders are in (night minimum " + LEAST + ", bushes %r %r %r %r); ShaderCache.hpk is set aside" % tuple(BUSH))


if __name__ == "__main__":
    main(sys.argv)
