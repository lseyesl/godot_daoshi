param([string]$Root = '.local/recast/v08')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$ids = 'shen-zhao','keeper','ferry-worker','paper-artisan','temple-keeper','trader','embroiderer','scholar','physician','butcher','elder'
$names = '沈照','掌柜','船工','纸扎女匠','守殿人','商贩','绣娘','书生','郎中','屠夫','老妪'
$poses = 'neutral','welcome','doubt','fear','grief','anger','uncanny','blink','speech'
$labels = '平静','迎客','狐疑','惊惧','悲戚','愠怒','诡笑','闭眼','说话'
$paper = [Drawing.Color]::FromArgb(242,237,226)
$ink = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(51,46,42))
$seal = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(151,55,35))
$tile = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(217,210,196))
$title = [Drawing.Font]::new("Microsoft YaHei",32,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$font = [Drawing.Font]::new("Microsoft YaHei",23,[Drawing.GraphicsUnit]::Pixel)
$small = [Drawing.Font]::new("Microsoft YaHei",17,[Drawing.GraphicsUnit]::Pixel)
$center = [Drawing.StringFormat]::new()
$center.Alignment = [Drawing.StringAlignment]::Center
$all = [Drawing.Bitmap]::new(1764,2120)
$g = [Drawing.Graphics]::FromImage($all)
$g.Clear($paper)
$g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawString('归灯镇    /    人物表情',$title,$ink,28,14)
$g.DrawString('GNM   /   OPENXR      +      24 CHANNELS      /      08',$small,$seal,1300,28)
for ($i=0;$i -lt 11;$i++) {
    $id = $ids[$i]
    $page = [Drawing.Bitmap]::new(1248,1428)
    $p = [Drawing.Graphics]::FromImage($page)
    $p.Clear($paper)
    $p.DrawString(('归灯镇    /    '+$names[$i]),$title,$ink,32,18)
    $p.DrawString('人物表情     08     /     24   CHANNELS',$small,$seal,910,33)
    $v = 111+181*$i
    $g.DrawString($names[$i],$font,$ink,64,($v+72),$center)
    for ($j=0;$j -lt 9;$j++) {
        $x = 32+400*($j%3)
        $y = 82+444*[math]::Floor($j/3)
        $u = 126+181*$j
        $im = [Drawing.Image]::FromFile((Resolve-Path "$Root/$id-$($poses[$j]).png"))
        $p.FillRectangle($tile,$x,$y,384,384)
        $p.DrawImage($im,$x,$y,384,384)
        $p.DrawString($labels[$j],$font,$ink,($x+192),($y+394),$center)
        if (!$i) { $g.DrawString($labels[$j],$font,$seal,($u+87),69,$center) }
        $g.FillRectangle($tile,$u,$v,174,174)
        $g.DrawImage($im,$u,$v,174,174)
        $im.Dispose()
    }
    $page.Save("$Root/models/$id.png",[Drawing.Imaging.ImageFormat]::Png)
    $p.Dispose()
    $page.Dispose()
}
$all.Save("$Root/models/expressions.png",[Drawing.Imaging.ImageFormat]::Png)
foreach ($item in $all,$g,$title,$font,$small,$center,$tile,$seal,$ink) { $item.Dispose() }
