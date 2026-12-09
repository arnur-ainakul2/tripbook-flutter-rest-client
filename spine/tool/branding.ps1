# Draws the Spine launcher icon and splash artwork.
#
# The mark is four book spines (three standing, one leaning) on a shelf.
# Everything is drawn at 1024 px and then scaled, so the files are
# deterministic and can be regenerated with:
#
#   powershell -ExecutionPolicy Bypass -File tool/branding.ps1
#
# Requires Windows PowerShell (System.Drawing).

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'assets\branding'
New-Item -ItemType Directory -Force -Path $out | Out-Null

$green = [System.Drawing.ColorTranslator]::FromHtml('#3F5D4E')
$white = [System.Drawing.Color]::White

function New-Glyph {
  $bitmap = New-Object System.Drawing.Bitmap(1024, 1024)
  $g = [System.Drawing.Graphics]::FromImage($bitmap)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.Clear([System.Drawing.Color]::Transparent)

  $brush = New-Object System.Drawing.SolidBrush($white)
  $clear = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::Transparent)
  $books = @(
    @{ X = 296; Top = 330; W = 112; H = 450; Angle = 0 },
    @{ X = 436; Top = 236; W = 122; H = 544; Angle = 0 },
    @{ X = 590; Top = 356; W = 104; H = 424; Angle = 7 }
  )

  foreach ($book in $books) {
    $state = $g.Save()
    if ($book.Angle -ne 0) {
      # Rotate around the base so the spine still rests on the shelf.
      $g.TranslateTransform($book.X + $book.W / 2, $book.Top + $book.H)
      $g.RotateTransform($book.Angle)
      $g.TranslateTransform(-($book.X + $book.W / 2), -($book.Top + $book.H))
    }
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $radius = 16
    $rect = New-Object System.Drawing.RectangleF($book.X, $book.Top, $book.W, $book.H)
    $d = $radius * 2
    $path.AddArc($rect.X, $rect.Y, $d, $d, 180, 90)
    $path.AddArc($rect.Right - $d, $rect.Y, $d, $d, 270, 90)
    $path.AddArc($rect.Right - $d, $rect.Bottom - $d, $d, $d, 0, 90)
    $path.AddArc($rect.X, $rect.Bottom - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $g.FillPath($brush, $path)

    # Two label bands punched out, so the shape reads as a book, not a bar.
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    foreach ($fraction in @(0.16, 0.74)) {
      $bandY = $book.Top + $book.H * $fraction
      $g.FillRectangle($clear, $book.X + 14, $bandY, $book.W - 28, 9)
    }
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver

    $path.Dispose()
    $g.Restore($state)
  }

  # The shelf under the spines.
  $shelf = New-Object System.Drawing.Drawing2D.GraphicsPath
  $shelfRect = New-Object System.Drawing.RectangleF(278, 800, 468, 26)
  $d = 26
  $shelf.AddArc($shelfRect.X, $shelfRect.Y, $d, $d, 180, 90)
  $shelf.AddArc($shelfRect.Right - $d, $shelfRect.Y, $d, $d, 270, 90)
  $shelf.AddArc($shelfRect.Right - $d, $shelfRect.Bottom - $d, $d, $d, 0, 90)
  $shelf.AddArc($shelfRect.X, $shelfRect.Bottom - $d, $d, $d, 90, 90)
  $shelf.CloseFigure()
  $g.FillPath($brush, $shelf)
  $shelf.Dispose()

  $brush.Dispose()
  $g.Dispose()
  return $bitmap
}

function Save-Scaled($glyph, [int]$size, [double]$scale, [string]$path, $background) {
  $bitmap = New-Object System.Drawing.Bitmap($size, $size)
  $g = [System.Drawing.Graphics]::FromImage($bitmap)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  if ($null -eq $background) {
    $g.Clear([System.Drawing.Color]::Transparent)
  } else {
    $g.Clear($background)
  }
  $side = [int]($size * $scale)
  $offset = [int](($size - $side) / 2)
  $g.DrawImage($glyph, $offset, $offset, $side, $side)
  $g.Dispose()
  $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bitmap.Dispose()
}

$glyph = New-Glyph
Save-Scaled $glyph 1024 1.0 (Join-Path $out 'icon.png') $green
Save-Scaled $glyph 1024 1.0 (Join-Path $out 'icon_foreground.png') $null
Save-Scaled $glyph 768 0.78 (Join-Path $out 'splash.png') $null
Save-Scaled $glyph 1152 0.58 (Join-Path $out 'splash_android12.png') $null
$glyph.Dispose()

Write-Host "Branding written to $out"
