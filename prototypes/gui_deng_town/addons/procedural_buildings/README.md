# ProceduralBuilding 2.2.0

把目录放到 Godot 4.7.2 工程的 addons，在插件页启用 Procedural Building。添加 ProceduralBuilding，原点为首层地坪中心，正面朝 +Z。Style 控制建筑构件。选择类型后按 Apply dimensions 套用推荐尺寸，可继续手调。按钮会覆盖已有尺寸。

|类型|开间 × 层|开间宽 / 层高 / 进深（米）|构件|
|---|---|---|---|
|HOUSE 民居|3 × 1|3 / 3 / 6|梁柱、窗格、隔间|
|INN 客栈|3 × 2|3.4 / 3.2 / 8|前檐雨棚、二层平台与楼梯|
|SHOP 铺面|3 × 1|2.8 / 3 / 5|柜台与短雨棚|
|SHRINE 祠堂|5 × 1|3 / 3.6 / 8|前廊、柱础|
|TEMPLE 殿堂|5 × 1|3.6 / 4.2 / 10|加高加宽的前廊与柱础|

- exterior_only 封闭入口并省略楼板、楼梯和隔墙。open_door 在可进入模式留出中央入口。partitions 控制侧间。collision 生成静态碰撞。入口和室内门洞保持开放，没有动态门扇。
- 楼梯位于右侧，向 -Z 上行。两端平台各至少 1.3 m。宽度不足 4.5 m 或进深小于 2.6 + 1.08 × 层高时不切楼板，检查器给出警告。踏步配连续斜坡碰撞。
- decay 和 seed_value 控制缺窗棂、修补板和自动适配屋顶的缺瓦。window_module 使用 Node3D 场景，窗中心为原点，窗洞宽为开间减 0.22 米，高 1.2 米。自定义窗需自带碰撞。
- timber 与 plaster 可替换材质。batch_geometry 将同材质方形构件合批，碰撞独立。推荐世界空间三平面纹理。自定义窗和手放子节点不参与合批。kit.gd 的 collect 可读取原场景网格。
- 可添加 ProceduralRoof 直接子节点并启用其 auto_fit，手动指定屋顶形式。仅保存参数和手工节点，重新打开时生成预览。完整示例见 examples/architecture/abandoned_inn.tscn。
建筑 2.1 支持同级散布节点读取含前廊和入口净空的轮廓，尺寸或位置更新后通知散布节点。

2.2 提供独立于散布净空的墙脚和遮雨轮廓，自动跳过正门。
