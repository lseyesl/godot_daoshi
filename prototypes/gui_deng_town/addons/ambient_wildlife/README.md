# Ambient Wildlife 1.6 环境生物

适用 Godot 4.7.2 Compatibility。独立安装时将 addons/ambient_wildlife 原样复制进工程，等待导入，在项目设置的插件页启用 Ambient Wildlife。所有造型为程序网格，内含三条由 Stable Audio 3 Small SFX 生成的音效。无需外部模型、导航网格、物理碰撞或归灯镇脚本。

## 查看效果

直接运行 demo.tscn。左右键换物种，空格重播靠近动作，A 和 D 转动机位。演示为了观察动作强制展示各个物种，摄影机跟随主体。执行检查和复拍需要图形窗口和已导入的资源。

```bash
godot --audio-driver Dummy --script addons/ambient_wildlife/check.gd
godot --audio-driver Dummy --resolution 640x400 --script addons/ambient_wildlife/render.gd -- "${TMPDIR:-$PWD}"/animals movie
```

## 布置栖点

新建 WildlifeHabitat，节点原点贴地或置于灯芯、水面、空中。局部 +Z 向前，Y 向上，单位米。勾选 preview 在编辑器查看，用 Rebuild 重建。生成内容为内部节点，手工子节点保留。

- species 选择物种。count 控制数量，黑猫每点一只。seed_value 保持布局和动作相位可复现。radius 为散布半径，size_factor 控制个体尺度。
- route 是局部运动向量。给鼠、蛇、猫、蛙布置通畅路线，鸟群需要上方和侧面净空。鱼围绕原点往返。1.3 在物理帧采样地面，布置时仍需检查起点和终点。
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

## 1.2 设色与自主活动

- 近景使用原创 SVG 笔触和背腹顶点色叠染。fur 是短毫，plume 是羽片，scales 是鱼鳞，fleck 是湿斑。网格生成时投影 UV，猫的蒙皮合并时保留静态 UV。ink_strength 默认为 0.9，设为 0 并重建可还原原始顶点色。萤火虫光腹、蛛丝和远景保持原材质。改 SVG 后应保留 mipmaps。
- foraging 允许灰鼠、黑猫、乌鸦、麻雀和游鱼自主寻找食点。food_points 为局部坐标数组，留空时按种子在出生点附近布点。食点属于本栖息地，无可见道具，不修改玩家物品。每点只允许一个个体占用。进食约 1 秒，恢复 5 至 9 秒。受惊、异常、引路与休息优先。showcase 用于看原始动作，跳过自主运动。
- separation 默认 1，控制栖点内部个体间距，0 关闭。丝上蜘蛛保持原有垂挂约束。其他动物按躯干中心和物种半径进行局部避让，不模拟翅尖、尾巴和四肢碰撞。
- obstacle_mask 选择障碍物碰撞层，默认第 1 层，0 关闭。自动模式使用物理帧。手动模式请在 _physics_process 中调用 advance，非物理帧不会查询物理空间。前向球形扫掠遇阻时先测试小角度，短暂维持绕行方向。无可用方向就停下，觅食超时后释放目标。
- 平坦地面和水面上使用与栖点同高的食点。检查初始点不在碰撞体内，墙体要有碰撞。该方法不能保证穿越迷宫、台阶或窄巷，不处理仅有网格的障碍。1.3 可启用跨栖点避让。15 米外仍按简模逻辑更新。

示例中两处食点随栖点一起移动。

```gdscript
flock.food_points = PackedVector3Array([Vector3(-0.7, 0, 0.4), Vector3(0.6, 0, 0.8)])
flock.separation = 1.0
flock.obstacle_mask = 1
flock.rebuild()
```

额外回归和复拍命令如下。木箱试验为 3 只灰鼠、3 个食点，独立验证 600 个物理步，带输出路径时每两个模拟步输出一帧，按 30 fps 编码。

```bash
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/forage_check.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/field_trial.gd
godot --audio-driver Dummy --resolution 640x400 --fixed-fps 60 --script addons/ambient_wildlife/field_trial.gd -- "${TMPDIR:-$PWD}"/forage
```

## 1.3 地面、邻居与肢体接触

保持原有场景和 advance(delta, observer) 接口。三个开关默认启用。插件不创建全图导航网格，也不写回地图。

|检查器属性|行为和适用范围|
|---|---|
|terrain_navigation|黑猫、灰鼠和落地觅食的鸟类检查脚下支撑、台阶和净空。直行受阻时用局部四邻域 A*。每个个体每次更新最多扩展 8 个节点，一次搜索上限 384 个节点。未找到通路时等待并重试。|
|step_height|单次高度变化上限，默认 0.125 米。|
|slope_degrees|支撑面法线允许的最大坡度，默认 39 度。|
|cross_habitat|同一 World3D、近景、可见且启用避让的栖点通过 wildlife_neighbors 组交换位置。按实际变换换算半径，预留错身距离并限制单步位移。separation 为零时关闭。|
|limb_contacts|猫爪根据地面采样修正两段腿骨，鼠爪和鸟脚修正落点。猫鼠尾部、鸟翼、蝙蝠翼、蜻蜓翼和蛙后腿按近似扫掠结果调整姿势。|

