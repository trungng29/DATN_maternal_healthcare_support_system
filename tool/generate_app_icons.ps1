Add-Type -AssemblyName System.Drawing

$projectRoot = Split-Path -Parent $PSScriptRoot

function New-BrandIcon([int]$size, [string]$path, [bool]$rounded) {
    $bitmap = New-Object System.Drawing.Bitmap($size, $size)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.Clear([System.Drawing.Color]::Transparent)

    $blue = [System.Drawing.Color]::FromArgb(5, 91, 184)
    $white = [System.Drawing.Color]::White
    $fill = New-Object System.Drawing.SolidBrush($blue)
    if ($rounded) {
        $r = [single]($size * 0.23)
        $shape = New-Object System.Drawing.Drawing2D.GraphicsPath
        $shape.AddArc(0, 0, $r, $r, 180, 90)
        $shape.AddArc($size - $r, 0, $r, $r, 270, 90)
        $shape.AddArc($size - $r, $size - $r, $r, $r, 0, 90)
        $shape.AddArc(0, $size - $r, $r, $r, 90, 90)
        $shape.CloseFigure()
        $graphics.FillPath($fill, $shape)
        $shape.Dispose()
    } else {
        $graphics.FillRectangle($fill, 0, 0, $size, $size)
    }

    $shield = New-Object System.Drawing.Drawing2D.GraphicsPath
    $shield.AddLines([System.Drawing.PointF[]]@(
        [System.Drawing.PointF]::new($size * 0.5, $size * 0.19),
        [System.Drawing.PointF]::new($size * 0.73, $size * 0.29),
        [System.Drawing.PointF]::new($size * 0.70, $size * 0.58),
        [System.Drawing.PointF]::new($size * 0.63, $size * 0.69),
        [System.Drawing.PointF]::new($size * 0.5, $size * 0.79),
        [System.Drawing.PointF]::new($size * 0.37, $size * 0.69),
        [System.Drawing.PointF]::new($size * 0.30, $size * 0.58),
        [System.Drawing.PointF]::new($size * 0.27, $size * 0.29),
        [System.Drawing.PointF]::new($size * 0.5, $size * 0.19)
    ))
    $pen = New-Object System.Drawing.Pen($white, [single]($size * 0.046))
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $graphics.DrawPath($pen, $shield)
    $graphics.DrawLines($pen, [System.Drawing.PointF[]]@(
        [System.Drawing.PointF]::new($size * 0.40, $size * 0.49),
        [System.Drawing.PointF]::new($size * 0.48, $size * 0.57),
        [System.Drawing.PointF]::new($size * 0.62, $size * 0.43)
    ))

    $directory = Split-Path -Parent $path
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $pen.Dispose(); $shield.Dispose(); $fill.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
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
