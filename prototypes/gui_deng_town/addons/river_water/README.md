# River Water 1.4 · 程序化河道

在 Godot 4.7.2 的 GL Compatibility 渲染器中验证。将整个 `addons/river_water` 放到项目根目录下，在「项目设置 → 插件」启用 River Water。添加 `RiverWater` 节点，使用 Path3D 工具拖动曲线。也可以直接给 Path3D 挂载 `river.gd`。未指定曲线时默认创建 12 米长的直河道。

## 铺设

1. 水平放置节点，保持单位缩放。沿下游方向添加控制点，尽量使用平滑弯道。路径给出水面中心线和高程。插件只生成水面，不开挖河床。
2. Width 设定全宽，Width Profile 是沿路径归一化距离的宽度倍率曲线。岸边留少量地形覆盖。弯道半径应大于半河宽，避免网格内侧折叠。
3. Follow Path 沿曲线法线拓宽。Fixed X 适合按 Z 轴逐行生成的地形。Spacing 控制纵向采样间距，Strips 控制横向细分。支流末端接在干流边缘，避免重叠。端点和两岸的顶点位移自动衰减。
4. 在相机可见范围内放置不透明的河床、岩石和岸上建筑，可看到深浅色、接触泡沫和倒影。Optical Depth 为深色过渡距离，单位米。Foam Width 设为 0 可关闭泡沫，Reflection 设为 0 跳过反射追踪。
5. Speed 单位为米／秒，沿曲线的正向为正。Amplitude 控制几何波幅，Frequency 改变水纹疏密。Daylight 接收 0 到 1 的昼夜亮度系数，需由游戏的时钟传入。

## 脚本调用

```gdscript
const Water = preload("res://addons/river_water/river.gd")
@onready var river: Water = $RiverWater

func on_ghost_appears(at: Vector3) -> void:
    river.state = 1
    river.ripple(at)  # 世界坐标，独立于流速

func on_ghost_leaves() -> void:
    river.state = 2   # 逆流，设回 0 恢复正向
```

每条河独立保存流动相位和最近一次冲击。静止会冻结水流，已经触发的涟漪仍会消散。倒影只采样屏幕内的不透明场景，远处及画面边缘逐渐淡出，透明鬼魂不在采样范围。水色通过相机深度和距岸距离估计。该插件不创建碰撞体，也不执行浮力、流体模拟或角色伤害判定。

## 汇流与性能

Mouth Center 使用世界坐标 X、Z，Mouth Radius 是半径（米）。在干流上设置支流入口的圆形区域，抑制横穿河口的假岸线，保留真实浅滩和岩石的接触泡沫。默认半径为 0，可指定一个汇流口。干支流仍需对齐水面高度。

反射按像素最多追踪 18 步，低配置可将 Reflection 设为 0。几何三角面数约为 `2 × Strips × ceil(路径长度 / Spacing)`。过密的顶点和快速变化的宽度曲线会增加编辑时重建的成本，动画本身不重建网格。

### 静态障碍物

水道可调用 `bake_obstacles(Rect2(0,0,20,40), [Vector3(10,10,0.7)], Vector2.DOWN)`。矩形使用世界 XZ 坐标，障碍物按 X、Z、半径（米）排列，末项是流向。烘焙适合近似平直、局部流向稳定的河段。改道、永久逆流或移动桥墩后须重新烘焙。

1.1.0 提供 scatter_outline(target)，按生成水面的两侧顶点输出目标局部 XZ 轮廓。同级散布节点可自动避让变宽河道。

1.2 为环境影响插件提供左右岸湿度源，河道两端截面不产生湿度。

1.3 的 set_rain(intensity, seconds) 在现有河面着色器上叠加近景雨纹，独立于角色入水涟漪、流速与泡沫。

### 可选的单灯水面倒影

在运行时设置 `river.lantern = Vector4(p.x,p.y,p.z,1.0)`。p 为水面上方灯光的世界坐标，第四分量为强度，默认 0。设置 `river.lantern = Vector4.ZERO` 可关闭。每条河单独控制。适用于两岸视线开阔的灯笼。按视线方向与波形估算断续的暖色反光，不计算遮挡，无法替代镜面反射。灯光移动或熄灭时由调用方同步更新。
