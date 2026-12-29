# fontsheet.ps1 -Out out.png -Rows "Label=folder|Label=folder"   full-size pieces of the menu, a pop-up and the almanac
param([string]$Out, [string]$Rows, [switch]$Mirror)   # -Mirror: a right-to-left screen
Add-Type -AssemblyName System.Drawing
$list = @($Rows -split '\|' | Where-Object { $_ })
$crops = @(@("*1menu.png", 1390, 440, 530, 640), @("*2popup.png", 490, 225, 900, 640), @("*5almanac.png", 465, 200, 965, 690))
if ($Mirror) { foreach ($c in $crops) { $c[1] = 1920 - $c[1] - $c[3] } }
$w = 530 + 900 + 965; $h = 690 + 40
$sheet = New-Object Drawing.Bitmap $w, ($h * $list.Count)
$g = [Drawing.Graphics]::FromImage($sheet); $g.Clear([Drawing.Color]::Black)
$font = New-Object Drawing.Font "Segoe UI", 20, ([Drawing.FontStyle]::Bold)
for ($r = 0; $r -lt $list.Count; $r++) {
    $label, $dir = $list[$r] -split '=', 2; $y = $r * $h; $x = 0
    $g.DrawString($label, $font, [Drawing.Brushes]::Yellow, 8, $y + 1)
    foreach ($c in $crops) {
        $f = Get-ChildItem (Join-Path $dir $c[0]) | Select-Object -First 1
        if ($f) { $im = [Drawing.Image]::FromFile($f.FullName)
            $g.DrawImage($im, (New-Object Drawing.Rectangle $x, ($y + 40), $c[3], $c[4]), (New-Object Drawing.Rectangle $c[1], $c[2], $c[3], $c[4]), [Drawing.GraphicsUnit]::Pixel); $im.Dispose() }
        $x += $c[3]
    }
}
$g.Dispose(); $sheet.Save($Out); $sheet.Dispose(); "$Out"
