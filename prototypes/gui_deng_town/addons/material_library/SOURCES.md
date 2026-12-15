# 资源与兼容清单

六套贴图均来自 Poly Haven，[CC0 1.0](https://polyhaven.com/license)。全部为 1024 × 1024 JPG。下表链接末尾为基础文件名，基础色无后缀，OpenGL 法线用 _nor_gl，粗糙度用 _rough。缩略图为本插件在 Godot 内离线渲染。

|预设 ID|素材|基础色|GL 法线|粗糙度|原目录|
|---|---|---|---|---|---|
|wood_rough、wood_aged|[Rough Wood](https://polyhaven.com/a/rough_wood)|有|有|有|addons/environment_materials/textures|
|plaster_lime|[Rough Plaster Brick 04](https://polyhaven.com/a/rough_plaster_brick_04)|有|有|标量|assets/weather|
|plaster_damaged|[Damaged Plaster](https://polyhaven.com/a/damaged_plaster)|有|平面|标量|assets/weather|
|stone_moss|[Mossy Stone Wall](https://polyhaven.com/a/mossy_stone_wall)|有|有|有|addons/environment_materials/textures|
|stone_paving|[Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08)|有|有|有|terrain/stone|
|stone_rock|[Rock Boulder Dry](https://polyhaven.com/a/rock_boulder_dry)|有|有|有|terrain/stone|
|tile_grey|本项目着色器生成瓦色、搭接和风化|程序|程序|标量|无外部文件|

## 同步与内存

发布目录 textures 自带 15 张原图。同名原图可用 sha256sum 比较，先复核差异和许可证，再单向更新插件副本并重新导入。保留各自的 .import 和 UID，不复制 .godot，不逆向覆盖原镇资源。空工程验证后再打包。用户自定义预设的贴图和许可需由用户另行打包。

同路径纹理由 Godot 缓存，两个木材共用同组图。旧路径与插件路径同时加载会产生两份纹理。原镇没有自动创建库，避免常驻展台或逐构件创建库。混用旧资源的大场景可在项目分支将预设 Texture2D 引用统一指向同一套原图，分发独立包时仍用自带路径。打开库时会读取全部预设，关闭面板释放预览世界，预设仍缓存至插件卸载。

## 旧接口

保留 addons/environment_materials/weather.gd、surface.gdshader、temple.gdshader 及全部路径。旧 family 0 可按墙况选 plaster_lime 或 plaster_damaged，1 选 wood_rough 或 wood_aged，2 选 stone_moss 或 stone_rock，3 选 tile_grey，4 选 stone_paving。5 的玻璃、旧客栈的坐标遮罩、旧寺专属材质与街巷混合效果没有等价替换。以上仅是人工选材建议。风动、透明、流体、地形、散布、专用岩石和树木生成器继续由原模块负责。
