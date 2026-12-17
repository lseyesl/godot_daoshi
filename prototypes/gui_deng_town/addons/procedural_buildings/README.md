# ProceduralBuilding 2.5.0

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

Mid Poly 默认关闭。开启后在每层正面按开间增加柱箍、叠托、滴水线和窗下压条，首层追加三级柱脚。Stone Base 可指定柱脚材质。饰件不生成碰撞，保留原门洞与自定义窗模块。屋顶需独立勾选 Mid Poly。

## 2.4 木构立面

勾选 Crafted Facade 即可启用，默认关闭，可和 Mid Poly 分开使用。原场景不会自动升级。Timber 控制主体木色，Trim 用于细木作和深色压条，Window Paper 用于窗纸和格扇。未指定时使用独立的默认材质。

- Lattice 支持自动、直棂、菱花、回纹、下挡板窗。Door Style 支持自动、板门、格扇、门钉门。自动模式下，民居按种子选窗，客栈加挑廊和菱花，商铺加垂帘、柜台饰板和挡窗，祠堂用回纹，殿堂用菱花。祠堂、殿堂均增加柱箍和三层简化斗拱。
- 固定 Seed Value 逐步调高 Decay 可在原缺损位置继续增加破纸、断棂、斜封板和露砖。Stone Base 同时用于墙脚露砖。缺瓦需要另装 Procedural Roof 并开启 Auto Fit。
- 首层正中 Open Door 为静态内开双扇，关闭时补门和碰撞。Exterior Only 始终封闭。自定义 Window Module 优先于自动窗，保留普通关闭房屋的自定义中央窗。挑廊、门扇、斗拱为视觉构件，挑廊不可行走。破窗仍挡人。只在近景重点房屋启用，建议保留 Batch Geometry。
- 完整示例工程 F6 运行 examples/architecture/timber_study.tscn。1～5 切换房型，6、7 查看窗、门，空格对照旧版，W 增加破败程度并循环。单独安装建筑插件无需示例依赖。

## 2.5 生活痕迹与旧木

- Household Details 默认关闭。至少三开间时，民居生成晾晒架、柴垛，客栈生成灯笼，商铺生成布幌、货盘，祠堂和殿堂有供案，殿堂另挂祈愿布。客栈匾额依附二层木构挑廊，需同时开启 Crafted Facade。饰物不增加碰撞、拾取或剧情状态。中央门洞保留，避免与人工布置重复。
- Weathering 控制木材风化，默认 0。标准材质副本调整颜色和粗糙度，带 wood_weathering 浮点参数的 ShaderMaterial 副本由着色器处理，其余材质原样保留。使用 art_style 的 mid_palette 时有露木、漆面磨损和柱脚潮痕，坡地需按地坪调整 ground_y。
- 运行 timber_study 后，V 切换 2.4 和 2.5，空格切换至旧基础立面。屋顶造型需另装 Procedural Roof 2.2，选择 Crown。外部种子控制布条长度、缺失和柴木排列，屋顶造型按需选择。
