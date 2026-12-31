# Tropico 4 Megamod - painted apartment walls.
#
# The apartments' materials get a self-light picture (lit windows at night) and a color mask, the kind the game's cars have, so that the mod can color the walls of each
# building by itself and leave windows and roofs alone. Nothing of the game's art comes with the mod: this script reads the
# player's own game files and writes new loose files beside them. No .hpk archive is opened for writing.
#
#   paint.ps1 -Game "D:\Games\Tropico 4"             write the files
#   paint.ps1 -Game ... -Out "D:\somewhere"          write them elsewhere (for tests)
#   paint.ps1 -Game ... -List                        only print the paths it would write
# Setup calls it. It prints the paths it wrote, one a line, and stops with an error before writing anything if the game's
# files are not the ones it knows.
param([Parameter(Mandatory = $true)][string] $Game, [string] $Out = "", [switch] $List)
$ErrorActionPreference = "Stop"

$code = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;

public static class T4Paint
{
    public const string Sheet1 = "f858e51b9931f0d7aeba1bcdc82af292";   // all four apartments
    public const string Sheet2 = "75fca086d20d7f5a9eccc55548c9e9e5";   // Apartment_02 and _04
    public const string Mask1 = "textures/74340000000000000000000000000001.dds";
    public const string Mask2 = "textures/74340000000000000000000000000002.dds";

    // ---- the game's archives (read only) ----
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

    // ---- pictures (DXT1) ----
    static void C565(int v, out int r, out int g, out int b) { r = (v >> 11) * 255 / 31; g = ((v >> 5) & 63) * 255 / 63; b = (v & 31) * 255 / 31; }
    static int Light(int v) { int r, g, b; C565(v, out r, out g, out b); return (r * 3 + g * 6 + b) / 10; }
    static void CheckDxt1(byte[] dds, out int w, out int h, out int mips)
    {
        if (dds.Length < 128 || dds[0] != 'D' || dds[1] != 'D' || dds[2] != 'S' || dds[84] != 'D' || dds[85] != 'X' || dds[86] != 'T' || dds[87] != '1')
            throw new InvalidDataException("a picture is not the kind this setup knows");
        h = I32(dds, 12); w = I32(dds, 16); mips = Math.Max(1, I32(dds, 28));
    }

    // the mean light of one tile (the sheet is "across" tiles wide and high)
    static int Mean(byte[] dds, int across, int tx, int ty)
    {
        int w, h, mips; CheckDxt1(dds, out w, out h, out mips);
        int tile = w / across, bw = (w + 3) / 4; long sum = 0, n = 0;
        for (int by = (ty * tile + 32) / 4; by < ((ty + 1) * tile - 32) / 4; by++)
            for (int bx = (tx * tile + 32) / 4; bx < ((tx + 1) * tile - 32) / 4; bx++)
            {
                int at = 128 + (by * bw + bx) * 8;
                sum += Light(BitConverter.ToUInt16(dds, at)) + Light(BitConverter.ToUInt16(dds, at + 2)); n += 2;
            }
        return (int)(sum / Math.Max(1, n));
    }

