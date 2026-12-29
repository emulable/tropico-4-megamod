# Compiles every effect in shader-src the way the game does (32-bit, its d3dx9_41, the whole effect at once). An effect
# that fails here does not just stay off in the game: the game crashes. D3DXCompileShader alone lets such code through.
# Run by run.sh in the 32-bit PowerShell.
Add-Type @'
using System; using System.Runtime.InteropServices;
public class Fx {
  [DllImport("d3dx9_41.dll", CharSet=CharSet.Ansi)] static extern int D3DXCreateEffectCompiler(byte[] src, uint len, IntPtr defs, IntPtr inc, uint flags, out IntPtr compiler, out IntPtr errors);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate IntPtr Ptr(IntPtr self);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int Int(IntPtr self);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int Comp(IntPtr self, uint flags, out IntPtr effect, out IntPtr errors);
  static Delegate Slot(IntPtr o, int i, Type t) { return Marshal.GetDelegateForFunctionPointer(Marshal.ReadIntPtr(Marshal.ReadIntPtr(o), i * IntPtr.Size), t); }
  static string Text(IntPtr b) { if (b == IntPtr.Zero) return ""; IntPtr p = ((Ptr)Slot(b, 3, typeof(Ptr)))(b); int n = ((Int)Slot(b, 4, typeof(Int)))(b); return Marshal.PtrToStringAnsi(p, n).TrimEnd('\0', '\n'); }
  public static string Effect(byte[] src) {   // "" when it compiles, else what the compiler says
    IntPtr c, e; int hr = D3DXCreateEffectCompiler(src, (uint)src.Length, IntPtr.Zero, IntPtr.Zero, 0, out c, out e);
    if (hr < 0) return Text(e);
    IntPtr fx, e2; hr = ((Comp)Slot(c, 59, typeof(Comp)))(c, 0, out fx, out e2);   // ID3DXEffectCompiler::CompileEffect
    return hr < 0 ? Text(e2) : "";
  }
}
'@
$bad = 0; $done = 0
foreach ($f in Get-ChildItem (Join-Path $PSScriptRoot '..\shader-src\*.fx')) {
  foreach ($define in '', "#define DEPTH_RAWZ`n") {
    $bytes = [Text.Encoding]::ASCII.GetBytes($define + [IO.File]::ReadAllText($f.FullName))
    $said = [Fx]::Effect($bytes); $done++
    if ($said) { "FAILED $($f.Name) $($define.Trim()): the game would crash on this effect"; $said; $bad++ }
  }
}
"shaders: $($done - $bad) of $done effects compile"
exit [int]($bad -gt 0)
