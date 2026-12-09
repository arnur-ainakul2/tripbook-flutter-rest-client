# Generates Tripbook's own icon and splash images with no external tools.
# Run from the project root:  powershell -ExecutionPolicy Bypass -File tool/make_brand_assets.ps1
#
# Output (all 1:1 PNGs):
#   assets/branding/icon.png             1024  full-bleed legacy / iOS icon
#   assets/branding/icon_foreground.png  1024  transparent adaptive foreground
#   assets/branding/splash.png            768  transparent logo for the splash
#   assets/branding/splash_android12.png 1152  transparent, inside the 768 circle

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'assets\branding'
New-Item -ItemType Directory -Force -Path $out | Out-Null

$bgTop = [System.Drawing.ColorTranslator]::FromHtml('#0F3D3E')
$bgBottom = [System.Drawing.ColorTranslator]::FromHtml('#1F7A6B')
$white = [System.Drawing.Color]::White

function New-Bitmap([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bmp.SetResolution(96, 96)
    return $bmp
}

function New-Graphics($bmp) {
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)
    return $g
}

# A globe (three ellipses) with a location pin, in a 1024 design space.
function Draw-Glyph($g, [single]$size, [single]$s, $color) {
    $brush = New-Object System.Drawing.SolidBrush($color)
    $pen = New-Object System.Drawing.Pen($color, (26 * $s))
    $cx = $size / 2
    $cy = $size / 2
    $r = 250 * $s

    $g.DrawEllipse($pen, [single]($cx - $r), [single]($cy - $r), [single](2 * $r), [single](2 * $r))
    $g.DrawEllipse($pen, [single]($cx - ($r * 0.5)), [single]($cy - $r), [single]$r, [single](2 * $r))
    $g.DrawEllipse($pen, [single]($cx - $r), [single]($cy - ($r * 0.5)), [single](2 * $r), [single]$r)

    # Pin: a circle and a triangle, overlapping the globe's lower-right edge.
    $pinR = 82 * $s
    $px = $cx + (165 * $s)
    $py = $cy + (70 * $s)
    $pin = New-Object System.Drawing.Drawing2D.GraphicsPath
    $pin.AddEllipse([single]($px - $pinR), [single]($py - $pinR), [single](2 * $pinR), [single](2 * $pinR))
    $points = @(
        (New-Object System.Drawing.PointF([single]($px - ($pinR * 0.72)), [single]($py + ($pinR * 0.55)))),
        (New-Object System.Drawing.PointF([single]($px + ($pinR * 0.72)), [single]($py + ($pinR * 0.55)))),
        (New-Object System.Drawing.PointF([single]$px, [single]($py + ($pinR * 1.95))))
    )
    $pin.AddPolygon($points)
    $g.FillPath($brush, $pin)
    $pin.Dispose()
    $pen.Dispose()
    $brush.Dispose()
}

# --- icon.png: full-bleed gradient, white glyph over the safe area ----------
$size = 1024
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
$rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $rect, $bgTop, $bgBottom, [System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal)
$g.FillRectangle($grad, $rect)
$halo = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(18, 255, 255, 255))
$g.FillEllipse($halo, 32, 32, 960, 960)
$halo.Dispose()
Draw-Glyph $g $size 0.86 $white
$grad.Dispose()
$g.Dispose()
$bmp.Save((Join-Path $out 'icon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# --- icon_foreground.png: transparent, glyph inside the 66% safe zone -------
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
Draw-Glyph $g $size 0.52 $white
$g.Dispose()
$bmp.Save((Join-Path $out 'icon_foreground.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# --- splash.png: 768 transparent logo --------------------------------------
$size = 768
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
Draw-Glyph $g $size 0.62 $white
$g.Dispose()
$bmp.Save((Join-Path $out 'splash.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# --- splash_android12.png: 1152, glyph inside the central 768 circle -------
$size = 1152
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
Draw-Glyph $g $size 0.46 $white
$g.Dispose()
$bmp.Save((Join-Path $out 'splash_android12.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

Get-ChildItem $out | ForEach-Object {
    $img = [System.Drawing.Image]::FromFile($_.FullName)
    "{0}: {1}x{2}, {3:N1} KB" -f $_.Name, $img.Width, $img.Height, ($_.Length / 1KB)
    $img.Dispose()
}