手动驱动时在物理帧调用 advance。障碍物和地面需有 obstacle_mask 对应的物理碰撞，栖点应直立且等比缩放。没有可识别起始地面时保留 1.2 局部转向。食点应设置在可达的真实地面高度。水中、空中和悬丝动物不使用地面 A*。该实现不会解算完整蒙皮碰撞、刚体反作用力或跨楼层全局路线，复杂窄缝、移动障碍与极端姿态仍可能导致重叠。

从工程目录运行以下命令检查绕墙、台阶、坡度、悬崖、不同朝向的两个栖点和肢体探测。

```bash
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/navigation_check.gd
```

## 1.4 有退路的栖点

对乌鸦、麻雀、灰鼠和普通猫，可开启 `cautious`。默认关闭，演示、剧情行为 `behavior` 和外部反应 `respond` 优先。用 `alert_radius` 设惊逃距离，用局部向量 `route` 提示退路。鸟类要检查整段弧线的净空，鼠和猫要检查两端地高及可走路径。

- `FORAGE → WATCH → FLEE → SHELTER → RETURN` 使用现有 `advance`、觅食和避障。观察者在警戒边缘来回走时留有缓冲。人留在原地时动物在第二落点等待，人离开后才返回。中途再受惊会折返。
- 宿主可在确定声音实际发生、距离和遮挡允许时调用 `startle()`。插件不依赖特定游戏的音频或剧情。轮回、场景重置时调用 `reset_activity()`，有特殊行为时按原流程设置 `respond`。

## 1.5 物种反应

12 种动物可共用上述状态机。启用 `cautious` 后，`INSTINCTS` 每行依次给出建议惊逃距离（米）、逃离耗时、安全等待时间和返回完成时的动画时间（秒）。宿主可把第一项赋给 `alert_radius` 或按地点调整。观察位置传入人物脚底，悬丝和飞虫按头部高度判断，蝙蝠对下方经过的玩家也有反应。安全等待从离开警戒距离外 1.7 米开始，中途接近会重新计时。

|物种|行为与摆放|
|---|---|
|蛙|先停鸣，依次跳水并留在水中。用 route 指向水面下，验收起跳、落点与返回净空。水波由宿主触发。|
|鱼|巡游、觅食时露背，靠近时散开下潜。把原点设在水面下数厘米，避开桥墩。|
|蜻蜓、蝙蝠|蜻蜓悬停后短冲，受惊升高。蝙蝠俯冲捕食，有人从下方经过就拉升转向。留出飞行空间。|
|蛇|路边巡游，警戒时抬头，沿 route 滑到路边。检查身体贴地，退路应远离人行路线。|
|蜘蛛|挂点固定在梁底，接近时沿丝上收，安全后再垂落。|
|灯蛾、萤火虫|灯蛾围灯、散开和回拢，宿主要同步灯位和 lit。萤火虫遇人压低飞行高度、减弱光斑，退开后重新闪烁。光斑尺寸独立于身体比例。|

本地活动不会写剧情或存档。宿主只在有实际听觉反应的物种上调用 `startle()`。主镇在 `scripts/runtime/town_wildlife.gd` 设置物种、铃声范围和水波，在 `wildlife_events.gd` 保留异常优先级。

## 1.6 受惊后的去向

- 开启 `cautious` 时，鸟群根据观察者的行进速度提前起飞，按每只鸟当前的位置向两边散开。`route` 的横向分量提示优先侧，长度影响飞行距离。地面射线和两段净空检测仅在物理帧、启用障碍层时生效。若没有合适的落点，原地起落并保留近身避让。仍需为窄巷预留净空，沿双向路线复测。
- 停下觅食时原地警戒。藏身后同时检查原栖点和当前个体位置。追近鸟群、鼠、普通猫或蛇时，从当前位置再次避让。水生动物保留水下退路。离开后恢复觅食，重置时清除临时目标。剧情反应、引路猫及演示保持独立。
- 扑翼声随领头个体移动。`call_at(id, at, stream, pitch, db)` 接收局部位置和可选音频，沿用栖点的单个空间声源、静默和占用检查。主镇的碎步、草声和入水音效由宿主传入，不依赖外部插件。
- `godot --headless --fixed-fps 60 --script addons/ambient_wildlife/refuge_check.gd` 在无障碍样板里故意把退路对准来人，测试前、后、侧向步行与奔跑及五种动物的二次避让。正式场景还需核对侧向落地、剧情让位与声音方位。
