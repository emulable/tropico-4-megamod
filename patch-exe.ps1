# Patches Tropico4.exe for the mod Tropico 4 Megamod. Version 6: each place is found by its bytes, never by address.
#
# Changes to the exe:
#   1. enlarges the buffer the game draws each letter into, so large text no longer crashes the game
#   2. the text cache (the picture every string on screen is drawn into) is no longer changed here: the mod sets
#      its size from Lua (hr.uiTextureWidth and hr.uiTextureHeight in mod\ui4k.lua). Version 1 of this patch had
#      stored 4096 x 2048 in the exe; apply and -Restore put the game's own 2048 x 1024 back when they find that
#   3. lets a script tell the road tool to ignore the maps' painted "no building here" areas (off until a script asks)
#   4. lets a script choose the game window's frame, for borderless full screen (the usual frame until a script asks)
#   5. draws roads right up to the eye, for walking the city in first person (nothing changes in the usual view)
#   6. lets the game load shaders when it uses more than 2 GB of memory (large cities), where the original crashes
#   7. makes the list of lights 10,000 long instead of 200, so that every building of a city can have its lamps at night
#
#   .\patch-exe.ps1            apply (keeps a backup the first time, in the folder "backup" next to this script)
#   .\patch-exe.ps1 -Restore   put the original bytes back
#   .\patch-exe.ps1 -Status    only say what state the exe is in
#   -Exe and -BackupDir name another exe and backup folder (the mod's Setup passes both).
#
# Tested with the GOG 1.06 build only. Another build of the same game code (Steam's, say) can be patched if every
# place is found in it, and is refused if not. Each site is found by its bytes inside the .text section, and each
# pattern must match exactly one place. These make the exe "unknown", and then the script changes nothing:
#   a pattern with zero or two matches, or a site whose bytes are neither the original nor the patched ones
#   letter sites that do not follow each other inside one function
#   an engine variable that is not 400
#   an exe Windows may load at a different address each time (the road switch holds a fixed address)
# The window's frame, the roads near the eye, the shaders and the lights are the exceptions: if their places are not found,
# everything else is patched all the same, the script says so, and the mod does not offer borderless full screen, or roads
# near the walker's feet stay invisible, or the game keeps the original's limit for shaders, or its 200 lights.
# The mod also runs with an unpatched exe: lines of text are then kept to 64 pixels, roads keep out of the painted
# areas, and there is no borderless full screen.
#
# States, printed first by -Status, apply and -Restore:
#   original        all sites original, text cache 2048 x 1024
#   patched         all sites patched, text cache 2048 x 1024
#   older patch     all sites patched, text cache 4096 x 2048 (what version 1 of this script left)
#   partly patched  some sites patched, some original; apply finishes it (also what versions 2 to 5 left: no window,
#                   road picture, shader or light sites yet)
#   unknown         anything else; refused
# A text cache of any other size is left as it is, and the script says so. Then sites that are all original or all
#   patched read "original sites" or "patched sites" (not the names above), and apply makes no backup of such an exe.
#
# 1. Letter buffer (the function that draws a string into a texture):
#   The function keeps a 64x64 byte buffer on its stack, has stb_truetype rasterise one letter at a time into it
#   with a row width ("stride") of 64, and copies the letter to the texture. Neither size is checked. A letter
#   taller than 64 rows runs past the end of the buffer into the function's own variables and the game dies.
#
#   Patched: a 128 x 256 buffer. The row width is baked into instructions that only have room for a one-byte
#   number (-128..127), so +128 does not fit; -128 does. The rows are therefore stored from the top of the buffer
#   downwards (stride -128), which the rasteriser handles like any other stride:
#     stack frame      0x102C -> 0x80AC bytes  (0x2C of variables, 0x80 spare, 256 rows of 128)
#     buffer address   ebp-0x102C -> ebp-0x12C (the first row; later rows lie below it)
#     stride           +64 -> -128, in the three places it is used
#
# 2. Text cache (no longer patched by this script):
#   Every string on screen is drawn once into a shared texture and copied from there each frame. The game's
#   texture is 2048 x 1024. Free room in it is tracked as a tree of rectangles that only ever get cut smaller, so
#   after a few strings there may be no piece left that is wide enough for a long line; that line is then silently
#   not drawn. At 4K every string is twice as wide and twice as tall, so this happens with lines the game shows
#   normally (movie subtitles, for one). The size is two numbers set once at start-up; everything else reads them.
#
# 3. Roads and the painted no-go areas (the terrain test behind RoadSmoothTerrain):
#   Every map carries a mask painted by its designers ("forced impassable"). The road test refuses any road that
#   touches a masked cell and reports it as "The terrain is unsuitable for construction", although slope has
#   nothing to do with it: on the island DoroDoro 94% of those refusals are the mask, and over half the land is
#   masked. The test runs three quick checks in a row (outside the map, under water, mask), each followed by its
#   own copy of the same seven "return" bytes. Patched: the three checks share one copy, and the room that frees
#   holds one new comparison in front of the mask check: it is skipped when the engine variable const.RoadWidth
#   is not 400. The game creates that variable with the value 400 and never reads it, and no game script touches
#   it, so with nothing else installed the patched exe behaves exactly like the original. mod/t4roads.lua sets
#   it. The real slope limits (30 degrees along the road, 20 across) and the under-water check still apply.
#
#   Version 2 finds the variable by its name and checks that it is registered with the value 400. The patched road
#   block is the original one with its three calls moved and the variable's address put in (Build-RoadPat); restore
#   moves them back (Build-RoadOrig).
#
# 4. The window's frame (borderless full screen):
#   The game knows two window styles, both written into the code: full screen (0x80000000, no frame) and window
#   (0x10CE0000: title bar and border). A window that covers the whole desktop without a frame is what players call
#   borderless full screen. Patched: where the code had 0x10CE0000 it reads the engine variable
#   hr.ShowCollisionsRange. The game creates that variable with the value 100 and never reads it, and no game script
#   touches it. Its first value becomes 0x10CE0000, so with nothing else installed every window looks as before.
#   mod/ui4k.lua sets 0x90000000 (no frame, visible) for borderless; the first value also tells it the patch is there.
#     window created     22 bytes: the style is the variable, or 0x80000000 for full screen
#     mode changed       50 bytes: the original gave the window its frame back only when it came from full screen; now
#                        whenever the window's style is not the variable's, so that a window can also lose its frame
#     first value        100 -> 0x10CE0000
#
# 5. Roads near the eye:
#   A road lies flat on the ground, so the game's shader (Shaders/HR/DL_Mesh.fx) draws it a little nearer to the eye than
#   it is, or the ground would show through. The step it takes is made for a camera high above the city. In first person
#   it is so large that the road within two meters of the eye falls out of the picture, and farther off it covers the
#   feet of whatever stands on it.
#   The game compiles a shader from its text and a list of switches ("...|VTSUVS|ROAD"), and a switch may have a value
#   after a space ("MAX_INST 32"): the word is then replaced by the value wherever it stands in the text. Patched: "ROAD"
#   is followed by one more switch, for a word that only the road's part of the text uses (tcMul). Its value does the
#   word's old work and sets the depth again, with a step of 4% of the distance where the picture begins closer than a
#   meter to the eye (the usual view begins at a meter and a half). No file of the game is changed; the game compiles the
#   new version itself the first time, in a few hundredths of a second, and keeps it with its other shaders.
#     road picture, text        the list with the new switch, in room that is unused at the end of the .rdata section
#     road picture, 1st use     the address of "|ROAD" -> its address in that text
#     road picture, 2nd use     the address of "|TRANSITION|ROAD" -> the start of that text
#   The shaders must be the ones this was made for (Packs\boot\persist\Shaders.hpk next to the exe), else it is left out.
#
# 6. Shaders above 2 GB:
#   The game is marked as able to use 4 GB of memory, but it makes its shaders with D3DXCreateEffect, and that function
#   takes any address above 2 GB for an error unless it is told that the program is a large one. So once the lower 2 GB are
#   full, every shader that is needed for the first time fails (0x8007000E, "out of memory", with more than a gigabyte
#   free): a building or a car is not drawn, and a light crashes the game (a read from address 0 at 0x54BF55 in the GOG
#   exe). Patched: the call's flags, 0x800 -> 0x20800 (D3DXFX_LARGEADDRESSAWARE), in both places that make a shader. With
#   that flag a program must not name a shader's values by text. The game does so in one place, for "VS" and "PS" (without
#   the third change it crashes while a city loads), so that place now asks for their handles first. The room comes from an
#   error message to the log, which is left out; its addresses are kept behind the new code, for -Restore.
#     shader from memory, shader from text      one byte each
#     shader values by name                     116 bytes
#
# 7. The list of lights:
#   The engine gathers the lights that are in view into a list made once, with 200 places of 176 bytes, and drops whatever
#   comes after. A city with a lamp at every wall needs some 1,600. Three numbers say how long the list is; they are raised
#   to 10,000 places (1.7 MB of memory). Nothing else in the program uses the list. mod/t4gfx.lua looks for them.
#     room for the list      35200 -> 1760000 bytes
#     places set up          199 -> 9999 (counted down to 0)
#     the list is full at    200 -> 10000
param(
    [switch] $Restore,
    [switch] $Status,
    [string] $Exe = "",
    [string] $BackupDir = ""
)
$ErrorActionPreference = "Stop"
$Latin = [Text.Encoding]::GetEncoding(28591)     # ISO-8859-1: one character per byte, so match positions are byte positions
$Sha = [Security.Cryptography.SHA256]::Create()
$game = Split-Path $PSScriptRoot -Parent
if ($Exe -eq "") { $Exe = Join-Path $game "Tropico4.exe" }
if ($BackupDir -eq "") { $BackupDir = Join-Path $PSScriptRoot "backup" }
$BackupDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($BackupDir)
$backupFile = Join-Path $BackupDir "Tropico4.exe.original"

