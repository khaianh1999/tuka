# Sinh bộ App Icon TuKA (Android mipmap-* và iOS AppIcon.appiconset)
# Thiết kế theo .vscode/Thiết kế màn hình app video kỷ niệm dịp lễ-png/Logo và biểu tượng TuKA.png:
#   - Nền sơn mài #120807 + viền vàng mảnh #F2C45A
#   - Chữ "T" serif vàng kim #F2C45A ở giữa
#   - Bông đào hồng #F7A1B5 ở góc phải chữ T (bỏ ở cỡ < 48px để chữ T luôn rõ)

Add-Type -AssemblyName System.Drawing

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $path.AddArc($x, $y, $d, $d, 180, 90)
  $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $path.CloseFigure()
  return $path
}

function Draw-TuKaIcon([int]$size, [string]$outPath, [bool]$roundedAndroid) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

  $lacquer = [System.Drawing.Color]::FromArgb(255, 18, 8, 7)       # #120807
  $glowCol = [System.Drawing.Color]::FromArgb(255, 44, 18, 13)     # warm center glow
  $gold    = [System.Drawing.Color]::FromArgb(255, 242, 196, 90)   # #F2C45A
  $goldSub = [System.Drawing.Color]::FromArgb(110, 242, 196, 90)
  $blossom = [System.Drawing.Color]::FromArgb(255, 247, 161, 181)  # #F7A1B5
  $blossomDeep = [System.Drawing.Color]::FromArgb(255, 224, 108, 140)

  $g.Clear([System.Drawing.Color]::Transparent)

  if ($roundedAndroid) {
    $pad = [float]($size * 0.04)
    $rectSize = [float]($size - $pad * 2)
    $radius = [float]($size * 0.21)
    $bgPath = New-RoundedRectPath $pad $pad $rectSize $rectSize $radius
    $g.SetClip($bgPath)
    $g.FillPath((New-Object System.Drawing.SolidBrush($lacquer)), $bgPath)
  } else {
    $g.FillRectangle((New-Object System.Drawing.SolidBrush($lacquer)), 0, 0, $size, $size)
  }

  # Subtle radial glow behind T
  $glowRect = New-Object System.Drawing.RectangleF(($size * 0.1), ($size * 0.1), ($size * 0.8), ($size * 0.8))
  $glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
  $glowPath.AddEllipse($glowRect)
  $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush($glowPath)
  $pgb.CenterColor = $glowCol
  $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 18, 8, 7))
  $g.FillEllipse($pgb, $glowRect)
  $pgb.Dispose()
  $glowPath.Dispose()

  # Fine gold frame
  $strokeW = [math]::Max(1.0, $size * 0.018)
  if ($roundedAndroid) {
    $inset = [float]($size * 0.04 + $strokeW * 0.5)
    $frameSize = [float]($size - $inset * 2)
    $framePath = New-RoundedRectPath $inset $inset $frameSize $frameSize ([float]($size * 0.21))
    $pen = New-Object System.Drawing.Pen($goldSub, $strokeW)
    $g.DrawPath($pen, $framePath)
    $pen.Dispose()
    $framePath.Dispose()
  } else {
    $g.ResetClip()
    $inset = [float]($size * 0.07)
    $frameSize = [float]($size - $inset * 2)
    $framePath = New-RoundedRectPath $inset $inset $frameSize $frameSize ([float]($size * 0.16))
    $pen = New-Object System.Drawing.Pen($goldSub, $strokeW)
    $g.DrawPath($pen, $framePath)
    $pen.Dispose()
    $framePath.Dispose()
  }

  $g.ResetClip()

  # Crisp serif "T" centered
  $fontFamily = New-Object System.Drawing.FontFamily("Georgia")
  $emSize = [float]($size * 0.62)
  $sf = [System.Drawing.StringFormat]::GenericTypographic
  $sf.Alignment = [System.Drawing.StringAlignment]::Center
  $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
  $tPath = New-Object System.Drawing.Drawing2D.GraphicsPath
  $centerPt = New-Object System.Drawing.PointF(([float]($size * 0.5)), ([float]($size * 0.53)))
  $tPath.AddString("T", $fontFamily, [int][System.Drawing.FontStyle]::Regular, $emSize, $centerPt, $sf)
  $tBrush = New-Object System.Drawing.SolidBrush($gold)
  $g.FillPath($tBrush, $tPath)
  $tBrush.Dispose()
  $bounds = $tPath.GetBounds()
  $tPath.Dispose()
  $fontFamily.Dispose()

  # 5-petal peach blossom on top-right of T bar for >= 48px
  if ($size -ge 48) {
    $cx = [float]($bounds.Right - $size * 0.025)
    $cy = [float]($bounds.Top + $size * 0.03)
    $petalDist = [float]($size * 0.062)
    $petalR = [float]($size * 0.048)
    $pBrush = New-Object System.Drawing.SolidBrush($blossom)
    for ($i = 0; $i -lt 5; $i++) {
      $ang = (-90 + $i * 72) * [math]::PI / 180.0
      $px = [float]($cx + [math]::Cos($ang) * $petalDist - $petalR)
      $py = [float]($cy + [math]::Sin($ang) * $petalDist - $petalR)
      $g.FillEllipse($pBrush, $px, $py, ($petalR * 2), ($petalR * 2))
    }
    $pBrush.Dispose()

    # Blossom center
    $cR = [float]($size * 0.028)
    $cBrush = New-Object System.Drawing.SolidBrush($blossomDeep)
    $g.FillEllipse($cBrush, ($cx - $cR), ($cy - $cR), ($cR * 2), ($cR * 2))
    $cBrush.Dispose()

    $dotR = [float]($size * 0.015)
    $dBrush = New-Object System.Drawing.SolidBrush($gold)
    $g.FillEllipse($dBrush, ($cx - $dotR), ($cy - $dotR), ($dotR * 2), ($dotR * 2))
    $dBrush.Dispose()
  }

  $dir = Split-Path -Parent $outPath
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose()
  $bmp.Dispose()
}

