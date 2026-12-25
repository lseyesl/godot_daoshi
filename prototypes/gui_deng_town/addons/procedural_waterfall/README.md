# Procedural Waterfall 1.0.0

在 Godot 4.7.2 工程中复制整个 addons/procedural_waterfall 目录，在项目设置里启用插件，添加 ProceduralWaterfall 节点。单独使用无需其他插件。编辑器显示水帘，运行后可选接入天气。

- 原点放在上游水面边缘中央，局部 +Z 指向下游，X 横跨河道。保持单位缩放，用 drop_height 和 reach 指定从瀑口到下游水面的落差与水平距离，单位为米。两端水面及岩体由场景提供。
- width 是瀑口宽度。streams 和 stream_seed 控制水帘分股数量、分布和初速度。mist 调节雾量，daylight 从 0 到 1 调节夜间至日间的水色。
- obstacles 指向静态三角网格 MeshInstance3D，路径相对于本节点。每股在宽度 20%、50%、80% 位置沿 28 段轨迹寻找首个命中点，最多产生一处撞岩喷溅。潭底喷溅独立保留。窄缝可能漏检，水流不会因碰撞改道。网格移动或替换、运行时原地编辑路径数组后调用 rebuild()。大量地形请仅传局部岩体。
- base_flow 是晴天水量。Weather System 1.1 的 waterfalls 数组可选填本节点，或直接调用 set_rain(雨势, 累计秒数)。雨势为 0～1，乘以 rain_gain 后加到基础量，最大为 1。通过水帘可见宽度、透光、泡沫及雾量表现涨水，不改变水位和碰撞位置。
- 配套示例 examples/environment/waterfall/waterfall.tscn 使用额外的岩石、河水和天气插件。按 1、2、3 或手柄 X、Y、B 切换晴天、小雨、暴雨，空格或手柄 A 切换近景。天气音轨默认关闭。
