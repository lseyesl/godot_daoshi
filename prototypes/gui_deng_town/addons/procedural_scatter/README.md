# ProceduralScatter 2.2.0

Godot 4.7.2 中复制本目录到 addons，启用 Procedural Scatter，添加 ProceduralScatter。用 area 定义局部 XZ 区域，exclude 用 Rect2 排除点心，spacing 定义点心最小间距。count 是上限，最多尝试 12 倍。固定 seed_value 和场景可复现分布，scale_range 控制大小。meshes 可选多个 Mesh，留空时 cover 提供石子、苔藓、落叶、碎瓦四种低模形状。每种网格由一个 MultiMesh 绘制，不添加碰撞。

## 布局联动

启用 avoid_layout，读取同一父节点下提供 scatter_outline(target) 的对象。支持建筑 2.1 的墙体、前廊和门前通道，道路 2.0 的铺面和沟槽，河水 1.1 的实际边缘及变宽剖面。三个插件均为可选依赖。对象须与散布节点同级。自定义对象可返回目标局部 XZ 坐标的 PackedVector2Array，并在更新时发出 footprint_changed 信号。

clearance 是外加净距，已考虑网格局部 XZ 包围盒外接半径和随机缩放。edge_band 大于零时只在净距以外指定宽度内生成。各层分别计算间距，层间无碰撞约束。斜坡对齐会改变高物件的水平投影，可按需增大净距。

## 贴地

project_to_ground 沿世界 Y 轴上下各 50 米检测，ground_mask 选地形层，max_slope 限制坡度，align_normal 对齐法线。地形变更后点 Reproject 或在物理帧调用 rebuild()。布局屏蔽在局部 XZ 平面计算，不区分高架层。

2.1 可选 growth_field 指向 EnvironmentInfluence 节点。minimum_growth 控制绿色通道下限，结合适生度加权抽样。未绑定时保留原有散布逻辑。

Mid Poly 默认关闭。开启后，内置石子加密，苔团和落叶使用折面叶簇，瓦片改为弯曲断片。自定义 Meshes 始终优先。开启避让时按实际网格包围盒计算净空，切换细节后允许点数变化。远景大面积植被建议保持关闭。
