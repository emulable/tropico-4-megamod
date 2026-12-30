# Makes one before/after picture for the mod's page from two screen pictures: left and right halves side by side,
# each with a caption in its top left corner. By default each picture is scaled into its half; with -Crop the same
# rectangle is cut out of both and shown dot for dot.
#   tools\pagepics.ps1 -Left a.png -Right b.png -Out c.jpg -CaptionLeft "As shipped" -CaptionRight "With the mod"
#                      [-CellWidth 1920] [-CellHeight 1080] [-Crop "x,y,w,h"] [-CropRight "x,y,w,h"]
param(
    [Parameter(Mandatory)] [string] $Left, [Parameter(Mandatory)] [string] $Right, [Parameter(Mandatory)] [string] $Out,
    [string] $CaptionLeft = "", [string] $CaptionRight = "",
    [int] $CellWidth = 1920, [int] $CellHeight = 1080, [string] $Crop = "", [string] $CropRight = "",
    [switch] $CaptionsAtRight   # top right corner, where the left one would hide something
)
Add-Type -AssemblyName System.Drawing
function Get-Rect([string] $text, $img) {
    if (-not $text) { return New-Object Drawing.Rectangle 0, 0, $img.Width, $img.Height }
    $n = $text.Split(",") | ForEach-Object { [int]$_ }
    New-Object Drawing.Rectangle $n[0], $n[1], $n[2], $n[3]
}
$a = [Drawing.Image]::FromFile((Resolve-Path $Left)); $b = [Drawing.Image]::FromFile((Resolve-Path $Right))
if ($Crop) { $ra = Get-Rect $Crop $a; $CellWidth = $ra.Width; $CellHeight = $ra.Height } else { $ra = Get-Rect "" $a }
$rb = if ($CropRight) { Get-Rect $CropRight $b } elseif ($Crop) { Get-Rect $Crop $b } else { Get-Rect "" $b }
$gap = 6
$pic = New-Object Drawing.Bitmap (2 * $CellWidth + $gap), $CellHeight, ([Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [Drawing.Graphics]::FromImage($pic)
$g.Clear([Drawing.Color]::Black)
$g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAlias
$g.DrawImage($a, (New-Object Drawing.Rectangle 0, 0, $CellWidth, $CellHeight), $ra, [Drawing.GraphicsUnit]::Pixel)
$g.DrawImage($b, (New-Object Drawing.Rectangle ($CellWidth + $gap), 0, $CellWidth, $CellHeight), $rb, [Drawing.GraphicsUnit]::Pixel)
$font = New-Object Drawing.Font "Segoe UI", ([Math]::Max(16, [int]($CellHeight / 34))), ([Drawing.FontStyle]::Bold), ([Drawing.GraphicsUnit]::Pixel)
$band = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(190, 0, 0, 0))
$x = 0
foreach ($caption in $CaptionLeft, $CaptionRight) {
    if ($caption) {
        $size = $g.MeasureString($caption, $font)
        $at = if ($CaptionsAtRight) { $x + $CellWidth - [int]$size.Width - 24 } else { $x }
        $g.FillRectangle($band, $at, 0, [int]$size.Width + 24, [int]$size.Height + 12)
        $g.DrawString($caption, $font, [Drawing.Brushes]::White, $at + 12, 6)
    }
    $x += $CellWidth + $gap
}
$g.Dispose(); $a.Dispose(); $b.Dispose()
$dir = Split-Path $Out -Parent
if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }
if ($Out -match '\.jpe?g$') {
    $codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
    $ep = New-Object Drawing.Imaging.EncoderParameters 1
    $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 92L
    $pic.Save($Out, $codec, $ep)
} else { $pic.Save($Out, [Drawing.Imaging.ImageFormat]::Png) }
"{0}  {1}x{2}  {3:N0} KB" -f (Split-Path $Out -Leaf), $pic.Width, $pic.Height, ((Get-Item $Out).Length / 1KB)
$pic.Dispose()