# The letter sites. Each pattern has one capture group: the exact bytes that change. The rest is context that must match.
# L1 cannot use a wildcard: "55 8B EC B8 [4] E8" alone matches 62 functions, so both exact immediates are listed.
$specs = @(
    @{ Name = "L1 letter frame size";     Rx = '\x55\x8B\xEC\xB8(\x2C\x10\x00\x00|\xAC\x80\x00\x00)\xE8'; Orig = "2C 10 00 00";     Pat = "AC 80 00 00" },
    @{ Name = "L2 letter buffer address"; Rx = '\x8D\x95([\s\S]{4})\xD9\x54\x24\x04\xD9\x1C\x24\x6A';    Orig = "D4 EF FF FF";     Pat = "D4 FE FF FF" },
    @{ Name = "L3 letter stride";         Rx = '\xD9\x1C\x24\x6A([\s\S])\x56\x57\x52\x50\xE8';            Orig = "40";             Pat = "80" },
    @{ Name = "L4 letter first row";      Rx = '([\s\S]{5})\x2B\xF0\x8D\x1C\x8B';                         Orig = "8B D0 C1 E2 06"; Pat = "6B D0 80 66 90" },
    @{ Name = "L5 letter copy buffer";    Rx = '\x8D\x94\x15([\s\S]{4})';                                Orig = "D4 EF FF FF";     Pat = "D4 FE FF FF" },
    @{ Name = "L6 letter next row";       Rx = '\x83\xC2([\s\S])\xFF\x4D\x10\x75';                        Orig = "40";             Pat = "80" }
)
# The road block, original form (calls at 0, 19, 40) and patched form (calls at 0, 9, 30; the variable's address at 20).
# Each capture group is a call displacement (or the variable's address in the patched form).
$RoadOrigRx = '\xE8([\s\S]{4})\x84\xC0\x74\x0A\x8D\x43\x02\x5F\x5E\x5B\x8B\xE5\x5D\xC3\xE8([\s\S]{4})\x84\xC0\x74\x0C\xB8\x01\x00\x00\x00\x5F\x5E\x5B\x8B\xE5\x5D\xC3\xE8([\s\S]{4})\x84\xC0\x74\x0C\xB8\x03\x00\x00\x00\x5F\x5E\x5B\x8B\xE5\x5D\xC3'
$RoadPatRx = '\xE8([\s\S]{4})\x84\xC0\x75\x23\xE8([\s\S]{4})\x84\xC0\x75\x1F\x81\x3D([\s\S]{4})\x90\x01\x00\x00\x75\x1F\xE8([\s\S]{4})\x84\xC0\x74\x16\x8D\x43\x03\xEB\x08\x8D\x43\x02\xEB\x03\x8D\x43\x01\x5F\x5E\x5B\x8B\xE5\x5D\xC3\x90\x90'

# The window sites, original and patched form. The groups are addresses, which differ from build to build.
# "created": the patched form holds the variable's address. "changed": groups are the window flags, the window handle,
# the flags again, the style, SetWindowLongA and the call that places the window; the patched form has the variable first.
$WinMakeOrig = "8A C3 24 01 0F BE C0 F7 D8 1B C0 52 25 00 00 32 6F 05 00 00 CE 10"
$WinMakePatRx = '\x52\xB8\x00\x00\x00\x80\xF6\xC3\x01\x75\x05\xA1([\s\S]{4})\x90\x90\x90\x90\x90\x90'
$WinMoveOrigRx = '\xF6\x05([\s\S]{4})\x01\x74\x29\xA1([\s\S]{4})\x83\x25([\s\S]{4})\xFE\x68\x00\x00\xCE\x10\x6A\xF0\x50\xC7\x05([\s\S]{4})\x00\x00\xCE\x10\xFF\x15([\s\S]{4})\xE8([\s\S]{4})'
$WinMovePatRx = '\x8B\x0D([\s\S]{4})\x3B\x0D([\s\S]{4})\x74\x24\x83\x25([\s\S]{4})\xFE\x89\x0D([\s\S]{4})\x51\x6A\xF0\xFF\x35([\s\S]{4})\xFF\x15([\s\S]{4})\xE8([\s\S]{4})\x90\x90\x90'
$WinVar = "hr.ShowCollisionsRange"
$WinFrame = 0x10CE0000

