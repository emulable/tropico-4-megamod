# contact sheet:  sheet.ps1 -Out out.png -Cols 2 -Cell 960 -Files "a.png|b.png|..."
param([string]$Out, [int]$Cols = 2, [int]$Cell = 960, [string]$Files)
Add-Type -AssemblyName System.Drawing
$list = @($Files -split '\|' | Where-Object { $_ })
$ch = [int]($Cell * 9 / 16); $rows = [Math]::Ceiling($list.Count / $Cols)
$sheet = New-Object Drawing.Bitmap ($Cols * $Cell), ([int]$rows * $ch)
$g = [Drawing.Graphics]::FromImage($sheet); $g.InterpolationMode = 'HighQualityBicubic'
$font = New-Object Drawing.Font "Consolas", 11, ([Drawing.FontStyle]::Bold)
for ($i = 0; $i -lt $list.Count; $i++) {
    $im = [Drawing.Image]::FromFile($list[$i]); $x = ($i % $Cols) * $Cell; $y = [Math]::Floor($i / $Cols) * $ch
    $g.DrawImage($im, $x, $y, $Cell, $ch); $im.Dispose()
    $name = (Split-Path (Split-Path $list[$i] -Parent) -Leaf) + "/" + ((Split-Path $list[$i] -Leaf) -replace 'last-shot_', '')
    $g.FillRectangle([Drawing.Brushes]::Black, $x, $y, 9 * $name.Length + 8, 20); $g.DrawString($name, $font, [Drawing.Brushes]::Yellow, $x + 2, $y + 1)
}
$g.Dispose(); $sheet.Save($Out); $sheet.Dispose(); "$Out $($Cols * $Cell)x$([int]$rows * $ch)"
