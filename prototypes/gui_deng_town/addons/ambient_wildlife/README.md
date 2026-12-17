# Ambient Wildlife 1.1 环境生物

适用 Godot 4.7.2 Compatibility。独立安装时将 addons/ambient_wildlife 原样复制进工程，等待导入，在项目设置的插件页启用 Ambient Wildlife。所有造型为程序网格，内含三条合成音效。无需外部模型、导航网格、物理碰撞或归灯镇脚本。

## 查看效果

直接运行 demo.tscn。左右键换物种，空格重播靠近动作，A 和 D 转动机位。演示为了观察动作强制展示各个物种，摄影机跟随主体。执行检查和复拍需要图形窗口和已导入的资源。

```bash
godot --audio-driver Dummy --script addons/ambient_wildlife/check.gd
godot --audio-driver Dummy --resolution 640x400 --script addons/ambient_wildlife/render.gd -- /tmp/animals movie
```

## 布置栖点

新建 WildlifeHabitat，节点原点贴地或置于灯芯、水面、空中。局部 +Z 向前，Y 向上，单位米。勾选 preview 在编辑器查看，用 Rebuild 重建。生成内容为内部节点，手工子节点保留。

- species 选择物种。count 控制数量，黑猫每点一只。seed_value 保持布局和动作相位可复现。radius 为散布半径，size_factor 控制个体尺度。
- route 是局部运动向量。给鼠、蛇、猫、蛙布置通畅路线，鸟群需要上方和侧面净空。鱼围绕原点往返。插件不会扫描地形或做避障，台阶和斜坡要单独检查起点与终点。
- hour 为 24 小时时刻。06 至 18 时为白天。rain 为 0 到 1 的雨强，lit 表示附近灯火开启。麻雀和蜻蜓白天出没，雨强达到 0.62 隐藏。蛇白天出没，阈值 0.76。蝙蝠和萤火虫夜间出没，阈值 0.66。飞蛾夜间趋灯，阈值 0.83。灰鼠夜行。乌鸦、青蛙、鱼、蜘蛛、黑猫可全天出现。showcase 忽略时段和天气，仅供展示。
- automatic 默认开启，优先读取 listener 节点，否则跟随当前相机。alert_radius 为靠近惊扰距离。quiet 停止声音，call_sound 可替换默认鸟鸣、扑翼或蛙鸣。
- 15 米内完整动画，15 至 40 米降低刷新频率并隐藏细小昆虫、蜘蛛和蛇。40 至 100 米仅保留鸟与蝙蝠简模，100 米外隐藏。切换按栖点原点计算，远处不模拟完整骨骼。

## 自己驱动

```gdscript
extends Node3D
@export var player: Node3D
@onready var flock = $WildlifeHabitat

func _ready():
    flock.automatic = false
    flock.species = "crow"
    flock.count = 4
    flock.route = Vector3(1, 0, 2)
    flock.rebuild()

func _physics_process(delta):
    flock.hour = 16.0
    flock.rain = 0.2
    flock.advance(delta, player.global_position)
```

手动模式改变种类、数量或布局后调用 rebuild()。黑猫 behavior 为空时避让，可选 wait、guide、rest、rub。respond() 接受 watch、reverse、scatter、linger、freeze、stare，传空字符串清除。调用方负责安排开始和恢复。主镇的事件调度、虫声静默、灯光恢复、地面射线和前轮调查记录保留在游戏层，不属于独立包。异常可错过，不写入任务。

## 1.1 近景模型与动作

原有物种名、导出参数、手动驱动方法和距离分级保持兼容。中模仅用于近景，MultiMesh 的部件名属于插件内部实现。身体使用变截面造型和背腹顶点色，鸟羽、鳍、翅脉和爪趾使用独立几何。每只黑猫仍为 24 骨单表面网格。小型昆虫优先保证正常观察距离的轮廓，避免远处堆面。

灰鼠的四足按位移推进步态，头部会单独嗅探。蛙跳按预备、蹬伸、腾空和回收分段。蛇沿闭合路线摆动，身体各节按固定长度衔接。黑猫在避让前朝向观察者，转向后加速离开。萤火虫仅腹部明灭。各栖点动作通过种子和个体相位错开，调试时可固定 seed_value 重现。

放置时为蛇的弯道额外预留约 1.3 米空间，为灰鼠留出尾巴长度，鱼和蛙应检查水位。路线仍为程序轨迹，未做全场碰撞避障。check.gd 需要使用图形后端运行，每个物种额外模拟 540 步，检查三角面数、变换、动作和回程。