# Roads near the eye. The value of the switch must hold no space, no "|" and at most 230 characters.
$NearOld1 = "|ROAD"
$NearOld2 = "|TRANSITION|ROAD"
$NearValue = "q,h=OUT.pos.z=mul(wpos,ViewProjection).z-min(2/max(OUT.pos.w,.3),OUT.pos.w-mul(wpos,ViewProjection).z<1?.04*(OUT.pos.w-mul(wpos,ViewProjection).z):9),i=q=4,j"
$NearText = $NearOld2 + "|tcMul " + $NearValue
# (Whoever changes this text later: an exe that holds the present one must still be known, for patching and for -Restore.
#  Keep the present text in a list of older ones and take it for "patched" further down, or players are left with the backup copy only.)
$NearPack = "Packs\boot\persist\Shaders.hpk"
$NearPackHash = "36BB4495D6B18F0B744CB51A2F9EE708E82159AC3BE0F1BE139A38578392C2D0"

# Shaders above 2 GB. The group is the byte that changes; the calls at the end must go to the same function.
$FxRx1 = '\x57\x6A\x00\x68\x00\x08([\s\S])\x00\x6A\x00\x6A\x00\x52\x50\x51\xE8([\s\S]{4})'
$FxRx2 = '\x57\x6A\x00\x68\x00\x08([\s\S])\x00\x8D\x45[\s\S]\x50\x8B\x45\x0C\x8D\x8D[\s\S]{4}\x51\x8B\x0D[\s\S]{4}\x52\x50\x51\xE8([\s\S]{4})'

# Shader values by name: original and patched form. The groups are the texts "VS" and "PS" and the seven addresses of the
# error message; the message's two calls stay in place when restored, so their distances are kept as they are.
$FxNameOrigRx = '\x8B\x46\x10\x57\xC7\x03\x00\x00\x00\x00\x8B\x08\x8B\x91\xDC\x00\x00\x00\x68([\s\S]{4})\x50\xFF\xD2\x8B\x46\x10\x8B\x08\x8B\x91\xD8\x00\x00\x00\x53\x68([\s\S]{4})\x50\xFF\xD2\x83\x3F\x00\x5F\x5B\x75\x3F\xC7\x86\xE0\x01\x00\x00\x00\x00\x00\x00\x80\x3D([\s\S]{4})\x00\x74\x2C\x68([\s\S]{4})\x68([\s\S]{4})\xE8([\s\S]{4})\x83\xC4\x08\x84\xC0\x75\x16\x8B\x46\x2C\x50\x68([\s\S]{4})\x68([\s\S]{4})\xE8([\s\S]{4})\x83\xC4\x0C'
$FxNamePatRx = '\x83\x23\x00\x8B\x46\x10\x8B\x08\x68([\s\S]{4})\x6A\x00\x50\xFF\x51\x24\x57\x50\x8B\x46\x10\x8B\x08\x50\xFF\x91\xDC\x00\x00\x00\x8B\x46\x10\x8B\x08\x68([\s\S]{4})\x6A\x00\x50\xFF\x51\x24\x53\x50\x8B\x46\x10\x8B\x08\x50\xFF\x91\xD8\x00\x00\x00\x83\x3F\x00\x5F\x5B\x75\x2E\xC7\x86\xE0\x01\x00\x00\x00\x00\x00\x00\xEB\x22([\s\S]{4})([\s\S]{4})([\s\S]{4})([\s\S]{4})([\s\S]{4})([\s\S]{4})([\s\S]{4})\x90\x90\x90\x90\x90\x90'

function Stop-Patch([string] $msg) { Write-Output $msg; exit 1 }

function Hex-Bytes([string] $hex) {
    return ,([byte[]] ($hex -split ' ' | ForEach-Object { [Convert]::ToByte($_, 16) }))
}

# Bytes as a regex: every byte becomes \xHH, so the pattern matches exactly that byte.
function Rx-Bytes([byte[]] $b) { -join ($b | ForEach-Object { '\x{0:X2}' -f $_ }) }

function Get-Slice([byte[]] $src, [int] $off, [int] $len) {
    $r = New-Object byte[] $len
    [Array]::Copy($src, $off, $r, 0, $len)
    return ,$r
}

function Hash-Of([byte[]] $b) { -join ($Sha.ComputeHash($b) | ForEach-Object { '{0:X2}' -f $_ }) }

function Same-Bytes([byte[]] $a, [byte[]] $b) { $a.Length -eq $b.Length -and (Hash-Of $a) -eq (Hash-Of $b) }

# PE header: the image base and the section table. Only PE32 (the game's 32-bit exe) is accepted.
function Read-Pe([byte[]] $d) {
    if ($d.Length -lt 0x200) { return $null }
    $pe = [BitConverter]::ToInt32($d, 0x3C)
    if ($pe -lt 0 -or ($pe + 24) -gt $d.Length) { return $null }
    if ($d[$pe] -ne 0x50 -or $d[$pe + 1] -ne 0x45 -or $d[$pe + 2] -ne 0 -or $d[$pe + 3] -ne 0) { return $null }
    $nsec = [int] [BitConverter]::ToUInt16($d, $pe + 6)
    $optSize = [int] [BitConverter]::ToUInt16($d, $pe + 20)
    $opt = $pe + 24
    if ([BitConverter]::ToUInt16($d, $opt) -ne 0x10B) { return $null }
    $secs = @()
    for ($i = 0; $i -lt $nsec; $i++) {
        $h = $opt + $optSize + 40 * $i
        $secs += [pscustomobject]@{
            Name  = $Latin.GetString($d, $h, 8).TrimEnd([char] 0)
            VSize = [int64] [BitConverter]::ToUInt32($d, $h + 8)
            VA    = [int64] [BitConverter]::ToUInt32($d, $h + 12)
            RSize = [int64] [BitConverter]::ToUInt32($d, $h + 16)
            Raw   = [int64] [BitConverter]::ToUInt32($d, $h + 20)
        }
    }
    # Movable: Windows may load it at another address (dynamic base set, and relocation data not stripped).
    $movable = ([BitConverter]::ToUInt16($d, $opt + 70) -band 0x40) -ne 0 -and ([BitConverter]::ToUInt16($d, $pe + 22) -band 1) -eq 0
    return [pscustomobject]@{ ImageBase = [int64] [BitConverter]::ToUInt32($d, $opt + 28); Sections = $secs; Movable = $movable }
}

# Address in memory of a file offset (image base + section address + offset inside the section).
function Addr-Of($pe, [int64] $F) {
    foreach ($s in $pe.Sections) {
        if ($F -ge $s.Raw -and $F -lt ($s.Raw + $s.RSize)) { return ($pe.ImageBase + $s.VA + ($F - $s.Raw)) }
    }
    return $null
}

# The original road block with its three calls relocated: each displacement is target - (address after the call).
function Build-RoadOrig([int64] $base, [int64[]] $tg) {
    $b = Hex-Bytes "E8 00 00 00 00 84 C0 74 0A 8D 43 02 5F 5E 5B 8B E5 5D C3 E8 00 00 00 00 84 C0 74 0C B8 01 00 00 00 5F 5E 5B 8B E5 5D C3 E8 00 00 00 00 84 C0 74 0C B8 03 00 00 00 5F 5E 5B 8B E5 5D C3"
    $pos = @(0, 19, 40)
    for ($i = 0; $i -lt 3; $i++) {
        $disp = [BitConverter]::GetBytes([int32] ($tg[$i] - ($base + $pos[$i] + 5)))
        [Array]::Copy($disp, 0, $b, $pos[$i] + 1, 4)
    }
    return ,$b
}

