Add-Type -AssemblyName System.Drawing

$projectRoot = Split-Path -Parent $PSScriptRoot

# Package the original website logo at native icon sizes; no artwork is redrawn.
$brandImage = [System.Drawing.Image]::FromFile((Join-Path $projectRoot 'assets/brand/logo-symbol.png'))
function New-BrandIcon([int]$size, [string]$path, [bool]$rounded) {
    $bitmap = New-Object System.Drawing.Bitmap($size, $size)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.Clear([System.Drawing.Color]::White)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
        $scale = ($size * 0.82) / [Math]::Max($brandImage.Width, $brandImage.Height)
        $iconWidth = [single]($brandImage.Width * $scale)
        $iconHeight = [single]($brandImage.Height * $scale)
        $graphics.DrawImage($brandImage, [single](($size - $iconWidth) / 2), [single](($size - $iconHeight) / 2), $iconWidth, $iconHeight)
        New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force | Out-Null
        $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

New-BrandIcon 1024 (Join-Path $projectRoot 'assets\brand\app_icon.png') $false

$androidSizes = @{ 'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96; 'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192 }
foreach ($density in $androidSizes.Keys) {
    New-BrandIcon $androidSizes[$density] (Join-Path $projectRoot "android\app\src\main\res\$density\ic_launcher.png") $true
}

$iosPath = Join-Path $projectRoot 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
$manifest = Get-Content (Join-Path $iosPath 'Contents.json') -Raw | ConvertFrom-Json
foreach ($entry in $manifest.images) {
    if (-not $entry.filename) { continue }
    $points = [double]($entry.size.Split('x')[0])
    $scale = [double]($entry.scale.TrimEnd('x'))
    New-BrandIcon ([int]($points * $scale)) (Join-Path $iosPath $entry.filename) $false
}

$brandImage.Dispose()