    // tiles repainted: the plaster's light and shade stay, the color is the one given (mean color of the tile afterwards)
    public static byte[] Repaint(byte[] dds, int across, int[][] tiles)   // each: column, row, r, g, b
    {
        int w, h, mips; CheckDxt1(dds, out w, out h, out mips);
        var o = (byte[])dds.Clone();
        var means = new int[tiles.Length];
        for (int i = 0; i < tiles.Length; i++) means[i] = Math.Max(1, Mean(dds, across, tiles[i][0], tiles[i][1]));
        int off = 128;
        for (int level = 0; level < mips; level++)
        {
            int lw = Math.Max(1, w >> level), lh = Math.Max(1, h >> level), bw = (lw + 3) / 4, bh = (lh + 3) / 4, tile = w / across;
            for (int i = 0; i < tiles.Length; i++)
            {
                var t = tiles[i];
                int edge = tile / 85;   // the dark line round each tile stays
                int x0 = t[0] * tile + edge, y0 = t[1] * tile + edge, x1 = (t[0] + 1) * tile - edge, y1 = (t[1] + 1) * tile - edge;
                for (int by = (y0 >> level) / 4; by < Math.Min(bh, ((y1 >> level) + 3) / 4); by++)
                    for (int bx = (x0 >> level) / 4; bx < Math.Min(bw, ((x1 >> level) + 3) / 4); bx++)
                    {
                        int at = off + (by * bw + bx) * 8;
                        int c0 = BitConverter.ToUInt16(o, at), c1 = BitConverter.ToUInt16(o, at + 2);
                        uint bits = U32(o, at + 4);
                        bool four = c0 > c1;
                        int n0 = Paint(c0, t, means[i]), n1 = Paint(c1, t, means[i]);
                        if (four && n0 <= n1)        // (the order of the two says how the block is read)
                        {
                            if (n0 == n1) bits = 0;
                            else { int s = n0; n0 = n1; n1 = s; bits ^= 0x55555555u; }
                        }
                        else if (!four && n0 > n1)
                        {
                            int s = n0; n0 = n1; n1 = s;
                            for (int p = 0; p < 16; p++) if (((bits >> (2 * p + 1)) & 1) == 0) bits ^= 1u << (2 * p);
                        }
                        Buffer.BlockCopy(BitConverter.GetBytes((ushort)n0), 0, o, at, 2);
                        Buffer.BlockCopy(BitConverter.GetBytes((ushort)n1), 0, o, at + 2, 2);
                        Buffer.BlockCopy(BitConverter.GetBytes(bits), 0, o, at + 4, 4);
                    }
            }
            off += bw * bh * 8;
        }
        return o;
    }
    static int Paint(int v, int[] tile, int mean)
    {
        int light = Light(v);
        int r = Math.Min(255, tile[2] * light / mean), g = Math.Min(255, tile[3] * light / mean), b = Math.Min(255, tile[4] * light / mean);
        return (r * 31 / 255) << 11 | (g * 63 / 255) << 5 | (b * 31 / 255);
    }

    // a mask: white where the color goes, black everywhere else
    public static byte[] Mask(int size, int across, int[][] tiles)
    {
        int mips = 1; while ((size >> (mips - 1)) > 1) mips++;
        var o = new MemoryStream();
        var head = new byte[128];
        Action<int, uint> put = (at, v) => Buffer.BlockCopy(BitConverter.GetBytes(v), 0, head, at, 4);
        put(0, 0x20534444u); put(4, 124); put(8, 0xA1007u); put(12, (uint)size); put(16, (uint)size); put(20, (uint)(size * size / 2));
        put(28, (uint)mips); put(76, 32); put(80, 4); put(84, 0x31545844u); put(108, 0x401008u);
        o.Write(head, 0, 128);
        for (int level = 0; level < mips; level++)
        {
            int w = Math.Max(1, size >> level), bw = (w + 3) / 4;
            for (int by = 0; by < bw; by++)
                for (int bx = 0; bx < bw; bx++)
                {
                    double x = (bx * 4 + 2) / (double)w, y = (by * 4 + 2) / (double)w;
                    bool white = false;
                    foreach (var t in tiles)
                        if (x >= t[0] / (double)across && x < (t[0] + 1) / (double)across && y >= t[1] / (double)across && y < (t[1] + 1) / (double)across) white = true;
                    var block = new byte[8];
                    if (white) { block[0] = block[1] = block[2] = block[3] = 255; }
                    o.Write(block, 0, 8);
                }
        }
        return o.ToArray();
    }

