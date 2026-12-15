# ProceduralScatter 1.0.0

复制本目录到 addons，启用 Procedural Scatter，添加 ProceduralScatter。meshes 接受多个 Mesh，留空时显示示例石子。以节点为中心，在局部 XZ 平面用 area 指定宽深，exclude 以 Rect2 指定留空区域。固定 seed_value 可复现布局，scale_range 控制缩放，spacing 限制中心间距。count 是期望数量，最多尝试 12 倍，空间不足时实际数量会减少。

启用 project_to_ground 前先为地面添加碰撞体并设置 ground_mask。沿世界 Y 轴上下各 50 米检测，max_slope 为最大坡度角，align_normal 对齐法线。移动节点或地形更新完成后点 Reproject，运行时可在物理帧调用 rebuild()。选择只含地面的碰撞层，避免落在屋顶。排除区和间距按投射前的点心计算。每种网格生成一批 MultiMesh，不添加碰撞。
