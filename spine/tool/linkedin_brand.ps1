# Draws LinkedIn-ready Spine artwork from the launcher glyph.
#
#   powershell -ExecutionPolicy Bypass -File tool/linkedin_brand.ps1
#
# Output: docs/linkedin/spine-logo-1024.png,
#         docs/linkedin/spine-logo-wordmark-1024.png,
#         docs/linkedin/spine-banner-1584x396.png

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'docs\linkedin'
New-Item -ItemType Directory -Force -Path $out | Out-Null

$green = [System.Drawing.ColorTranslator]::FromHtml('#3F5D4E')
$white = [System.Drawing.Color]::White
$soft = [System.Drawing.Color]::FromArgb(205, 255, 255, 255)
$faint = [System.Drawing.Color]::FromArgb(150, 255, 255, 255)
$glyph = [System.Drawing.Image]::FromFile(
  (Join-Path $root 'assets\branding\icon_foreground.png')
)

function Save-Png($bitmap, [string]$name) {
  $path = Join-Path $out $name
  $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  Write-Host "wrote $path"
}

function New-Canvas([int]$width, [int]$height) {
  $bitmap = New-Object System.Drawing.Bitmap($width, $height)
  $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $graphics.Clear($green)
  return @($bitmap, $graphics)
}

function New-Font([string]$family, [float]$pixels, [string]$style = 'Regular') {
  return New-Object System.Drawing.Font(
    $family,
    $pixels,
    [System.Drawing.FontStyle]::$style,
    [System.Drawing.GraphicsUnit]::Pixel
  )
}

# 1. Square project logo. The glyph is enlarged a little compared with the
# launcher icon so the three spines stay readable in a small avatar.
$logo, $g = New-Canvas 1024 1024
$side = [int](1024 * 1.12)
$offset = [int]((1024 - $side) / 2)
$g.DrawImage($glyph, $offset, $offset, $side, $side)
$g.Dispose()
Save-Png $logo 'spine-logo-1024.png'
$logo.Dispose()

# 2. Logo plus the wordmark, for a post or the project card.
$wordmark, $g = New-Canvas 1024 1024
$g.DrawImage($glyph, 162, -12, 700, 700)

$center = New-Object System.Drawing.StringFormat
$center.Alignment = [System.Drawing.StringAlignment]::Center
$center.LineAlignment = [System.Drawing.StringAlignment]::Center

$titleFont = New-Font 'Segoe UI Semibold' 150
$titleBrush = New-Object System.Drawing.SolidBrush($white)
$titleRect = New-Object System.Drawing.RectangleF(0, 600, 1024, 220)
$g.DrawString('Spine', $titleFont, $titleBrush, $titleRect, $center)

$tagFont = New-Font 'Segoe UI' 30
$tagBrush = New-Object System.Drawing.SolidBrush($soft)
$tagRect = New-Object System.Drawing.RectangleF(0, 824, 1024, 60)
$g.DrawString('PERSONAL READING SHELF', $tagFont, $tagBrush, $tagRect, $center)

$titleFont.Dispose()
$titleBrush.Dispose()
$tagFont.Dispose()
$tagBrush.Dispose()
$g.Dispose()
Save-Png $wordmark 'spine-logo-wordmark-1024.png'
$wordmark.Dispose()

# 3. LinkedIn banner: 1584 x 396 is the current profile cover ratio.
$banner, $g = New-Canvas 1584 396
$g.DrawImage($glyph, 72, 42, 312, 312)

$left = New-Object System.Drawing.StringFormat
$left.Alignment = [System.Drawing.StringAlignment]::Near
$left.LineAlignment = [System.Drawing.StringAlignment]::Near

$nameFont = New-Font 'Segoe UI Semibold' 116
$nameBrush = New-Object System.Drawing.SolidBrush($white)
$g.DrawString('Spine', $nameFont, $nameBrush, 430, 62)

$lineFont = New-Font 'Segoe UI' 38
$lineBrush = New-Object System.Drawing.SolidBrush($soft)
$g.DrawString('Your personal reading shelf', $lineFont, $lineBrush, 436, 208)

$metaFont = New-Font 'Segoe UI' 25
$metaBrush = New-Object System.Drawing.SolidBrush($faint)
# Built from a code point: Windows PowerShell 5.1 reads this UTF-8 file as
# ANSI, so a literal middle dot would turn into two mojibake characters.
$dot = [string][char]0x00B7
$g.DrawString(
  "Flutter  $dot  Open Library  $dot  restful-api.dev",
  $metaFont,
  $metaBrush,
  438,
  272
)

# A thin shelf under the copy.
$shelfPen = New-Object System.Drawing.Pen($faint, 3)
$g.DrawLine($shelfPen, 438, 330, 1160, 330)

$nameFont.Dispose()
$nameBrush.Dispose()
$lineFont.Dispose()
$lineBrush.Dispose()
$metaFont.Dispose()
$metaBrush.Dispose()
$shelfPen.Dispose()
$g.Dispose()
Save-Png $banner 'spine-banner-1584x396.png'
$banner.Dispose()

$glyph.Dispose()
Write-Host "LinkedIn artwork written to $out"
