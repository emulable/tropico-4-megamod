# Tropico 4 Megamod - night shaders.
#
# At night the moon fades toward the ground, and trees, bushes and shadows keep a little light instead of going black (the
# graphics part). Four of the game's shaders need a few changed lines for that, and a fifth, the one that draws the menus,
# for the UI brightness and contrast. The game's shaders don't come with the mod:
# this script reads them from the player's own Packs\boot\persist\Shaders.hpk, changes those lines and writes them as loose
# files in Shaders\HR, which the game reads in place of its own. No .hpk archive is opened for writing. (The game reads loose
# shaders only when it has no ready-made ones: Setup renames Packs\ShaderCache.hpk for that, and back when it takes these out.)
#
#   night-shaders.ps1 -Game "D:\Games\Tropico 4"              write the files
#   night-shaders.ps1 -Game ... -Out "D:\somewhere"           write them elsewhere (what Setup does, and then copies them)
#   night-shaders.ps1 -Game ... -List                         only print the paths it would write
# It prints the paths it wrote, one a line, and stops with an error before writing anything if the game's shaders are not
# the ones it knows.
param([Parameter(Mandatory = $true)][string] $Game, [string] $Out = "", [switch] $List)
$ErrorActionPreference = "Stop"

# [edits begin] made by tools/make_night_shaders.py from tools/groundfade.py: change that file, not these lines
$Edits = [ordered]@{}
$Edits["DeferredShading.fx"] = @(
@'
float4 PS_Shade( v2p IN, float2 vpos : VPOS ) : COLOR

'@, @'
// Tropico 4 Megamod: the night look cuts everything under a certain darkness to black. This is a little of a
// surface's own color above that point. By day the point is nought and nothing is changed.
float3 T4Floor( float3 color, float3 surface )
{
	float3 black = max( 0, -Lift.xyz / (1 - Lift.xyz) );
	return max( color, (black + 0.03 * surface) * step( 0.00001, dot( black, 1 ) ) );
}

float4 PS_Shade( v2p IN, float2 vpos : VPOS ) : COLOR

'@, @'
	float4 tex_diffuse = tex2D( SamplerName(GBufferDiffuse), screen );

'@, @'
	float4 tex_diffuse = tex2D( SamplerName(GBufferDiffuse), screen );
	float t4plant = step( abs( tex_diffuse.w * 255 - 2.5 ), 0.9 );	// Tropico 4 Megamod: a plant's mark (2 high up, 3 low)
	float t4bush = step( abs( tex_diffuse.w * 255 - 3 ), 0.4 );
	tex_diffuse.w *= 1 - t4plant;

'@, @'
float2 hsao = tex2D( SamplerName( HSAOMap ), screen).xy;
'@, @'
float4 hsao = tex2D( SamplerName( HSAOMap ), screen);
'@, @'
#ifdef SUNLIGHT

	#ifdef SHADOW
'@, @'
	// Tropico 4 Megamod: the moon and the sky fade toward the ground, down to a floor (see the mod's picture effect)
	float3 t4moon = 0, t4faded = 0;
	float t4ground = 0, t4least = 0;

#ifdef SUNLIGHT

	#ifdef SHADOW
'@, @'
		if( material != MAT_SKIN )
			ssao -= hsao.y;

'@, @'
		if( material != MAT_SKIN )
			ssao -= hsao.y;
		t4ground = hsao.z;
		t4least = hsao.w;

'@, @'
	cSunContrib *= ssao;


'@, @'
	t4moon = cSunContrib * ssao;
	cSunContrib *= ssao * (1 - t4ground);
	t4faded = cSunContrib;


'@, @'
	float3 fragment = diffuse*tex_diffuse.xyz + specular;

'@, @'
	float3 fragment = diffuse*tex_diffuse.xyz + specular;

	// Tropico 4 Megamod: the floor. The night look cuts everything under a certain darkness to black, so the floor is
	// counted above that point: no dot drops below the wanted part of the brightness it would have without the fade.
	if( t4ground > 0 )
	{
		float3 black = max( 0, -Lift.xyz / (1 - Lift.xyz) );
		float3 was = fragment + (t4moon - t4faded) * tex_diffuse.xyz * (1 - tex_diffuse.w);
		float3 least = black + pow( max( t4least, 0.001 ), 1 / Gamma.xyz ) * max( 0, was - black );
		fragment = lerp( fragment, max( fragment, least ), saturate( t4ground * 3 ) );
	}

	// Tropico 4 Megamod: the night minimum for shadows. Where less of the moon arrives than on flat ground in the open,
	// no dot drops below a little of its own color, and it never gets brighter than it would be out in the open.
	#ifdef SUNLIGHT
	{
		float open = max( dotSun, L.z );
		float3 more = (lerp( cSky, SunColor, open ) - lerp( cSky, SunColor, dotSun )) * ssao * (1 - t4ground);
		float3 lit = fragment + more * tex_diffuse.xyz * (1 - tex_diffuse.w);
		fragment = max( fragment, (1 - t4bush) * min( lit, T4Floor( 0, tex_diffuse.xyz ) ) );
	}
	#endif

	// Tropico 4 Megamod: and for plants, lit or not. (Their color times itself, over its strongest part: a plain share
	// of the color comes out gray once the night look has had it.)
	float t4most = max( 0.001, max( tex_diffuse.x, max( tex_diffuse.y, tex_diffuse.z ) ) );
	fragment = max( fragment, (t4plant - t4bush) * T4Floor( 0, tex_diffuse.xyz * tex_diffuse.xyz / t4most ) );

	// Tropico 4 Megamod: low foliage. A flat minimum gives every leaf the same tone, so here the minimum follows the
	// leaf's own light instead: a curve from nearly black in the deepest parts to clearly lit on the leaves that
	// face the moon. Where a leaf is brighter than the curve anyway (a lamp), it stays as it is.
	if( t4bush > 0 )
	{
		float3 black = max( 0, -Lift.xyz / (1 - Lift.xyz) );
		float3 own = min( fragment, max( 0, diffuse * tex_diffuse.xyz ) );	// without the shine, which is gray
		float top = max( 0.000001, max( own.x, max( own.y, own.z ) ) );
		float light = 2.2 * pow( top / max( 0.0001, max( black.x, max( black.y, black.z ) ) ), 1.9 );
		light /= 1 + light / 2.6;
		float3 deep = 0.007 * tex_diffuse.xyz * tex_diffuse.xyz / t4most;
		float3 leaf = black * (1 + light * own * own / (top * top)) + deep;
		fragment = lerp( fragment, max( fragment, leaf ), step( 0.00001, dot( black, 1 ) ) );
	}

'@
)
$Edits["DL_Mesh.fx"] = @(
@'
	#ifdef ROAD
		float2 wpos

'@, @'
	#ifdef WIND	// Tropico 4 Megamod: how high up the plant's model a dot is
		float t4z
		#include "texcoord.fh"
	#endif

	#ifdef ROAD
		float2 wpos

'@, @'
	float4 wpos = mul( IN.pos, world );

'@, @'
	float4 wpos = mul( IN.pos, world );

	#ifdef WIND	// Tropico 4 Megamod
		OUT.t4z = IN.pos.z;
	#endif

'@, @'
			#ifdef BBLEND
				OUT.fragment2.w = alpha;
			#endif
		#endif
		return OUT;

'@, @'
			#ifdef BBLEND
				OUT.fragment2.w = alpha;
			#elif defined(WIND) || defined(SUNFACINGSHADING)	// Tropico 4 Megamod: a plant's mark
				#ifdef WIND
					OUT.fragment2.w = IN.t4z < 2.5 ? 3.0 / 255 : 2.0 / 255;
				#else
					OUT.fragment2.w = 2.0 / 255;
				#endif
			#endif
		#endif
		return OUT;

'@, @'
	pass p0
	{
		#ifdef PASS_SHADE_DS

'@, @'
	pass p0
	{
		#if defined(WIND) || defined(SUNFACINGSHADING)	// Tropico 4 Megamod
			ColorWriteEnable1 = Red|Green|Blue|Alpha;
		#endif
		#ifdef PASS_SHADE_DS

'@
)
$Edits["DL_bbobject.fx"] = @(
@'
		OUT.fragment2 = diffuse;

'@, @'
		OUT.fragment2 = diffuse;
		OUT.fragment2.w = 2.0 / 255;	// Tropico 4 Megamod: a plant's mark

'@, @'
ColorWriteEnable1 = Red|Green|Blue;
'@, @'
ColorWriteEnable1 = Red|Green|Blue|Alpha;	// Tropico 4 Megamod
'@
)
$Edits["DL_bbobjectPitch.fx"] = @(
@'
		OUT.fragment2 = diffuse;

'@, @'
		OUT.fragment2 = diffuse;
		OUT.fragment2.w = 2.0 / 255;	// Tropico 4 Megamod: a plant's mark

'@
)
$Edits["UIL.fx"] = @(
@'
PixelShader = compile ps_2_0  ps(SamplerName(tex2clamp));
'@, @'
// Tropico 4 Megamod: brightness and contrast for the menus and panels
		Sampler[0] = (SamplerName(tex));
		Sampler[1] = (SamplerName(tex2clamp));
		PixelShader = asm {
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
		};
'@, @'
PixelShader = compile ps_2_0 ps(SamplerName(tex2wrap));
'@, @'
// Tropico 4 Megamod: brightness and contrast for the menus and panels
		Sampler[0] = (SamplerName(tex));
		Sampler[1] = (SamplerName(tex2wrap));
		PixelShader = asm {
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
		};
'@
)
# [edits end]

if ($List) { $Edits.Keys | ForEach-Object { "Shaders\HR\" + $_ }; return }

$code = @'
using System;
using System.IO;
using System.IO.Compression;
using System.Text;

public static class T4Shaders
{
    // one file out of one of the game's archives (read only)
    static byte[] ReadAt(FileStream f, long at, int n)
    {
        var b = new byte[n]; f.Position = at; int got = 0;
        while (got < n) { int r = f.Read(b, got, n - got); if (r <= 0) throw new InvalidDataException("the archive ends early"); got += r; }
        return b;
    }
    static uint U32(byte[] b, int at) { return BitConverter.ToUInt32(b, at); }
    static int I32(byte[] b, int at) { return BitConverter.ToInt32(b, at); }

    public static byte[] FromPack(string pack, string path)
    {
        using (var f = new FileStream(pack, FileMode.Open, FileAccess.Read, FileShare.Read))
        {
            var h = ReadAt(f, 0, 36);
            if (h[0] != 'B' || h[1] != 'P' || h[2] != 'U' || h[3] != 'L') throw new InvalidDataException(pack + " is not an archive this setup knows");
            int k = (int)U32(h, 8), fsOff = (int)U32(h, 28), fsLen = (int)U32(h, 32);
            var fs = ReadAt(f, fsOff, fsLen);
            Func<int, byte[]> raw = index =>
            {
                var m = new MemoryStream();
                for (int i = 0; i < k; i++)
                {
                    int e = ((index - 1) * k + i) * 8;
                    uint off = U32(fs, e), len = U32(fs, e + 4);
                    if (len > 0) { var part = ReadAt(f, off, (int)len); m.Write(part, 0, part.Length); }
                }
                return m.ToArray();
            };
            var names = path.Split('/');
            int dir = 1;
            for (int depth = 0; depth < names.Length; depth++)
            {
                var d = raw(dir); int pos = 0, found = 0;
                while (pos + 10 <= d.Length)
                {
                    int idx = I32(d, pos), len = BitConverter.ToUInt16(d, pos + 8);
                    var name = Encoding.GetEncoding(28591).GetString(d, pos + 10, len);
                    pos += 10 + len;
                    if (string.Equals(name, names[depth], StringComparison.OrdinalIgnoreCase)) { found = idx; break; }
                }
                if (found == 0) throw new FileNotFoundException(path + " is not in " + pack);
                dir = found;
            }
            return Unpack(raw(dir));
        }
    }

    static byte[] Unpack(byte[] data)
    {
        if (data.Length < 16 || data[0] != 'Z' || data[1] != 'L' || data[2] != 'I' || data[3] != 'B') return data;
        int size = I32(data, 4), chunk = I32(data, 8), first = I32(data, 12), n = (first - 12) / 4;
        var o = new MemoryStream(size);
        int left = size;
        for (int i = 0; i < n; i++)
        {
            int from = I32(data, 12 + 4 * i), to = i + 1 < n ? I32(data, 16 + 4 * i) : data.Length, want = Math.Min(chunk, left);
            if (to - from == want) o.Write(data, from, want);
            else
                using (var z = new DeflateStream(new MemoryStream(data, from + 2, to - from - 2), CompressionMode.Decompress))   // (+2: the zlib header)
                    z.CopyTo(o);
            left -= want;
        }
        if (o.Length != size) throw new InvalidDataException("an archive entry unpacked to the wrong size");
        return o.ToArray();
    }
}
'@
Add-Type -TypeDefinition $code

$pack = Join-Path $Game "Packs\boot\persist\Shaders.hpk"
$latin = [Text.Encoding]::GetEncoding(28591)
$texts = [ordered]@{}
foreach ($name in $Edits.Keys) {
    $text = $latin.GetString([T4Shaders]::FromPack($pack, "Shaders/HR/" + $name))
    $nl = "`n"
    if ($text.Contains("`r`n")) { $nl = "`r`n" }
    $text = $text.Replace("`r`n", "`n")
    $pairs = $Edits[$name]
    for ($i = 0; $i -lt $pairs.Count; $i += 2) {
        $old = $pairs[$i].Replace("`r`n", "`n")
        $at = $text.IndexOf($old, [StringComparison]::Ordinal)
        if ($at -lt 0 -or $text.IndexOf($old, $at + 1, [StringComparison]::Ordinal) -ge 0) { throw ("the game's shader is not the one this was made for: " + $name) }
        $text = $text.Substring(0, $at) + $pairs[$i + 1].Replace("`r`n", "`n") + $text.Substring($at + $old.Length)
    }
    $texts[$name] = $text.Replace("`n", $nl)
}

if ($Out -eq "") { $Out = $Game }
[void] [IO.Directory]::CreateDirectory((Join-Path $Out "Shaders\HR"))
foreach ($name in $texts.Keys) {
    [IO.File]::WriteAllBytes((Join-Path $Out ("Shaders\HR\" + $name)), $latin.GetBytes($texts[$name]))
    "Shaders\HR\" + $name
}
