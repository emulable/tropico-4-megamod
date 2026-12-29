# Prints, whenever it changes, the pointer Windows is showing on the real screen: handle, size, click point, showing or hidden,
# and which program's window is in front. Reads only: moves nothing, saves no picture.
#   tools\cursorinfo.ps1 [-Name Tropico4] [-Seconds 90]
param([string] $Name = "Tropico4", [int] $Seconds = 90)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class T4CurInfo {
  [StructLayout(LayoutKind.Sequential)] struct POINT { public int x, y; }
  [StructLayout(LayoutKind.Sequential)] struct CURSORINFO { public int cbSize, flags; public IntPtr hCursor; public POINT pos; }
  [StructLayout(LayoutKind.Sequential)] struct ICONINFO { public bool fIcon; public int hx, hy; public IntPtr mask, color; }
  [StructLayout(LayoutKind.Sequential)] struct BITMAP { public int type, w, h, wb; public short planes, bpp; public IntPtr bits; }
  [DllImport("user32.dll")] static extern bool GetCursorInfo(ref CURSORINFO c);
  [DllImport("user32.dll")] static extern bool GetIconInfo(IntPtr h, out ICONINFO i);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] static extern IntPtr LoadCursor(IntPtr h, IntPtr id);
  [DllImport("user32.dll")] static extern int GetSystemMetrics(int n);
  [DllImport("gdi32.dll")] static extern int GetObject(IntPtr h, int n, out BITMAP b);
  [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr h);
  public static uint Front() { uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return p; }
  public static string Look() {
    SetThreadDpiAwarenessContext((IntPtr)(-4));
    CURSORINFO c = new CURSORINFO(); c.cbSize = Marshal.SizeOf(typeof(CURSORINFO)); GetCursorInfo(ref c);
    string s = "screen " + GetSystemMetrics(0) + "x" + GetSystemMetrics(1) + (c.flags == 1 ? "  showing " : "  HIDDEN (" + c.flags + ") ");
    ICONINFO i; BITMAP b;
    if (c.hCursor == IntPtr.Zero || !GetIconInfo(c.hCursor, out i)) return s + "no cursor";
    GetObject(i.color != IntPtr.Zero ? i.color : i.mask, Marshal.SizeOf(typeof(BITMAP)), out b); DeleteObject(i.mask); if (i.color != IntPtr.Zero) DeleteObject(i.color);
    return s + b.w + "x" + b.h + " click " + i.hx + "," + i.hy + (c.hCursor == LoadCursor(IntPtr.Zero, (IntPtr)32512) ? "  = WINDOWS' OWN ARROW" : "") + "  handle " + c.hCursor;
  }
}
'@
$sw = [Diagnostics.Stopwatch]::StartNew(); $p = $null; $last = ""
while ($sw.Elapsed.TotalSeconds -lt $Seconds) {
    if (-not $p) { $p = Get-Process -Name $Name -ErrorAction SilentlyContinue | Select-Object -First 1 }
    if ($p -and $p.HasExited) { break }
    if ($p) {
        $s = $(if ([T4CurInfo]::Front() -eq $p.Id) { "game in front  " } else { "other in front " }) + [T4CurInfo]::Look()
        if ($s -ne $last) { "{0}  {1}" -f (Get-Date).ToString("HH:mm:ss.f"), $s; $last = $s }
    }
    Start-Sleep -Milliseconds 150
}
