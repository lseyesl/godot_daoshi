# NPC Behavior System 1.0

复制整个 `addons/npc_behavior` 到 Godot 4.7 工程。在项目设置启用插件可新建 NPCSchedule 资源。运行时直接预加载 behavior.gd，无需 Autoload、指定场景、角色插件或全局时钟。

## 最小用例

将以下脚本挂到 Node3D。角色从家步行到摊位，循环招手，次日三点回家。

```gdscript
extends Node3D
const Behavior = preload("res://addons/npc_behavior/behavior.gd")
var routes = Behavior.Routes.new()
var controller = Behavior.new(routes)
var state: Dictionary
var hour := 20.0

func _ready():
    var home = routes.add(global_position)
    var stall = routes.add(global_position + Vector3(4,0,0), home)
    var schedule = Behavior.Schedule.new()
    schedule.rollover = 6.0
    schedule.hours = PackedFloat64Array([6.0, 20.0, 27.0])
    schedule.stops = PackedStringArray(["home", "stall", "home"])
    var tasks = {"home":{"node":home},
        "stall":{"node":stall, "sequence":["wave"], "interval":3.0}}
    state = controller.create(schedule, tasks, 1.1)
    assert(not state.is_empty())
    controller.start(state, "home", rotation.y)

func _physics_process(delta):
    hour = fposmod(hour + delta / 10.0, 24.0)
    controller.advance(state, hour, delta)
    global_position = state.pos
    global_rotation.y = state.yaw
```

## 接入约定

- 多个角色可共享路网和控制器，每个角色各调用一次 create。时间表按一天的起点 rollover 递增，例中 03:00 写作 27。首次活动之前 at 返回空串。首项到来前由宿主决定何时 start，跨午夜无需重启。reset 停止调度。保存时持久化时段与活动配置，角色实例、路点编号和当前路径由宿主重建。
- 路网使用世界坐标和 AStar3D 双向边。用 connect_points(a,b,lane,on_ground) 设置分道和贴地，贴地边调用 project_floor，室内与台阶可保留手工高度。改道先走完当前路段。没有可用路线时停步等待重试。宿主提供可通行路点，不自动生成导航网格。
- advance 的后两个可选参数是单个障碍物世界位置和暂停标记。默认安全距离 0.68 米，继续靠近时停步面向障碍物，允许走远。该机制用于给玩家让路，不包含人群避障。交谈暂停时仍可面向玩家。allow_step(state,step) 返回 false 时等待通行，arrived(state) 在每个图节点抵达后调用。
- 活动的 node 必填。yaw 使用弧度，focus 是世界坐标。sequence 循环输出动作名，initial_wait、duration 和 interval 分别为首轮等待、单动作和轮间秒数。sit 指定坐姿动作，sitting 输出 0 到 1 的进度。速度以米每秒计算。宿主消费 pos、yaw、clip 与 sitting，按变化切换动作。插件不写骨骼、对话、任务或存档。
- 在仅含插件的空工程也可执行 `godot --headless --script addons/npc_behavior/check.gd`，覆盖资源保存重开、跨午夜、暂停、让行、通行回调、改道、动作序列和坐下。
