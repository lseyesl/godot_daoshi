param([string]$Root = $env:RECAST_DIR)
# Layout existing front/back renders beside the unmodified source panels at the same scale.
Add-Type -AssemblyName System.Drawing
$labels = @("商贩","绣娘","沈照","掌柜","船工","纸扎女匠","守殿人","书生","郎中","屠夫","老妪")
$front = @(266,266,266,276,280,262,266,262,269,282,259)
$rear = @(747,754,766,793,785,744,775,770,758,803,762)
$ink = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(50,43,38))
$red = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(142,51,34))
$line = [Drawing.Pen]::new([Drawing.Color]::FromArgb(183,162,134),2)
$ground = [Drawing.Color]::FromArgb(235,230,219)
$font = [Drawing.Font]::new("Microsoft YaHei",24,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$small = [Drawing.Font]::new("Microsoft YaHei",21,[Drawing.GraphicsUnit]::Pixel)
$align = [Drawing.StringFormat]::new()
$align.Alignment = [Drawing.StringAlignment]::Center
$face = [Drawing.Bitmap]::new(1632,1950)
$fg = [Drawing.Graphics]::FromImage($face)
$fg.Clear($ground)
$fg.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$fg.DrawString("归灯镇    /    人物面部对照", $font, $ink, 816, 14, $align)
$versions = @("参考图","第五版","第七版")
foreach ($start in 0,816) {
    for ($j=0;$j -lt 3;$j++) {
        $fg.DrawString($versions[$j], $small, $red, ($start+205+240*$j), 57, $align)
    }
}
$i = 0
foreach ($record in Get-Content "$Root/parts.txt") {
    $id,$ref = $record.Split(" ")[0,1]
    if (!(Test-Path "$Root/after/$id.png")) { $i++; continue }
    $sheet = [Drawing.Bitmap]::new(1610,2220)
    $g = [Drawing.Graphics]::FromImage($sheet)
    $g.Clear($ground)
    $g.DrawString(("归灯镇    /    "+$labels[$i]+"    /    正背面对照"),$font,$ink,805,15,$align)
    $g.DrawLine($line,32,56,1578,56)
    $g.DrawLine($line,32,1147,1578,1147)
    $x = ($i%2)*816
    $y = 93+[math]::Floor($i/2)*309
    $fg.DrawLine($line,$x+15,$y,$x+801,$y)
    $fg.DrawString($labels[$i],$small,$ink,($x+52),($y+137),$align)
    $j = 0
    foreach ($path in "refs/$ref","before/$id","after/$id") {
        $im = [Drawing.Image]::FromFile((Resolve-Path "$Root/$path.png"))
        $cx = if ($j -eq 0) {$front[$i]} else {270}
        $bx = if ($j -eq 0) {$rear[$i]} else {810}
        $brush = if ($j -eq 2) {$red} else {$ink}
        $fg.DrawImage($im,[Drawing.Rectangle]::new(($x+95+240*$j),($y+8),220,292),($cx-82),0,164,218,[Drawing.GraphicsUnit]::Pixel)
        foreach($row in 0,1) {
            $mid = if ($row) {$bx} else {$cx}
            $dir = if ($row) {"背面"} else {"正面"}
            $g.DrawString(($versions[$j]+"   "+$dir),$small,$brush,(275+$j*530),(68+$row*1084),$align)
            $g.DrawImage($im,[Drawing.Rectangle]::new((15+530*$j),(105+1084*$row),520,1024),($mid-260),0,520,1024,[Drawing.GraphicsUnit]::Pixel)
        }
        $im.Dispose()
        $j++
    }
    $sheet.Save("$Root/models/$id-compare.png",[Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $sheet.Dispose()
    $i++
}
$face.Save("$Root/models/faces.png",[Drawing.Imaging.ImageFormat]::Png)
foreach ($item in $fg,$face,$ink,$red,$line,$font,$small,$align) { $item.Dispose() }
