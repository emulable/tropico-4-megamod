# Helper for tests: act on the window of the Tropico 4 test game (only run while a test game is up).
#   tools\winctl.ps1 -Action info|minimize|restore|offscreen|onscreen
param([string] $Action = "info")
Add-Type @'
using System; using System.Runtime.InteropServices;
public class WinCtl {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
}
'@
$p = Get-Process Tropico4 -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { "no Tropico4 process"; exit 1 }
$h = $p.MainWindowHandle
if ($h -eq [IntPtr]::Zero) { "no window yet"; exit 1 }
$SWP = 0x0001 -bor 0x0004 -bor 0x0010   # no resize, keep z-order, do not activate
switch ($Action) {
    "minimize"  { $null = [WinCtl]::ShowWindow($h, 6) }
    "restore"   { $null = [WinCtl]::ShowWindow($h, 4) }   # show, not activated
    "offscreen" { $null = [WinCtl]::SetWindowPos($h, [IntPtr]::Zero, -9000, 100, 0, 0, $SWP) }
    "onscreen"  { $null = [WinCtl]::SetWindowPos($h, [IntPtr]::Zero, 60, 60, 0, 0, $SWP) }
}
$r = New-Object WinCtl+RECT
$null = [WinCtl]::GetWindowRect($h, [ref] $r)
"{0}: pid {1}, window at ({2},{3}) size {4}x{5}, minimized {6}, in front {7}, responding {8}, cpu {9:n1} s" -f $Action, $p.Id, $r.L, $r.T, ($r.R - $r.L), ($r.B - $r.T), [WinCtl]::IsIconic($h), ([WinCtl]::GetForegroundWindow() -eq $h), $p.Responding, $p.TotalProcessorTime.TotalSeconds