# The patched road block: the calls are moved to 0, 9 and 30, and the variable's address (const.RoadWidth) goes in at 20.
function Build-RoadPat([int64] $base, [int64[]] $tg, [int64] $var) {
    $b = Hex-Bytes "E8 00 00 00 00 84 C0 75 23 E8 00 00 00 00 84 C0 75 1F 81 3D 00 00 00 00 90 01 00 00 75 1F E8 00 00 00 00 84 C0 74 16 8D 43 03 EB 08 8D 43 02 EB 03 8D 43 01 5F 5E 5B 8B E5 5D C3 90 90"
    $pos = @(0, 9, 30)
    for ($i = 0; $i -lt 3; $i++) {
        $disp = [BitConverter]::GetBytes([int32] ($tg[$i] - ($base + $pos[$i] + 5)))
        [Array]::Copy($disp, 0, $b, $pos[$i] + 1, 4)
    }
    [Array]::Copy([BitConverter]::GetBytes([uint32] $var), 0, $b, 20, 4)
    return ,$b
}

function Put-Dword([byte[]] $b, [int] $at, [int64] $v) { [Array]::Copy([BitConverter]::GetBytes([uint32] $v), 0, $b, $at, 4) }

# The two forms of the mode change. $a: the addresses of the flags, the window handle, the style, SetWindowLongA (its
# import slot) and the function that places the window. The call sits at 45 in the original and at 42 in the patched form.
function Build-WinMoveOrig([int64] $base, [int64[]] $a) {
    $b = Hex-Bytes "F6 05 00 00 00 00 01 74 29 A1 00 00 00 00 83 25 00 00 00 00 FE 68 00 00 CE 10 6A F0 50 C7 05 00 00 00 00 00 00 CE 10 FF 15 00 00 00 00 E8 00 00 00 00"
    Put-Dword $b 2 $a[0]; Put-Dword $b 10 $a[1]; Put-Dword $b 16 $a[0]; Put-Dword $b 31 $a[2]; Put-Dword $b 41 $a[3]
    [Array]::Copy([BitConverter]::GetBytes([int32] ($a[4] - ($base + 50))), 0, $b, 46, 4)
    return ,$b
}
function Build-WinMovePat([int64] $base, [int64[]] $a, [int64] $var) {
    $b = Hex-Bytes "8B 0D 00 00 00 00 3B 0D 00 00 00 00 74 24 83 25 00 00 00 00 FE 89 0D 00 00 00 00 51 6A F0 FF 35 00 00 00 00 FF 15 00 00 00 00 E8 00 00 00 00 90 90 90"
    Put-Dword $b 2 $var; Put-Dword $b 8 $a[2]; Put-Dword $b 16 $a[0]; Put-Dword $b 23 $a[2]; Put-Dword $b 32 $a[1]; Put-Dword $b 38 $a[3]
    [Array]::Copy([BitConverter]::GetBytes([int32] ($a[4] - ($base + 47))), 0, $b, 43, 4)
    return ,$b
}

# The three window sites, or the reason why this exe has none that can be patched (then the rest is patched without them).
function Get-WindowSites($pe, [byte[]] $d, [string] $all, [string] $txt, [int64] $tRaw) {
    $r = [pscustomobject]@{ Items = @(); Problem = ""; Touched = $false }
    $v = Get-Registration $pe $d $all $txt $tRaw $WinVar
    # Touched: a patched piece is in the exe, whatever else is wrong with it. Then it is refused, not patched around.
    $r.Touched = [regex]::IsMatch($txt, $WinMakePatRx) -or [regex]::IsMatch($txt, $WinMovePatRx) -or ($v.Found -and $v.Value -eq $WinFrame)
    if (-not $v.Found) { $r.Problem = $WinVar + ": " + $v.Problem; return $r }
    $new = {
        param($name, $off, $len, $orig, $pat)
        $it = [pscustomobject]@{ Name = $name; Found = $true; Count = 1; Off = [int64] $off; Len = $len; Addr = (Addr-Of $pe ([int64] $off)); State = "other"; Cur = (Get-Slice $d ([int] $off) $len); Orig = $orig; Pat = $pat }
        if (Same-Bytes $it.Cur $it.Orig) { $it.State = "original" } elseif (Same-Bytes $it.Cur $it.Pat) { $it.State = "patched" }
        $it
    }
    $orig = Hex-Bytes $WinMakeOrig
    $ms = @([regex]::Matches($txt, (Rx-Bytes $orig))) + @([regex]::Matches($txt, $WinMakePatRx))
    if ($ms.Count -ne 1) { $r.Problem = "'window created' is found " + $ms.Count + " times"; return $r }
    $pat = Hex-Bytes "52 B8 00 00 00 80 F6 C3 01 75 05 A1 00 00 00 00 90 90 90 90 90 90"
    Put-Dword $pat 12 $v.ValAddr
    $make = & $new "window created" ($tRaw + $ms[0].Index) 22 $orig $pat

    $mo = @([regex]::Matches($txt, $WinMoveOrigRx)); $mp = @([regex]::Matches($txt, $WinMovePatRx))
    if (($mo.Count + $mp.Count) -ne 1) { $r.Problem = "'window mode changed' is found " + ($mo.Count + $mp.Count) + " times"; return $r }
    if ($mo.Count -eq 1) { $m = $mo[0]; $gi = @(1, 2, 4, 5, 6); $call = 45 } else { $m = $mp[0]; $gi = @(3, 5, 2, 6, 7); $call = 42 }
    $off = $tRaw + $m.Index
    $base = Addr-Of $pe $off
    $a = @()
    for ($i = 0; $i -lt 4; $i++) { $a += [int64] [BitConverter]::ToUInt32($d, [int] ($tRaw + $m.Groups[$gi[$i]].Index)) }
    $a += [int64] ($base + $call + 5 + [BitConverter]::ToInt32($d, [int] ($tRaw + $m.Groups[$gi[4]].Index)))
    $move = & $new "window mode changed" $off 50 (Build-WinMoveOrig $base ([int64[]] $a)) (Build-WinMovePat $base ([int64[]] $a) $v.ValAddr)
    $first = & $new "window style, first value" $v.ValOff 4 (Hex-Bytes "64 00 00 00") (Hex-Bytes "00 00 CE 10")

    $items = @($make, $move, $first)
    # The game must not use the variable itself: its address is in the code once (where it gets its first value), and
    # once more in each patched site.
    $uses = [regex]::Matches($txt, (Rx-Bytes ([BitConverter]::GetBytes([uint32] $v.ValAddr)))).Count
    $mine = 1 + @(@($make, $move) | Where-Object { $_.State -eq "patched" }).Count
    $bad = @($items | Where-Object { $_.State -eq "other" })
    if ($bad.Count -gt 0) { $r.Problem = "'" + $bad[0].Name + "' has bytes that are neither original nor patched" }
    elseif ($uses -ne $mine) { $r.Problem = $WinVar + " is used in " + $uses + " places of the code, not " + $mine }
    $r.Items = $items
    return $r
}

