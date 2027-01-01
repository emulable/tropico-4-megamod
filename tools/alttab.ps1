# For test-scripts\cursor-alttab.lua, started just before it: waits for "ALTTAB now" in the test game's log, opens a small window of its own in front (as another program would), then brings the game back
Add-Type -AssemblyName System.Windows.Forms
Add-Type 'using System; using System.Runtime.InteropServices; public class WT2 { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p); [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId(); [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool c);
 public static bool Front(IntPtr h) { uint t = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero), me = GetCurrentThreadId(); AttachThreadInput(me, t, true); bool r = SetForegroundWindow(h); AttachThreadInput(me, t, false); return r; } }'
$sw=[Diagnostics.Stopwatch]::StartNew(); $begin=Get-Date; $seen=$false
while ($sw.Elapsed.TotalSeconds -lt 120) {
  $log = Get-ChildItem "$env:APPDATA\Tropico 4\logs\*.log" | Sort-Object LastWriteTime | Select-Object -Last 1
  if ($log -and $log.LastWriteTime -gt $begin) { $fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite'); $t=(New-Object IO.StreamReader($fs)).ReadToEnd(); $fs.Close(); if ($t.Contains("TEST: CUR ALTTAB now")) { $seen = $true; break } }
  Start-Sleep -Milliseconds 300 }
$p = Get-Process Tropico4 -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $seen -or -not $p -or $p.StartTime -lt $begin) { "no game of this test was seen: nothing done"; exit }
if ($p) {
  $f = New-Object Windows.Forms.Form; $f.Text="Tropico 4 cursor test, closes by itself"; $f.Width=500; $f.Height=120; $f.Show(); [void][WT2]::Front($f.Handle)
  $e=[Diagnostics.Stopwatch]::StartNew(); while ($e.Elapsed.TotalSeconds -lt 3) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 }
  "{0} other window in front {1}, game minimized {2}" -f (Get-Date).ToString("HH:mm:ss.f"), ([WT2]::GetForegroundWindow() -eq $f.Handle), [WT2]::IsIconic($p.MainWindowHandle)
  if ([WT2]::IsIconic($p.MainWindowHandle)) { [void][WT2]::ShowWindow($p.MainWindowHandle,9) }
  $r=[WT2]::Front($p.MainWindowHandle); $f.Close()
  Start-Sleep 1; "{0} game in front {1} ({2})" -f (Get-Date).ToString("HH:mm:ss.f"), ([WT2]::GetForegroundWindow() -eq $p.MainWindowHandle), $r }
