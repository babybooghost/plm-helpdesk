Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class W { public delegate bool P(IntPtr h, IntPtr l);
[DllImport("user32.dll")] public static extern bool EnumWindows(P p, IntPtr l);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
public static List<string> All(bool close) { var r = new List<string>(); EnumWindows((h,l)=>{ if(IsWindowVisible(h)){ var s=new StringBuilder(300); GetWindowText(h,s,300); if(s.Length>0){ var t=s.ToString(); bool ours=t.Contains("PLM Helpdesk"); if(ours||!close) r.Add((h==GetForegroundWindow()?"IN FRONT: ":"behind:   ")+t); if(close&&ours) PostMessage(h,0x0010,IntPtr.Zero,IntPtr.Zero); } } return true; }, IntPtr.Zero); return r; } }
"@
New-Item -ItemType Directory shots -Force | Out-Null
function Shot($n) { $s = [System.Windows.Forms.SystemInformation]::VirtualScreen; $bmp = New-Object System.Drawing.Bitmap $s.Width, $s.Height; [System.Drawing.Graphics]::FromImage($bmp).CopyFromScreen($s.Location, [System.Drawing.Point]::Empty, $s.Size); $bmp.Save("$pwd\shots\$n.png") }
function Ours { @(Get-Process "PLM Helpdesk" -ErrorAction SilentlyContinue) }
function Port { $ids = (Ours).Id; @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $ids -contains $_.OwningProcess -and $_.LocalPort -ne 9222 }) }
function Cases { $p = Port | Select-Object -First 1; try { (Invoke-RestMethod "http://127.0.0.1:$($p.LocalPort)/api/cases" -TimeoutSec 5).cases.Count } catch { "no answer" } }
function State($t) { $w = [W]::All($false) | Where-Object { $_ -match "PLM Helpdesk" }; "$t | processes: $((Ours).Count) | windows: $(@($w).Count) | listening on: $((Port | ForEach-Object { $_.LocalAddress }) -join ',') | cases: $(Cases)"; $w | ForEach-Object { "    $_" } }
function CloseApp { [W]::All($true) | Out-Null; Start-Sleep 4 }
$dir = "$env:LOCALAPPDATA\Programs\PLM Helpdesk"; $exe = "$dir\PLM Helpdesk.exe"; $saved = "$env:LOCALAPPDATA\PLM Helpdesk"
$desk = [Environment]::GetFolderPath("Desktop") + "\PLM Helpdesk.lnk"
