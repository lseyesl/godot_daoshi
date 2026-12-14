# Procedural Trees 1.0

在 Godot 4.7.2 验证。把整个 `addons/procedural_trees` 复制到项目根目录下，在「项目设置 → 插件」启用 Procedural Trees。在添加节点窗口搜索以下名称，修改检查器参数即可预览。无需水体插件或归灯镇资源。

## ProceduralTree

单棵山松、枯槐、垂柳或银杏。Tree Seed 决定树形和初始颜色，Colour Seed 只改变叶片和树皮颜色。Distant 使用简化几何，适合远景。脚本中可用 `preload("res://addons/procedural_trees/tree_generator.gd").new().build(0,460,212)` 生成山松网格。

## ProceduralForest

Area Size 控制局部 XZ 矩形，Density 为每 100 平方米的采样次数，最多尝试 10000 次。Min Spacing 按平面距离过滤树位。启用 Snap To Ground 后，插件沿世界竖直方向在上下各 64 米内检测 Ground Mask 指定的碰撞层，跳过没有地面或坡度超过 Max Slope 的位置。建议地形使用独立碰撞层，保持森林节点直立且缩放为 1。修改外部地形后点击 Replant 重算。

## TreeLine

按 Path3D 曲线的高度排列树木。Spacing 为间距，Setback 为侧向偏移，Jitter 为沿路径扰动的间距比例。Side 可选双侧、左侧、右侧或中线，左右按曲线前进方向区分。Setback 为零时只种一排。按实际地面编辑曲线高度。每侧最多生成 5000 棵。

## 批量布置

森林和树列的 Weights 四项按 X 山松、Y 枯槐、Z 垂柳、W 银杏设置相对权重，全零清空。两个节点均使用 MultiMesh，每个树种最多复用 6 种网格。重新生成只替换自身的内部绘制节点。插件不自动创建碰撞体，可在重新生成后读取 tree_positions 取得树根局部坐标。树列和森林的调色种子独立于位置和几何。