# The three sites of the road's picture, or the reason why this exe has none that can be patched.
function Get-NearSites($pe, [byte[]] $d, [string] $all, [string] $txt, [int64] $tRaw, [string] $folder) {
    $r = [pscustomobject]@{ Items = @(); Problem = ""; Touched = $false }
    $bytes = $Latin.GetBytes($NearText + "`0")
    $r.Touched = $all.Contains("|tcMul ")
    $sec = @($pe.Sections | Where-Object { $_.Name -eq ".rdata" })
    if ($sec.Count -ne 1) { $r.Problem = "the .rdata section is not found exactly once"; return $r }
    # The room: from the end of what the section uses to the end of what the file holds of it, inside its last page.
    $s = $sec[0]
    $from = [int64] ([Math]::Ceiling($s.VSize / 4) * 4)
    if ($s.VSize -le 0 -or ($from + $bytes.Length + 4) -gt $s.RSize -or [Math]::Floor(($from + $bytes.Length) / 4096) -ne [Math]::Floor(($s.VSize - 1) / 4096)) {
        $r.Problem = "there is no room for its text at the end of .rdata"; return $r
    }
    $room = [int] ($s.Raw + $from)
    $textAddr = Addr-Of $pe ([int64] $room)
    $new = {
        param($name, $off, $orig, $pat)
        $it = [pscustomobject]@{ Name = $name; Found = $true; Count = 1; Off = [int64] $off; Len = $orig.Length; Addr = (Addr-Of $pe ([int64] $off)); State = "other"; Cur = (Get-Slice $d ([int] $off) $orig.Length); Orig = $orig; Pat = $pat }
        if (Same-Bytes $it.Cur $it.Orig) { $it.State = "original" } elseif (Same-Bytes $it.Cur $it.Pat) { $it.State = "patched" }
        $it
    }
    $items = @(& $new "road picture, text" $room (New-Object byte[] $bytes.Length) $bytes)
    $n = 0
    foreach ($old in $NearOld1, $NearOld2) {
        $n++
        $hits = [regex]::Matches($all, '\x00' + [regex]::Escape($old) + '\x00')
        if ($hits.Count -ne 1) { $r.Problem = "'" + $old + "' is found " + $hits.Count + " times"; return $r }
        $was = [BitConverter]::GetBytes([uint32] (Addr-Of $pe ([int64] ($hits[0].Index + 1))))
        $at = [int64] ($textAddr + $NearOld2.Length - $old.Length)
        $now = [BitConverter]::GetBytes([uint32] $at)
        $ms = @([regex]::Matches($txt, '\x68' + (Rx-Bytes $was))) + @([regex]::Matches($txt, '\x68' + (Rx-Bytes $now)))
        if ($ms.Count -ne 1) { $r.Problem = "the use of '" + $old + "' is found " + $ms.Count + " times"; return $r }
        $items += & $new ("road picture, " + @("1st", "2nd")[$n - 1] + " use") ($tRaw + $ms[0].Index + 1) $was $now
    }
    $bad = @($items | Where-Object { $_.State -eq "other" })
    if ($bad.Count -gt 0) { $r.Problem = "'" + $bad[0].Name + "' has bytes that are neither original nor patched"; return $r }
    if (@($items | Where-Object { $_.State -eq "patched" }).Count -gt 0) { $r.Touched = $true }
    elseif ($folder -ne "") {
        $pack = Join-Path $folder $NearPack
        if ((Test-Path -LiteralPath $pack) -and (Hash-Of ([IO.File]::ReadAllBytes($pack))) -ne $NearPackHash) { $r.Problem = "the game's shaders are not the ones it was made for"; return $r }
    }
    $r.Items = $items
    return $r
}

# The two shader sites, or the reason why this exe has none that can be patched.
# The bytes a pattern of plain bytes and four-byte groups stands for, with the groups of a match put in.
function Fill-Rx([string] $rx, $m) {
    $out = New-Object System.Collections.Generic.List[byte]
    $k = 0
    foreach ($x in [regex]::Matches($rx, '\\x([0-9A-F]{2})|\(\[\\s\\S\]\{4\}\)')) {
        if ($x.Groups[1].Success) { $out.Add([Convert]::ToByte($x.Groups[1].Value, 16)) }
        else { $k++; $out.AddRange([byte[]] $Latin.GetBytes($m.Groups[$k].Value)) }
    }
    return ,([byte[]] $out.ToArray())
}

function Get-ShaderSites($pe, [byte[]] $d, [string] $txt, [int64] $tRaw) {
    $r = [pscustomobject]@{ Items = @(); Problem = ""; Touched = $false }
    $items = @(); $goal = @()
    foreach ($s in @(@{ Name = "shader from memory"; Rx = $FxRx1 }, @{ Name = "shader from text"; Rx = $FxRx2 })) {
        $ms = [regex]::Matches($txt, $s.Rx)
        if (@($ms | Where-Object { [int] $_.Groups[1].Value[0] -eq 2 }).Count -gt 0) { $r.Touched = $true }
        if ($ms.Count -ne 1) { $r.Problem = "'" + $s.Name + "' is found " + $ms.Count + " times"; continue }
        $off = [int64] ($tRaw + $ms[0].Groups[1].Index)
        $it = [pscustomobject]@{ Name = $s.Name; Found = $true; Count = 1; Off = $off; Len = 1; Addr = (Addr-Of $pe $off); State = "other"; Cur = (Get-Slice $d ([int] $off) 1); Orig = (Hex-Bytes "00"); Pat = (Hex-Bytes "02") }
        if ($it.Cur[0] -eq 0) { $it.State = "original" } elseif ($it.Cur[0] -eq 2) { $it.State = "patched" }
        if ($it.State -eq "other") { $r.Problem = "'" + $s.Name + "' has bytes that are neither original nor patched" }
        $c = [int64] ($tRaw + $ms[0].Groups[2].Index)
        $goal += [int64] ((Addr-Of $pe $c) + 4 + [BitConverter]::ToInt32($d, [int] $c))
        $items += $it
    }
    if ($r.Problem -ne "") { return $r }
    if ($goal[0] -ne $goal[1]) { $r.Problem = "the two places that make a shader call different functions"; return $r }
    $mo = [regex]::Matches($txt, $FxNameOrigRx)
    $mp = [regex]::Matches($txt, $FxNamePatRx)
    if ($mp.Count -gt 0) { $r.Touched = $true }
    if (($mo.Count + $mp.Count) -ne 1) { $r.Problem = "'shader values by name' is found " + ($mo.Count + $mp.Count) + " times"; return $r }
    $m = if ($mo.Count -eq 1) { $mo[0] } else { $mp[0] }
    $off = [int64] ($tRaw + $m.Index)
    $it = [pscustomobject]@{ Name = "shader values by name"; Found = $true; Count = 1; Off = $off; Len = $m.Length; Addr = (Addr-Of $pe $off); State = "other"; Cur = (Get-Slice $d ([int] $off) $m.Length); Orig = (Fill-Rx $FxNameOrigRx $m); Pat = (Fill-Rx $FxNamePatRx $m) }
    if (Same-Bytes $it.Cur $it.Orig) { $it.State = "original" } elseif (Same-Bytes $it.Cur $it.Pat) { $it.State = "patched" }
    $items += $it
    $r.Items = $items
    return $r
}

