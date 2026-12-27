# Capture one process's window without focusing it. Usage: shot.ps1 <pid> <out.png>
param([int]$GamePid,[string]$Out)
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class W {
 public delegate bool CB(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(CB c, IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Rr,B; }
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 public static IntPtr Find(uint pid){ IntPtr best=IntPtr.Zero; int area=0; EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid&&IsWindowVisible(h)){ R r; GetWindowRect(h,out r); int a=(r.Rr-r.L)*(r.B-r.T); if(a>area){area=a;best=h;} } return true;},IntPtr.Zero); return best; } }
'@
[void][W]::SetProcessDPIAware()
$h=[W]::Find([uint32]$GamePid); if($h -eq [IntPtr]::Zero){ 'no window'; exit 1 }
if([W]::IsIconic($h)){ 'window is minimised'; exit 1 }
$r=New-Object W+R; [void][W]::GetWindowRect($h,[ref]$r); $w=$r.Rr-$r.L; $ht=$r.B-$r.T
$b=New-Object Drawing.Bitmap $w,$ht; $g=[Drawing.Graphics]::FromImage($b); $dc=$g.GetHdc(); $ok=[W]::PrintWindow($h,$dc,2); $g.ReleaseHdc($dc); $g.Dispose()
$b.Save($Out,[Drawing.Imaging.ImageFormat]::Png); "$ok ${w}x$ht -> $Out"