    // ---- lit windows ----
    // The self-light picture, made from the game's own window picture for the apartments: each window keeps its place,
    // rooms differ in brightness, and the small copies (drawn from farther away) are dimmer, so that far windows fade.
    public const string GlowMask = "textures/74340000000000000000000000000009.dds";
    static readonly int[] Rooms = { 255, 200, 120, 40 };
    const string RoomOf = "200312102320110103022101020102200023232031311230020000000022011200200203232122023320000121202020320222032012120010330200120003000010230010300221";   // 16 across, 9 down
    static readonly int[] Far = { 60, 45, 30, 20, 12, 8 };   // percent of the brightness at each size
    public static byte[] Glow(byte[] dds)
    {
        int w, h, mips; CheckDxt1(dds, out w, out h, out mips);
        var o = (byte[])dds.Clone();
        int off = 128;
        for (int level = 0; level < mips; level++)
        {
            int lw = Math.Max(1, w >> level), lh = Math.Max(1, h >> level), bw = Math.Max(1, (lw + 3) / 4), bh = Math.Max(1, (lh + 3) / 4);
            int share = Far[Math.Min(level, Far.Length - 1)];
            for (int by = 0; by < bh; by++)
                for (int bx = 0; bx < bw; bx++)
                {
                    int at = off + (by * bw + bx) * 8;
                    int c0 = BitConverter.ToUInt16(o, at), c1 = BitConverter.ToUInt16(o, at + 2);
                    if ((c0 >> 11) * 255 / 31 > 60 || (c1 >> 11) * 255 / 31 > 60)
                    {
                        double x = (bx * 4 + 2) / (double)lw, y = (by * 4 + 2) / (double)lh;
                        int k = Rooms[RoomOf[Math.Min(8, (int)(y * 9)) * 16 + Math.Min(15, (int)(x * 16))] - '0'];
                        c0 = c1 = (k * 31 / 255) << 11 | (k * 63 / 255) << 5 | (k * 31 / 255);
                        Buffer.BlockCopy(BitConverter.GetBytes(0u), 0, o, at + 4, 4);
                    }
                    int d0 = Dim(c0, share), d1 = Dim(c1, share);
                    if (c0 > c1 && d0 <= d1) Buffer.BlockCopy(BitConverter.GetBytes(0u), 0, o, at + 4, 4);
                    Buffer.BlockCopy(BitConverter.GetBytes((ushort)d0), 0, o, at, 2);
                    Buffer.BlockCopy(BitConverter.GetBytes((ushort)d1), 0, o, at + 2, 2);
                }
            off += bw * bh * 8;
        }
        return o;
    }
    static int Dim(int v, int share) { return ((v >> 11) * share / 100) << 11 | (((v >> 5) & 63) * share / 100) << 5 | ((v & 31) * share / 100); }

    // the oval the mod's soft box lamps are shaped by (our own picture: 256 x 256, round, fading at the rim)
    public static byte[] Oval()
    {
        const int n = 256;
        var o = new byte[18 + n * n * 4];
        o[2] = 2; o[13] = 1; o[15] = 1; o[16] = 32; o[17] = 0x28;
        for (int y = 0; y < n; y++)
            for (int x = 0; x < n; x++)
            {
                double dx = (x + 0.5) / n * 2 - 1, dy = (y + 0.5) / n * 2 - 1;
                double t = Math.Max(0.0, Math.Min(1.0, (1.0 - Math.Sqrt(dx * dx + dy * dy)) / 0.3));
                byte v = (byte)(255 * t * t * (3 - 2 * t));
                for (int c = 0; c < 4; c++) o[18 + (y * n + x) * 4 + c] = v;
            }
        return o;
    }

    // ---- the material tables ----
    public static void AddMasks(byte[] index, ref byte[] strings, byte[] materials)
    {
        const string bad = "the game's material tables are not the ones this setup knows";
        if (index.Length < 32 || Encoding.ASCII.GetString(strings, 0, 4) != "SRTS" || Encoding.ASCII.GetString(materials, 0, 4) != "SLTM" || (materials.Length - 8) % 160 != 0)
            throw new InvalidDataException(bad);
        int n = I32(index, 8), records = (materials.Length - 8) / 160, blob = 32 + 12 * n;
        if (n <= 0 || blob >= index.Length) throw new InvalidDataException(bad);
        var first = new int[n]; var names = new string[n];
        for (int i = 0; i < n; i++)
        {
            int at = blob + I32(index, 32 + 4 * n + 4 * i), end = at;
            while (index[end] != 0) end++;
            names[i] = Encoding.ASCII.GetString(index, at, end - at);
            first[i] = I32(index, 32 + 8 * n + 4 * i);
        }
        var starts = new List<int>(first); starts.Sort(); starts.Add(records);
        int mask1 = strings.Length - 8, mask2 = mask1 + Mask1.Length + 1;
        var more = new MemoryStream();
        more.Write(strings, 0, strings.Length);
        foreach (var m in new[] { Mask1, Mask2 }) { var b = Encoding.ASCII.GetBytes(m + "\0"); more.Write(b, 0, b.Length); }
        int one = 0, two = 0;
        for (int i = 0; i < n; i++)
        {
            if (!names[i].StartsWith("Structures/Apartment_0", StringComparison.Ordinal)) continue;
            int end = records;
            foreach (int s in starts) if (s > first[i]) { end = s; break; }
            for (int rec = first[i]; rec < end; rec++)
            {
                int r = 8 + 160 * rec, at = 8 + I32(materials, r), stop = at;
                if (at < 8 || at >= strings.Length) continue;
                while (stop < strings.Length && strings[stop] != 0) stop++;
                var diffuse = Encoding.ASCII.GetString(strings, at, stop - at);
                int mask;
                if (diffuse.Contains(Sheet1)) { mask = mask1; one++; }
                else if (diffuse.Contains(Sheet2)) { mask = mask2; two++; }
                else continue;
                if (I32(materials, r + 12) != -1) throw new InvalidDataException(bad);
                Buffer.BlockCopy(BitConverter.GetBytes(mask), 0, materials, r + 12, 4);
                Buffer.BlockCopy(BitConverter.GetBytes(I32(materials, r + 40) | 0x800), 0, materials, r + 40, 4);
            }
        }
        if (one < 8 || two < 4) throw new InvalidDataException(bad);
        // every material drawn with the window picture gets the self-light (they are not only the four buildings' own)
        int glow = (int)more.Length - 8;
        var g = Encoding.ASCII.GetBytes(GlowMask + "\0"); more.Write(g, 0, g.Length);
        for (int rec = 0; rec < records; rec++)
        {
            int r = 8 + 160 * rec, at = 8 + I32(materials, r), stop = at;
            if (at < 8 || at >= strings.Length) continue;
            while (stop < strings.Length && strings[stop] != 0) stop++;
            if (!Encoding.ASCII.GetString(strings, at, stop - at).Contains(Sheet1) || I32(materials, r + 24) != -1) continue;
            Buffer.BlockCopy(BitConverter.GetBytes(glow), 0, materials, r + 24, 4);
            Buffer.BlockCopy(BitConverter.GetBytes(I32(materials, r + 40) | 0x80), 0, materials, r + 40, 4);
        }
        strings = more.ToArray();
    }
}
'@