# The three numbers of the list of lights, or the reason why this exe has none that can be patched. In the first pattern
# the groups are the room in bytes and the count of places to set up; in the second, the number the list is full at.
$LightRx1 = '\x68([\s\S]{4})\xE8[\s\S]{4}\x83\xC4\x04[\s\S]{1,3}?\x74[\s\S]\x0F\x57\xC0\xBA([\s\S]{4})\x8D\x48\x38'
$LightRx2 = '\x40\x81\xC3\xB0\x00\x00\x00\x89\x45[\s\S](?:\x8B[\s\S])?\x3D([\s\S]{4})\x7D'

function Get-LightSites($pe, [byte[]] $d, [string] $txt, [int64] $tRaw) {
    $r = [pscustomobject]@{ Items = @(); Problem = ""; Touched = $false }
    $new = {
        param($name, $group, [string] $orig, [string] $pat)
        $off = [int64] ($tRaw + $group.Index)
        $it = [pscustomobject]@{ Name = $name; Found = $true; Count = 1; Off = $off; Len = 4; Addr = (Addr-Of $pe $off); State = "other"; Cur = (Get-Slice $d ([int] $off) 4); Orig = (Hex-Bytes $orig); Pat = (Hex-Bytes $pat) }
        if (Same-Bytes $it.Cur $it.Orig) { $it.State = "original" } elseif (Same-Bytes $it.Cur $it.Pat) { $it.State = "patched" }
        $it
    }
    $a = [regex]::Matches($txt, $LightRx1)
    $b = [regex]::Matches($txt, $LightRx2)
    if ($a.Count -ne 1) { $r.Problem = "'room for the lights' is found " + $a.Count + " times"; return $r }
    if ($b.Count -ne 1) { $r.Problem = "'the list of lights is full' is found " + $b.Count + " times"; return $r }
    $items = @(
        (& $new "lights, room for the list" $a[0].Groups[1] "80 89 00 00" "00 DB 1A 00"),
        (& $new "lights, places set up" $a[0].Groups[2] "C7 00 00 00" "0F 27 00 00"),
        (& $new "lights, list is full" $b[0].Groups[1] "C8 00 00 00" "10 27 00 00")
    )
    $r.Touched = @($items | Where-Object { $_.State -eq "patched" }).Count -gt 0
    $bad = @($items | Where-Object { $_.State -eq "other" })
    if ($bad.Count -gt 0) { $r.Problem = "'" + $bad[0].Name + "' has bytes that are neither original nor patched"; return $r }
    $r.Items = $items
    return $r
}

# An engine variable is registered by its name: the NUL-terminated name is in the file once, its push is in .text
# once, and the first two C7 05 stores after that push are the object's vtable store and the store of the value.
# The value must sit at object + 0x10 (that address is the variable's address).
function Get-Registration($pe, [byte[]] $d, [string] $all, [string] $txt, [int64] $tRaw, [string] $name) {
    $r = [pscustomobject]@{ Name = $name; Found = $false; Problem = ""; ValAddr = [int64] 0; Value = [int64] 0; ValOff = [int64] 0 }
    $hits = [regex]::Matches($all, [regex]::Escape($name) + '\x00')
    if ($hits.Count -ne 1) { $r.Problem = "the name is found " + $hits.Count + " times"; return $r }
    $va = Addr-Of $pe ([int64] $hits[0].Index)
    if ($null -eq $va) { $r.Problem = "the name is outside the sections"; return $r }
    $pushes = [regex]::Matches($txt, '\x68' + (Rx-Bytes ([BitConverter]::GetBytes([uint32] $va))))
    if ($pushes.Count -ne 1) { $r.Problem = "its push is found " + $pushes.Count + " times in .text"; return $r }
    $after = $pushes[0].Index + 5
    $win = $txt.Substring($after, [Math]::Min(48, $txt.Length - $after))
    $st = [regex]::Matches($win, '\xC7\x05')
    if ($st.Count -lt 2) { $r.Problem = "there are fewer than two C7 05 stores after its push"; return $r }
    $s1 = $after + $st[0].Index
    $s2 = $after + $st[1].Index
    $obj = [int64] [BitConverter]::ToUInt32($d, [int] ($tRaw + $s1 + 2))
    $r.ValAddr = [int64] [BitConverter]::ToUInt32($d, [int] ($tRaw + $s2 + 2))
    $r.Value = [int64] [BitConverter]::ToUInt32($d, [int] ($tRaw + $s2 + 6))
    $r.ValOff = $tRaw + $s2 + 6
    if ($r.ValAddr -ne ($obj + 16)) { $r.Problem = "the value is not stored at the object + 0x10"; return $r }
    $r.Found = $true
    return $r
}

