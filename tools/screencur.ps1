# Watches the pointer on the REAL screen while a program runs in full screen: which cursor Windows has for it
# (size, click point), whether Windows says it is showing, and where it is. Each time the cursor changes, and
# only while that program's window is in front and covers the whole screen, it saves a piece of the screen around
# the pointer twice: as copied from the screen (Windows leaves the pointer out of such copies), and with the
# pointer drawn in by this tool from the cursor Windows holds, at the place Windows reports.
#
# What it cannot do: prove what the monitor shows. The pointer is laid over the picture by the graphics card or
# by Windows after the point where a program can read the screen, so flicker or a missing pointer needs eyes.
# It moves nothing, clicks nothing and sends the program no message.
#   tools\screencur.ps1 -OutDir <folder> [-Name Tropico4] [-Seconds 200] [-Width 2400] [-Height 1500]
param([Parameter(Mandatory)] [string] $OutDir, [string] $Name = "Tropico4", [int] $Seconds = 200, [int] $Width = 2400, [int] $Height = 1500)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
namespace T4Scr {
  public static class Watch {
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int x; public int y; }
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int l; public int t; public int r; public int b; }
    [StructLayout(LayoutKind.Sequential)] struct CURSORINFO { public int cbSize; public int flags; public IntPtr hCursor; public POINT pos; }
    [StructLayout(LayoutKind.Sequential)] struct ICONINFO { public bool fIcon; public int xHotspot; public int yHotspot; public IntPtr hbmMask; public IntPtr hbmColor; }
    [StructLayout(LayoutKind.Sequential)] struct BITMAP { public int bmType; public int bmWidth; public int bmHeight; public int bmWidthBytes; public short bmPlanes; public short bmBitsPixel; public IntPtr bmBits; }
    [DllImport("user32.dll")] static extern bool GetCursorInfo(ref CURSORINFO ci);
    [DllImport("user32.dll")] static extern int GetSystemMetrics(int n);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr hwnd, out RECT r);
    [DllImport("user32.dll")] static extern bool GetIconInfo(IntPtr h, out ICONINFO info);
    [DllImport("user32.dll")] static extern bool DrawIconEx(IntPtr hdc, int x, int y, IntPtr h, int cx, int cy, uint step, IntPtr brush, uint flags);
    [DllImport("gdi32.dll")] static extern int GetObject(IntPtr h, int size, out BITMAP bm);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr h);
    // without this Windows gives a program that ignores screen scaling shrunken cursors and scaled positions
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);

    public static IntPtr Cursor; public static int Flags, X, Y, ScreenW, ScreenH;
    public static bool Front, Covers;
    // one look: the cursor, the screen size, and whether the program with this id is in front over the whole screen
    public static void Look(uint pid) {
      SetThreadDpiAwarenessContext((IntPtr)(-4));
      CURSORINFO ci = new CURSORINFO(); ci.cbSize = Marshal.SizeOf(typeof(CURSORINFO));
      if (GetCursorInfo(ref ci)) { Cursor = ci.hCursor; Flags = ci.flags; X = ci.pos.x; Y = ci.pos.y; } else { Cursor = IntPtr.Zero; Flags = -1; }
      ScreenW = GetSystemMetrics(0); ScreenH = GetSystemMetrics(1);
      IntPtr fg = GetForegroundWindow(); uint fp = 0; GetWindowThreadProcessId(fg, out fp);
      Front = fp == pid; Covers = false;
      RECT r; if (Front && GetWindowRect(fg, out r)) Covers = r.l <= 0 && r.t <= 0 && r.r >= ScreenW && r.b >= ScreenH;
    }
    static bool Size(IntPtr h, out int w, out int hgt, out int hx, out int hy, out bool colour, out int bpp) {
      w = hgt = hx = hy = bpp = 0; colour = false;
      ICONINFO ii; if (!GetIconInfo(h, out ii)) return false;
      BITMAP bm; GetObject(ii.hbmColor != IntPtr.Zero ? ii.hbmColor : ii.hbmMask, Marshal.SizeOf(typeof(BITMAP)), out bm);
      colour = ii.hbmColor != IntPtr.Zero; bpp = bm.bmBitsPixel;
      w = bm.bmWidth; hgt = colour ? bm.bmHeight : bm.bmHeight / 2; hx = ii.xHotspot; hy = ii.yHotspot;
      if (ii.hbmColor != IntPtr.Zero) DeleteObject(ii.hbmColor);
      if (ii.hbmMask != IntPtr.Zero) DeleteObject(ii.hbmMask);
      return true;
    }
    public static string Describe(IntPtr h) {
      SetThreadDpiAwarenessContext((IntPtr)(-4));
      int w, hgt, hx, hy, bpp; bool colour;
      if (!Size(h, out w, out hgt, out hx, out hy, out colour, out bpp)) return "no icon info";
      return w + " x " + hgt + ", click point " + hx + "," + hy;
    }
    // A piece of the screen around the pointer: <path>.png as copied, <path>_pointer.png with the pointer drawn in.
    // Returns how many different colours a coarse sample of the copy has (1 = the copy came back blank).
    public static int Grab(IntPtr h, int px, int py, int w, int hgt, string path) {
      SetThreadDpiAwarenessContext((IntPtr)(-4));
      int x0 = Math.Max(0, Math.Min(ScreenW - w, px - w / 3)), y0 = Math.Max(0, Math.Min(ScreenH - hgt, py - hgt / 2));
      w = Math.Min(w, ScreenW); hgt = Math.Min(hgt, ScreenH);
      int colours = 0;
      using (Bitmap b = new Bitmap(w, hgt, PixelFormat.Format32bppArgb)) {
        using (Graphics g = Graphics.FromImage(b)) g.CopyFromScreen(x0, y0, 0, 0, new Size(w, hgt), CopyPixelOperation.SourceCopy);
        System.Collections.Generic.HashSet<int> seen = new System.Collections.Generic.HashSet<int>();
        for (int y = 5; y < hgt; y += hgt / 24) for (int x = 5; x < w; x += w / 32) seen.Add(b.GetPixel(x, y).ToArgb());
        colours = seen.Count;
        b.Save(path + ".png", ImageFormat.Png);
        int cw, ch, hx, hy, bpp; bool colour;
        if (Size(h, out cw, out ch, out hx, out hy, out colour, out bpp)) {
          using (Graphics g = Graphics.FromImage(b)) { IntPtr dc = g.GetHdc(); DrawIconEx(dc, px - hx - x0, py - hy - y0, h, cw, ch, 0, IntPtr.Zero, 3); g.ReleaseHdc(dc); }
          b.Save(path + "_pointer.png", ImageFormat.Png);
        }
      }
      return colours;
    }
  }
}
'@
New-Item -ItemType Directory -Force $OutDir | Out-Null
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = $null
while (-not $p -and $sw.Elapsed.TotalSeconds -lt 90) {
    $p = Get-Process -Name $Name -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if (-not $p) { Start-Sleep -Milliseconds 300 }
}
if (-not $p) { "screen: no window of $Name"; exit 1 }
$last = [IntPtr]::Zero; $since = $sw.Elapsed; $grabbed = $true; $n = 0
$looks = 0; $showing = 0; $hidden = 0; $lastScreen = ""; $hidAt = $null; $hidCursor = ""
while (-not $p.HasExited -and $sw.Elapsed.TotalSeconds -lt $Seconds) {
    [T4Scr.Watch]::Look([uint32]$p.Id)
    $screen = "{0}x{1}" -f [T4Scr.Watch]::ScreenW, [T4Scr.Watch]::ScreenH
    if ($screen -ne $lastScreen) { "screen: {0}  the screen is {1}" -f (Get-Date).ToString("HH:mm:ss.f"), $screen; $lastScreen = $screen }
    if ([T4Scr.Watch]::Front -and [T4Scr.Watch]::Covers) {
        $looks++
        $h = [T4Scr.Watch]::Cursor
        if ([T4Scr.Watch]::Flags -band 1) {
            $showing++
            if ($hidAt) { "screen: {0}  Windows said the pointer was HIDDEN for {1:N0} ms (cursor before it: {2})" -f $hidAt.ToString("HH:mm:ss.fff"), ((Get-Date) - $hidAt).TotalMilliseconds, $hidCursor; $hidAt = $null }
        } else {
            $hidden++
            if (-not $hidAt) { $hidAt = Get-Date; $hidCursor = if ($last -ne [IntPtr]::Zero) { [T4Scr.Watch]::Describe($last) } else { "none yet" } }
        }
        if ($h -ne $last) { $last = $h; $since = $sw.Elapsed; $grabbed = $false }
        elseif (-not $grabbed -and ($sw.Elapsed - $since).TotalMilliseconds -ge 900 -and $h -ne [IntPtr]::Zero -and $n -lt 30) {
            $grabbed = $true; $n++
            $file = Join-Path $OutDir ("screen_{0:00}" -f $n)
            $colours = [T4Scr.Watch]::Grab($h, [T4Scr.Watch]::X, [T4Scr.Watch]::Y, $Width, $Height, $file)
            "screen: {0}  cursor {1}  showing {2}  at {3},{4}  copy has {5} colours -> {6}" -f (Get-Date).ToString("HH:mm:ss.f"),
                [T4Scr.Watch]::Describe($h), [bool]([T4Scr.Watch]::Flags -band 1), [T4Scr.Watch]::X, [T4Scr.Watch]::Y, $colours, (Split-Path $file -Leaf)
        }
    }
    Start-Sleep -Milliseconds 60
}
if ($hidAt) { "screen: {0}  Windows said the pointer was HIDDEN until the end ({1:N0} ms)" -f $hidAt.ToString("HH:mm:ss.fff"), ((Get-Date) - $hidAt).TotalMilliseconds }
"screen: {0} looks while the game was in front over the whole screen: Windows said 'showing' {1} times, 'hidden' {2} times; {3} pieces saved" -f $looks, $showing, $hidden, $n
