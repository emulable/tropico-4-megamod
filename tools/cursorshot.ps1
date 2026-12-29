# Reads the mouse cursor a program has set for its own window, from outside, and saves it as a PNG each time it
# changes. The real pointer is not moved and nothing is clicked: the tool shares the program's input queue for an
# instant (AttachThreadInput) to ask which cursor it holds, and sends the window one "which cursor?" message.
#   tools\cursorshot.ps1 -OutDir <folder> [-Name Tropico4] [-Seconds 60]
param([Parameter(Mandatory)] [string] $OutDir, [string] $Name = "Tropico4", [int] $Seconds = 60)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
namespace T4Cur {
  public static class Probe {
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool attach);
    [DllImport("user32.dll")] static extern IntPtr GetCursor();
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool GetIconInfo(IntPtr h, out ICONINFO info);
    [DllImport("user32.dll")] static extern bool DrawIconEx(IntPtr hdc, int x, int y, IntPtr h, int cx, int cy, uint step, IntPtr brush, uint flags);
    [DllImport("gdi32.dll")] static extern int GetObject(IntPtr h, int size, out BITMAP bm);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr h);
    // without this Windows hands a program that ignores screen scaling a shrunken copy of every cursor
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);
    [StructLayout(LayoutKind.Sequential)] struct ICONINFO { public bool fIcon; public int xHotspot; public int yHotspot; public IntPtr hbmMask; public IntPtr hbmColor; }
    [StructLayout(LayoutKind.Sequential)] struct BITMAP { public int bmType; public int bmWidth; public int bmHeight; public int bmWidthBytes; public short bmPlanes; public short bmBitsPixel; public IntPtr bmBits; }
    // the cursor handle the window's thread holds now
    public static IntPtr Current(IntPtr hwnd) {
      SetThreadDpiAwarenessContext((IntPtr)(-4));
      uint pid; uint tid = GetWindowThreadProcessId(hwnd, out pid);
      PostMessage(hwnd, 0x0020, hwnd, (IntPtr)((0x0200 << 16) | 1));      // WM_SETCURSOR, HTCLIENT, WM_MOUSEMOVE
      System.Threading.Thread.Sleep(60);
      uint me = GetCurrentThreadId();
      if (!AttachThreadInput(me, tid, true)) return IntPtr.Zero;
      IntPtr h = GetCursor();
      AttachThreadInput(me, tid, false);
      return h;
    }
    // "W H hotx hoty" and a PNG of the cursor on a mid-grey checker, twice: as drawn, and its opaque area
    public static string Save(IntPtr h, string path) {
      SetThreadDpiAwarenessContext((IntPtr)(-4));
      ICONINFO ii; if (!GetIconInfo(h, out ii)) return "no icon info";
      BITMAP bm; GetObject(ii.hbmColor != IntPtr.Zero ? ii.hbmColor : ii.hbmMask, Marshal.SizeOf(typeof(BITMAP)), out bm);
      int w = bm.bmWidth, hgt = ii.hbmColor != IntPtr.Zero ? bm.bmHeight : bm.bmHeight / 2;
      using (Bitmap b = new Bitmap(w + 16, hgt + 16, PixelFormat.Format32bppArgb)) {
        using (Graphics g = Graphics.FromImage(b)) {
          for (int y = 0; y < b.Height; y += 8) for (int x = 0; x < b.Width; x += 8)
            using (Brush br = new SolidBrush(((x / 8 + y / 8) % 2 == 0) ? Color.FromArgb(120, 150, 110) : Color.FromArgb(200, 200, 170))) g.FillRectangle(br, x, y, 8, 8);
          IntPtr dc = g.GetHdc(); DrawIconEx(dc, 8, 8, h, w, hgt, 0, IntPtr.Zero, 3); g.ReleaseHdc(dc);
          using (Pen p = new Pen(Color.Red)) { g.DrawLine(p, 8 + ii.xHotspot - 3, 8 + ii.yHotspot, 8 + ii.xHotspot + 3, 8 + ii.yHotspot); g.DrawLine(p, 8 + ii.xHotspot, 8 + ii.yHotspot - 3, 8 + ii.xHotspot, 8 + ii.yHotspot + 3); }
        }
        b.Save(path, ImageFormat.Png);
      }
      if (ii.hbmColor != IntPtr.Zero) DeleteObject(ii.hbmColor);
      if (ii.hbmMask != IntPtr.Zero) DeleteObject(ii.hbmMask);
      return w + " x " + hgt + ", hotspot " + ii.xHotspot + "," + ii.yHotspot + ", colour bitmap " + (ii.hbmColor != IntPtr.Zero) + ", " + bm.bmBitsPixel + " bpp";
    }
  }
}
'@
New-Item -ItemType Directory -Force $OutDir | Out-Null
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = $null
while (-not $p -and $sw.Elapsed.TotalSeconds -lt 60) {
    $p = Get-Process -Name $Name -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if (-not $p) { Start-Sleep -Milliseconds 300 }
}
if (-not $p) { "cursor: no window of $Name"; exit 1 }
$last = [IntPtr]::Zero; $n = 0
while (-not $p.HasExited -and $sw.Elapsed.TotalSeconds -lt $Seconds) {
    $p.Refresh()
    $hwnd = $p.MainWindowHandle
    if ($hwnd -ne 0) {
        $h = [T4Cur.Probe]::Current($hwnd)
        if ($h -ne [IntPtr]::Zero -and $h -ne $last) {
            $last = $h; $n++
            $file = Join-Path $OutDir ("cursor_{0:00}.png" -f $n)
            "cursor: {0}  {1}  -> {2}" -f (Get-Date).ToString("HH:mm:ss.f"), ([T4Cur.Probe]::Save($h, $file)), (Split-Path $file -Leaf)
        }
    }
    Start-Sleep -Milliseconds 400
}
"cursor: {0} different cursors seen in {1:N0} s" -f $n, $sw.Elapsed.TotalSeconds