$files = @("Materials\Structures.mtlbin", "Materials\Structures.mtlbin.strings", "Materials\Structures.mtlbin.materials",
    "textures\74340000000000000000000000000001.dds", "textures\74340000000000000000000000000002.dds",
    "textures\f858e51b9931f0d7aeba1bcdc82af292.dds", "textures\75fca086d20d7f5a9eccc55548c9e9e5.dds",
    "textures\74340000000000000000000000000009.dds", "textures\LightMasks\t4oval.tga")
if ($List) { return $files }
if (-not $Out) { $Out = $Game }
Add-Type -TypeDefinition $code

$matPack = Join-Path $Game "Packs\Preload\materials.hpk"
$texPack = Join-Path $Game "Packs\dirs\Structures.hpk"
$index = [T4Paint]::FromPack($matPack, "materials/Structures.mtlbin")
$strings = [T4Paint]::FromPack($matPack, "materials/Structures.mtlbin.strings")
$materials = [T4Paint]::FromPack($matPack, "materials/Structures.mtlbin.materials")
[T4Paint]::AddMasks($index, [ref] $strings, $materials)

# The wall tiles: column, row (and for a repainted tile the mean color it gets). Accent tiles take each building's color,
# so they are painted a light gray here; the others get a fixed off-white, so that the stripes have something to stand on.
function Tiles { $list = New-Object 'System.Collections.Generic.List[int[]]'; foreach ($t in $args) { $list.Add([int[]] $t) }; return ,($list.ToArray()) }
$gray = 178, 175, 168
$white = 198, 195, 186
$sheet1 = [T4Paint]::FromPack($texPack, "textures/" + [T4Paint]::Sheet1 + ".dds")
$sheet2 = [T4Paint]::FromPack($texPack, "textures/" + [T4Paint]::Sheet2 + ".dds")
$paint1 = [T4Paint]::Repaint($sheet1, 4, (Tiles (@(0, 2) + $gray) (@(1, 1) + $gray) (@(1, 3) + $white)))
$paint2 = [T4Paint]::Repaint($sheet2, 2, (Tiles (@(1, 1) + $gray) (@(0, 1) + $gray) (@(0, 0) + $white)))
$mask1 = [T4Paint]::Mask(512, 4, (Tiles @(0, 2) @(1, 1)))
$mask2 = [T4Paint]::Mask(512, 2, (Tiles @(1, 1) @(0, 1)))

$glow = [T4Paint]::Glow([T4Paint]::FromPack($texPack, "textures/bbf84f2b7638d0640ced1528f84612f0.dds"))
$data = @($index, $strings, $materials, $mask1, $mask2, $paint1, $paint2, $glow, [T4Paint]::Oval())
foreach ($dir in "Materials", "textures", "textures\LightMasks") { [void] [IO.Directory]::CreateDirectory((Join-Path $Out $dir)) }
for ($i = 0; $i -lt $data.Count; $i++) {
    $rel = $files[$i]
    [IO.File]::WriteAllBytes((Join-Path $Out $rel), $data[$i])
    $rel
}
