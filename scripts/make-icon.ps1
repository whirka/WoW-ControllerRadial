<#
.SYNOPSIS
  Draws the project logo: a ring of eight slots, one aimed at (lit gold),
  with the stick's aim pointing to it from the centre.

.EXAMPLE
  .\scripts\make-icon.ps1             # media\icon-400.png
  .\scripts\make-icon.ps1 -Size 1024  # media\icon-1024.png
#>
param([int]$Size = 400)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "media\icon-$Size.png"
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null

$s = $Size / 400.0 # everything below is laid out on a 400 px canvas
function P([double]$v) { [float]($v * $s) }
function Color([int]$a, [int]$r, [int]$g, [int]$b) { [Drawing.Color]::FromArgb($a, $r, $g, $b) }

$bmp = New-Object Drawing.Bitmap $Size, $Size
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.Clear([Drawing.Color]::Transparent)
$c = P 200

# Background: a dark disc, lighter in the middle
$disc = New-Object Drawing.Drawing2D.GraphicsPath
$disc.AddEllipse((P 8), (P 8), (P 384), (P 384))
$bg = New-Object Drawing.Drawing2D.PathGradientBrush $disc
$bg.CenterColor = Color 255 44 38 52
$bg.SurroundColors = @(Color 255 14 12 18)
$g.FillPath($bg, $disc)

# Metal rim: dark edge, bronze band, light bevel
$g.DrawEllipse((New-Object Drawing.Pen (Color 255 8 6 4), (P 10)), (P 13), (P 13), (P 374), (P 374))
$g.DrawEllipse((New-Object Drawing.Pen (Color 255 150 122 74), (P 8)), (P 18), (P 18), (P 364), (P 364))
$g.DrawEllipse((New-Object Drawing.Pen (Color 200 222 196 140), (P 2)), (P 23), (P 23), (P 354), (P 354))

# Eight slots on a circle; the one at the upper right is aimed at
$radius = 118
$slot = 64
$lit = 1 # index 0 = top, clockwise
for ($i = 0; $i -lt 8; $i++) {
    $angle = [Math]::PI / 2 - $i * [Math]::PI / 4
    $x = 200 + [Math]::Cos($angle) * $radius
    $y = 200 - [Math]::Sin($angle) * $radius
    $rect = New-Object Drawing.RectangleF (P ($x - $slot / 2)), (P ($y - $slot / 2)), (P $slot), (P $slot)
    if ($i -eq $lit) {
        # Glow behind it
        $glowPath = New-Object Drawing.Drawing2D.GraphicsPath
        $glowPath.AddEllipse((P ($x - 58)), (P ($y - 58)), (P 116), (P 116))
        $glow = New-Object Drawing.Drawing2D.PathGradientBrush $glowPath
        $glow.CenterColor = Color 190 255 196 70
        $glow.SurroundColors = @(Color 0 255 160 40)
        $g.FillPath($glow, $glowPath)
        $fill = New-Object Drawing.Drawing2D.LinearGradientBrush $rect, (Color 255 255 222 120), (Color 255 214 138 30), 90
        $g.FillEllipse($fill, $rect)
        $g.DrawEllipse((New-Object Drawing.Pen (Color 255 255 246 200), (P 4)), $rect)
    } else {
        $fill = New-Object Drawing.Drawing2D.LinearGradientBrush $rect, (Color 255 74 68 86), (Color 255 34 30 42), 90
        $g.FillEllipse($fill, $rect)
        $g.DrawEllipse((New-Object Drawing.Pen (Color 255 120 106 78), (P 3)), $rect)
    }
}

# The stick's aim: from the centre toward the lit slot
$angle = [Math]::PI / 2 - $lit * [Math]::PI / 4
$tipX = 200 + [Math]::Cos($angle) * 70
$tipY = 200 - [Math]::Sin($angle) * 70
$aim = New-Object Drawing.Pen (Color 255 255 214 100), (P 9)
$aim.StartCap = [Drawing.Drawing2D.LineCap]::Round
$aim.CustomEndCap = New-Object Drawing.Drawing2D.AdjustableArrowCap 3, 3
$g.DrawLine($aim, $c, $c, (P $tipX), (P $tipY))

# Centre: the stick's cap
$capRect = New-Object Drawing.RectangleF (P 172), (P 172), (P 56), (P 56)
$cap = New-Object Drawing.Drawing2D.LinearGradientBrush $capRect, (Color 255 96 90 108), (Color 255 30 27 36), 90
$g.FillEllipse($cap, $capRect)
$g.DrawEllipse((New-Object Drawing.Pen (Color 255 160 136 90), (P 3)), $capRect)

$g.Dispose()
$bmp.Save($out, [Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Host "Saved $out"
