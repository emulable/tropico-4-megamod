# Listens to what a program sends to the default sound output: the highest level seen (0 = silence, 1 = full).
#   tools\audiopeak.ps1 [-Name Tropico4] [-Seconds 90]     waits for the program, measures until it ends
param([string] $Name = "Tropico4", [int] $Seconds = 90)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
namespace T4Audio {
  [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumerator { }
  [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceEnumerator { int NotImpl1(); [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice dev); }
  [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDevice { [PreserveSig] int Activate(ref Guid iid, int ctx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object o); }
  [ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioSessionManager2 { int NotImpl1(); int NotImpl2(); [PreserveSig] int GetSessionEnumerator(out IAudioSessionEnumerator e); }
  [ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioSessionEnumerator { [PreserveSig] int GetCount(out int n); [PreserveSig] int GetSession(int i, [MarshalAs(UnmanagedType.IUnknown)] out object s); }
  [ComImport, Guid("bfb7ff88-7239-4fc9-8fa2-07c950be9c6d"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioSessionControl2 {
    int N1(); int N2(); int N3(); int N4(); int N5(); int N6(); int N7(); int N8(); int N9(); int N10(); int N11();
    [PreserveSig] int GetProcessId(out uint pid);
  }
  [ComImport, Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioMeterInformation { [PreserveSig] int GetPeakValue(out float peak); }
  public static class Meter {
    // highest level over the sessions of one process on the default output; sessions = how many it has
    public static float Peak(uint pid, out int sessions) {
      sessions = 0; float max = 0f;
      IMMDeviceEnumerator en = (IMMDeviceEnumerator) new MMDeviceEnumerator();
      IMMDevice dev; if (en.GetDefaultAudioEndpoint(0, 1, out dev) != 0) return -1f;
      Guid iid = new Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"); object o;
      if (dev.Activate(ref iid, 23, IntPtr.Zero, out o) != 0) return -1f;
      IAudioSessionEnumerator list; if (((IAudioSessionManager2) o).GetSessionEnumerator(out list) != 0) return -1f;
      int n; list.GetCount(out n);
      for (int i = 0; i < n; i++) {
        object s; if (list.GetSession(i, out s) != 0) continue;
        uint p; if (((IAudioSessionControl2) s).GetProcessId(out p) != 0 && p == 0) continue;
        if (p != pid) continue;
        sessions++;
        float v; if (((IAudioMeterInformation) s).GetPeakValue(out v) == 0 && v > max) max = v;
      }
      return max;
    }
  }
}
'@
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = $null
while (-not $p -and $sw.Elapsed.TotalSeconds -lt 60) { $p = Get-Process -Name $Name -ErrorAction SilentlyContinue | Select-Object -First 1; if (-not $p) { Start-Sleep -Milliseconds 200 } }
if (-not $p) { "audio: $Name did not start"; exit 1 }
$max = 0.0; $samples = 0; $withSession = 0; $loud = 0
while (-not $p.HasExited -and $sw.Elapsed.TotalSeconds -lt $Seconds) {
    $n = 0; $v = [T4Audio.Meter]::Peak([uint32] $p.Id, [ref] $n)
    $samples++
    if ($n -gt 0) { $withSession++ }
    if ($v -gt $max) { $max = $v }
    if ($v -gt 0.001) { $loud++ }
    Start-Sleep -Milliseconds 100
}
"audio: {0} samples over {1:N0} s, {2} with an open sound session of {3}, loudest level {4:N4}, samples above 0.001: {5}" -f $samples, $sw.Elapsed.TotalSeconds, $withSession, $Name, $max, $loud