$root = Split-Path -Parent $PSScriptRoot

# Android mipmaps
$androidTargets = @{
  "mipmap-mdpi"    = 48
  "mipmap-hdpi"    = 72
  "mipmap-xhdpi"   = 96
  "mipmap-xxhdpi"  = 144
  "mipmap-xxxhdpi" = 192
}
foreach ($kv in $androidTargets.GetEnumerator()) {
  $p = Join-Path $root "android\app\src\main\res\$($kv.Key)\ic_launcher.png"
  Draw-TuKaIcon $kv.Value $p $true
  Write-Host "Generated Android $($kv.Key) ($($kv.Value)px)"
}

# iOS AppIcon.appiconset
$iosTargets = @{
  "Icon-App-20x20@1x.png"     = 20
  "Icon-App-20x20@2x.png"     = 40
  "Icon-App-20x20@3x.png"     = 60
  "Icon-App-29x29@1x.png"     = 29
  "Icon-App-29x29@2x.png"     = 58
  "Icon-App-29x29@3x.png"     = 87
  "Icon-App-40x40@1x.png"     = 40
  "Icon-App-40x40@2x.png"     = 80
  "Icon-App-40x40@3x.png"     = 120
  "Icon-App-60x60@2x.png"     = 120
  "Icon-App-60x60@3x.png"     = 180
  "Icon-App-76x76@1x.png"     = 76
  "Icon-App-76x76@2x.png"     = 152
  "Icon-App-83.5x83.5@2x.png" = 167
  "Icon-App-1024x1024@1x.png" = 1024
}
foreach ($kv in $iosTargets.GetEnumerator()) {
  $p = Join-Path $root "ios\Runner\Assets.xcassets\AppIcon.appiconset\$($kv.Key)"
  Draw-TuKaIcon $kv.Value $p $false
  Write-Host "Generated iOS $($kv.Key) ($($kv.Value)px)"
}
