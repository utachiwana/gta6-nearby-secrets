# Draws his picture for the phone: a gem in the same grey circle the game gives an unknown number.
#   avatar.ps1 -Out ..\scripts\lib\nearby_secrets
param([string]$Out)
Add-Type -AssemblyName System.Drawing
$n = 256; $s = $n * 4
$b = New-Object Drawing.Bitmap $s, $s; $g = [Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'; $g.Clear([Drawing.Color]::Transparent)
$r = New-Object Drawing.Rectangle 0, 0, $s, $s
$grey = New-Object Drawing.Drawing2D.LinearGradientBrush $r, ([Drawing.ColorTranslator]::FromHtml('#5A5A5C')), ([Drawing.ColorTranslator]::FromHtml('#A2A2A4')), 90
$g.FillEllipse($grey, 6, 6, $s - 12, $s - 12)
function P([int[]]$c) { [Drawing.PointF[]]@(for ($i = 0; $i -lt $c.Count; $i += 2) { New-Object Drawing.PointF $c[$i], $c[$i + 1] }) }
$white = New-Object Drawing.SolidBrush ([Drawing.Color]::White)
$g.FillPolygon($white, (P 352, 290, 672, 290, 822, 462, 512, 800, 202, 462))
# The facets are cut out, so that the circle shows through.
$cut = New-Object Drawing.Pen $grey, 22; $cut.LineJoin = 'Round'
$g.DrawLine($cut, 190, 462, 834, 462)
$g.DrawLines($cut, (P 352, 280, 400, 462, 512, 810, 624, 462, 672, 280))
$g.DrawLines($cut, (P 400, 462, 512, 280, 624, 462))
$o = New-Object Drawing.Bitmap $n, $n; $h = [Drawing.Graphics]::FromImage($o); $h.InterpolationMode = 'HighQualityBicubic'; $h.PixelOffsetMode = 'HighQuality'; $h.DrawImage($b, 0, 0, $n, $n)
$o.Save((Join-Path (Resolve-Path $Out).Path 'lookout.png'), [Drawing.Imaging.ImageFormat]::Png)