# Reads an exe and works out every site, the state, and any problem. Nothing is written here.
function Get-Layout([byte[]] $d) {
    $L = [pscustomobject]@{ State = "unknown"; Note = ""; Problems = @(); Items = @(); Pair = "missing"; VarR = $null; WR = $null; HR = $null }
    $pe = Read-Pe $d
    if ($null -eq $pe) { $L.Problems = @("not a 32-bit PE exe"); return $L }
    $tsec = @($pe.Sections | Where-Object { $_.Name -eq ".text" })
    if ($tsec.Count -ne 1) { $L.Problems = @("the .text section is not found exactly once"); return $L }
    $t = $tsec[0]
    $tlen = $t.RSize
    if ($t.VSize -gt 0 -and $t.VSize -lt $t.RSize) { $tlen = $t.VSize }
    $txt = $Latin.GetString($d, [int] $t.Raw, [int] $tlen)
    $all = $Latin.GetString($d)

    $items = @()
    foreach ($s in $specs) {
        $ms = [regex]::Matches($txt, $s.Rx)
        $it = [pscustomobject]@{ Name = $s.Name; Found = ($ms.Count -eq 1); Count = $ms.Count; Off = [int64] 0; Len = 0; Addr = [int64] 0; State = "other"; Cur = $null; Orig = (Hex-Bytes $s.Orig); Pat = (Hex-Bytes $s.Pat) }
        if ($ms.Count -eq 1) {
            $g = $ms[0].Groups[1]
            $it.Off = $t.Raw + $g.Index
            $it.Len = $g.Length
            $it.Addr = Addr-Of $pe $it.Off
            $it.Cur = Get-Slice $d ([int] $it.Off) $it.Len
            if (Same-Bytes $it.Cur $it.Orig) { $it.State = "original" }
            elseif (Same-Bytes $it.Cur $it.Pat) { $it.State = "patched" }
        }
        $items += $it
    }
    # The letter sites are parts of one function (in the GOG exe the last is 0x1D1 bytes after the first).
    $oneFunction = $true
    for ($i = 1; $i -lt $items.Count; $i++) {
        if (-not ($items[$i].Found -and $items[$i - 1].Found)) { continue }
        if ($items[$i].Off -le $items[$i - 1].Off -or ($items[$i].Off - $items[0].Off) -gt 0x400) { $oneFunction = $false }
    }

    $VarR = Get-Registration $pe $d $all $txt $t.Raw "const.RoadWidth"
    $WR = Get-Registration $pe $d $all $txt $t.Raw "hr.uiTextureWidth"
    $HR = Get-Registration $pe $d $all $txt $t.Raw "hr.uiTextureHeight"

    $rO = [regex]::Matches($txt, $RoadOrigRx)
    $rP = [regex]::Matches($txt, $RoadPatRx)
    $road = [pscustomobject]@{ Name = "road terrain test"; Found = (($rO.Count + $rP.Count) -eq 1); Count = ($rO.Count + $rP.Count); Off = [int64] 0; Len = 61; Addr = [int64] 0; State = "other"; Cur = $null; Orig = $null; Pat = $null }
    if ($road.Found) {
        if ($rO.Count -eq 1) { $m = $rO[0]; $gi = @(1, 2, 3); $pp = @(0, 19, 40) }
        else { $m = $rP[0]; $gi = @(1, 2, 4); $pp = @(0, 9, 30) }
        $road.Off = $t.Raw + $m.Index
        $road.Cur = Get-Slice $d ([int] $road.Off) 61
        $base = Addr-Of $pe $road.Off
        $road.Addr = $base
        $tg = @()
        for ($i = 0; $i -lt 3; $i++) {
            $g = $m.Groups[$gi[$i]]
            $disp = [BitConverter]::ToInt32($d, [int] ($t.Raw + $g.Index))
            $tg += [int64] ($base + $pp[$i] + 5 + $disp)
        }
        $road.Orig = Build-RoadOrig $base ([int64[]] $tg)
        if ($VarR.Found) { $road.Pat = Build-RoadPat $base ([int64[]] $tg) $VarR.ValAddr }
        if (Same-Bytes $road.Cur $road.Orig) { $road.State = "original" }
        elseif ($null -ne $road.Pat -and (Same-Bytes $road.Cur $road.Pat)) { $road.State = "patched" }
    }
    $items += $road

    # The window sites are left out, not refused, when this exe does not have them (but not when some are patched already).
    $win = Get-WindowSites $pe $d $all $txt $t.Raw
    if ($win.Problem -eq "") { $items += $win.Items }
    $near = Get-NearSites $pe $d $all $txt $t.Raw (Split-Path $Exe -Parent)
    if ($near.Problem -eq "") { $items += $near.Items }
    $fx = Get-ShaderSites $pe $d $txt $t.Raw
    if ($fx.Problem -eq "") { $items += $fx.Items }
    $li = Get-LightSites $pe $d $txt $t.Raw
    if ($li.Problem -eq "") { $items += $li.Items }

    $pair = "missing"
    if ($WR.Found -and $HR.Found) {
        if ($WR.Value -eq 2048 -and $HR.Value -eq 1024) { $pair = "original" }
        elseif ($WR.Value -eq 4096 -and $HR.Value -eq 2048) { $pair = "older" }
        else { $pair = "other" }
    }

    $probs = @()
    foreach ($it in $items) {
        if (-not $it.Found) { $probs += ("'" + $it.Name + "' is found " + $it.Count + " times; it must be exactly 1") }
        elseif ($it.State -eq "other") { $probs += ("'" + $it.Name + "' has bytes that are neither original nor patched") }
    }
    if (-not $oneFunction) { $probs += "the letter sites do not follow each other inside one function" }
    if ($pe.Movable) { $probs += "Windows may load this exe at a different address each time; the road switch needs a fixed one" }
    if (@($items | Where-Object { -not $_.Found }).Count -gt 0 -and @($pe.Sections | Where-Object { $_.Name -eq ".bind" }).Count -gt 0) {
        $probs += "the exe has a .bind section, which Steam's wrapper adds: its code may be scrambled in the file, so nothing can be found in it"
    }
    if ($win.Problem -ne "" -and $win.Touched) { $probs += $win.Problem }
    if ($near.Problem -ne "" -and $near.Touched) { $probs += $near.Problem }
    if ($fx.Problem -ne "" -and $fx.Touched) { $probs += $fx.Problem }
    if ($li.Problem -ne "" -and $li.Touched) { $probs += $li.Problem }
    if (-not $VarR.Found) { $probs += ("const.RoadWidth: " + $VarR.Problem) }
    elseif ($VarR.Value -ne 400) { $probs += ("const.RoadWidth is " + $VarR.Value + "; it must be 400") }
    if (-not $WR.Found) { $probs += ("text cache width: " + $WR.Problem) }
    if (-not $HR.Found) { $probs += ("text cache height: " + $HR.Problem) }

    $L.Items = $items
    $L.Problems = $probs
    $L.Pair = $pair
    $L.VarR = $VarR
    $L.WR = $WR
    $L.HR = $HR
    if ($pair -eq "other") { $L.Note = "the text cache is " + $WR.Value + " x " + $HR.Value + "; it is left as it is" }
    if ($win.Problem -ne "" -and -not $win.Touched) {
        if ($L.Note -ne "") { $L.Note += "; " }
        $L.Note += "no borderless full screen in this build: " + $win.Problem
    }
    if ($near.Problem -ne "" -and -not $near.Touched) {
        if ($L.Note -ne "") { $L.Note += "; " }
        $L.Note += "roads near the eye stay as they are in this build: " + $near.Problem
    }
    if ($fx.Problem -ne "" -and -not $fx.Touched) {
        if ($L.Note -ne "") { $L.Note += "; " }
        $L.Note += "shaders above 2 GB of memory still fail in this build: " + $fx.Problem
    }
    if ($li.Problem -ne "" -and -not $li.Touched) {
        if ($L.Note -ne "") { $L.Note += "; " }
        $L.Note += "no more than 200 lights in view in this build: " + $li.Problem
    }
    if ($probs.Count -eq 0) {
        $nO = @($items | Where-Object { $_.State -eq "original" }).Count
        $nP = @($items | Where-Object { $_.State -eq "patched" }).Count
        if ($nO -eq $items.Count) {
            if ($pair -eq "older") { $L.Problems = @("the letter and road code is original but the text cache is 4096 x 2048, which is not a known state") }
            else { $L.State = "original" }
        }
        elseif ($nP -eq $items.Count) {
            if ($pair -eq "older") { $L.State = "older patch" } else { $L.State = "patched" }
        }
        else { $L.State = "partly patched" }
    }
    return $L
}

function Cache-Line([string] $label, $r, [int64] $orig, [int64] $older) {
    $f = if ($r.Found) { "yes" } else { "no" }
    $st = if (-not $r.Found) { "other (not found)" }
        elseif ($r.Value -eq $orig) { "original (" + $orig + ")" }
        elseif ($r.Value -eq $older) { "other (" + $older + ", older patch value)" }
        else { "other (" + $r.Value + ")" }
    return ("  {0,-27}found once: {1,-3}  state: {2}" -f $label, $f, $st)
}

# The state as printed. With a text cache of another size, sites that are all original or all patched are not called
# "original" or "patched": those names mean the 2048 x 1024 cache. The logic still uses $L.State.
function Show-State($L) {
    if ($L.Pair -eq "other" -and $L.State -eq "original") { return "original sites" }
    if ($L.Pair -eq "other" -and $L.State -eq "patched") { return "patched sites" }
    return $L.State
}

function Write-Report($L) {
    foreach ($it in $L.Items) {
        $f = if ($it.Found) { "yes" } else { "no" }
        Write-Output ("  {0,-27}found once: {1,-3}  state: {2}" -f $it.Name, $f, $it.State)
    }
    $v = $L.VarR
    $f = if ($v.Found) { "yes" } else { "no" }
    $st = if (-not $v.Found) { "other (not found)" } elseif ($v.Value -eq 400) { "value 400 (ok)" } else { "other (value " + $v.Value + ")" }
    Write-Output ("  {0,-27}found once: {1,-3}  state: {2}" -f "const.RoadWidth", $f, $st)
    Write-Output (Cache-Line "text cache width" $L.WR 2048 4096)
    Write-Output (Cache-Line "text cache height" $L.HR 1024 2048)
    foreach ($p in $L.Problems) { Write-Output ("  problem: " + $p) }
}

# ---- main ----
if (-not (Test-Path -LiteralPath $Exe)) { Stop-Patch ("Not found: " + $Exe) }
$Exe = (Resolve-Path -LiteralPath $Exe).ProviderPath
$data = [IO.File]::ReadAllBytes($Exe)
$L = Get-Layout $data
$note = ""
if ($L.Note -ne "") { $note = " (" + $L.Note + ")" }
Write-Output ("Tropico4.exe is: " + (Show-State $L) + $note)
if ($Status) {
    Write-Report $L
    if ($L.State -eq "unknown") { exit 1 }
    exit 0
}
if ($L.State -eq "unknown") {
    Write-Report $L
    Write-Output "The mod also runs with an unpatched exe: lines of text are then kept to 64 pixels."
    Stop-Patch "Refused: the exe is not in a state this patch knows. Nothing changed."
}

$want = "patched"
if ($Restore) { $want = "original" }
if ($L.State -eq $want) { Write-Output "Nothing to do."; exit 0 }
if (Get-Process -Name Tropico4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited }) { Stop-Patch "Tropico 4 is running. Quit the game first." }

# Build the new bytes in memory: every site not yet in the wanted state, and the text cache if it has the older values.
$new = [byte[]] $data.Clone()
$changes = @()
foreach ($it in $L.Items) {
    if ($it.State -eq $want) { continue }
    $tg = $it.Pat
    if ($Restore) { $tg = $it.Orig }
    if ($tg.Length -ne $it.Len) { Stop-Patch ("Internal error: the new bytes for " + $it.Name + " have the wrong length. Nothing changed.") }
    [Array]::Copy($tg, 0, $new, [int] $it.Off, $it.Len)
    $changes += ("  " + $it.Name + " at 0x" + ("{0:X}" -f $it.Addr))
}
if ($L.Pair -eq "older") {
    [Array]::Copy([BitConverter]::GetBytes([uint32] 2048), 0, $new, [int] $L.WR.ValOff, 4)
    [Array]::Copy([BitConverter]::GetBytes([uint32] 1024), 0, $new, [int] $L.HR.ValOff, 4)
    $changes += "  text cache set back to 2048 x 1024 (was 4096 x 2048)"
}

# The first apply of an original exe (text cache 2048 x 1024) keeps a backup, copied and checked before anything is written.
# An exe whose text cache is another size is not the original, so no backup is made from it.
if (-not $Restore -and $L.State -eq "original" -and $L.Pair -ne "original") {
    $changes += "  no backup: the text cache is not 2048 x 1024, so this exe is not the game's original"
}
# A file of that name with other contents (another build, a broken copy) is kept, and this backup gets its own name.
if (-not $Restore -and $L.State -eq "original" -and $L.Pair -eq "original") {
    $dst = $backupFile
    if ((Test-Path -LiteralPath $dst) -and -not (Same-Bytes ([IO.File]::ReadAllBytes($dst)) $data)) {
        $dst = $backupFile + "-" + (Hash-Of $data).Substring(0, 8)
    }
    if (-not (Test-Path -LiteralPath $dst)) {
        $part = $dst + ".part"
        try {
            New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
            [IO.File]::WriteAllBytes($part, $data)
            if (-not (Same-Bytes ([IO.File]::ReadAllBytes($part)) $data)) { throw "the copy does not match the exe" }
            Move-Item -LiteralPath $part -Destination $dst
        } catch {
            if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force }
            Stop-Patch ("Refused: no backup could be written: " + $_.Exception.Message.Trim().TrimEnd('.') + ". Nothing changed.")
        }
        Write-Output ("Backup written: " + $dst)
    }
}

# Write to <exe>.new, read it back, check it reads as the wanted state, then move it over the exe.
$tmp = $Exe + ".new"
try {
    [IO.File]::WriteAllBytes($tmp, $new)
    $back = [IO.File]::ReadAllBytes($tmp)
    if (-not (Same-Bytes $back $new)) { throw "the file read back is not what was written" }
    $chk = Get-Layout $back
    if ($chk.State -ne $want) { throw ("the file read back reads as '" + (Show-State $chk) + "', not '" + $want + "'") }
    try {
        # one step for the disk: there is never a moment without a Tropico4.exe. Where that is not possible (a disk that is not NTFS): the plain way.
        try { [IO.File]::Replace($tmp, $Exe, [NullString]::Value) } catch { Move-Item -LiteralPath $tmp -Destination $Exe -Force }
    }
    catch { throw "Tropico4.exe could not be replaced; is another program using it, or is the folder write-protected?" }
} catch {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
    Stop-Patch ("Refused: " + $_.Exception.Message.Trim().TrimEnd('.') + ". The exe is unchanged.")
}

$final = Get-Layout ([IO.File]::ReadAllBytes($Exe))
$fnote = ""
if ($final.Note -ne "") { $fnote = " (" + $final.Note + ")" }
foreach ($c in $changes) { Write-Output $c }
if ($Restore) {
    Write-Output ("Original bytes restored. The exe now reads as: " + (Show-State $final) + $fnote)
    $kept = @()
    if (Test-Path -LiteralPath $BackupDir) { $kept = @(Get-ChildItem -LiteralPath $BackupDir -File | Where-Object { $_.Name -match '^Tropico4\.exe\.original(-[0-9A-F]{8})?$' }) }
    if ($kept.Count -eq 0) { Write-Output ("No backup in " + $BackupDir + " to compare with.") }
    else {
        $now = [IO.File]::ReadAllBytes($Exe)
        $same = @($kept | Where-Object { Same-Bytes ([IO.File]::ReadAllBytes($_.FullName)) $now })
        if ($same.Count -gt 0) { Write-Output ("The exe is identical to the backup (" + $same[0].Name + ").") }
        else { Write-Output "The exe is NOT identical to the backup." }
    }
}
else {
    Write-Output ("Patched. The exe now reads as: " + (Show-State $final) + $fnote)
    Write-Output "To undo:  .\patch-exe.ps1 -Restore"
}
if ($final.State -ne $want) { Write-Output ("WARNING: the exe reads back as '" + (Show-State $final) + "' after the move.") ; exit 1 }
exit 0
