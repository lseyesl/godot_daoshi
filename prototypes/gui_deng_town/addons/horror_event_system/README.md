# Horror Event System 1.1

复制本目录到 Godot 4.7.2 工程 addons，启用后可添加 HorrorEvent 节点，也可直接 preload("res://addons/horror_event_system/event.gd").new()。不需要 Autoload 或其他插件。

每个事件使用一个节点。宿主每物理帧调用 advance(dt, allowed, visual, speed, grounded, step, rear_visible, front_visible)。dt 为秒，speed 为水平速度绝对值，step 是单帧真实落脚脉冲。allowed 由区域、记忆和抢占决定，visual 允许第二段目击。可见性可用 sight.gd 的 visible(camera, base, mask, exclude, height, radius)，在物理帧中用角色脚底位置和遮挡层查询。四层各三个采样点，任一点可见即保守延迟显形。透明物体和无碰撞网格需由宿主选择合适遮挡层。

监听 cue。extra、near 是两次停步的声音，rear、front 是视线外放置，noticed、confronted 表示观察持续足够久，vanish 是来路消失。finished(bool) 表示完成并请求清理。cancelled 要立即撤场。interrupt() 带冷却，reset() 只清状态，读档或场景销毁时宿主应自行清理表现。完成去重与角色、声音资产由宿主处理。只看声音可传 visual=false。未目击超时可重试，持续看见时不会强行换位。

运行 godot --headless --script addons/horror_event_system/check.gd 验证参数、保存重开、抢占、视锥、墙体和两次显形。运行调试构建以启用断言。

## 随机编排

同一插件的 director.gd 可单独 preload，无需新建编辑器节点。适合可错过的气氛事件。必看情节、任务与存读档继续由宿主的剧情系统管理。

```gdscript
var director = preload("res://addons/horror_event_system/director.gd").new()
func _ready():
    director.cue.connect(func(action): print(action))
    director.ended.connect(func(id,completed): print(id,completed))
func enter(lot:int,night:bool,danger:bool):
    director.offer(lot,night,danger,{"echo":[[.5,"steps"],[.2,"stop","still",4.]]})
func _physics_process(dt):
    director.advance(dt,false,{"still":true})
```

每次进入只调用一次 offer，先由宿主过滤不适合当前场地的时间轴。命中时从候选等权抽取一项并记住房号。每一步写作 [距上个动作的最短秒数, 动作名]，或追加 [条件名, 从上个动作算起的超时秒数]。超时、中断和 stop() 都发出 ended(id,false)，尾步正常播放后发出 ended(id,true)。宿主负责清理借用的对象。每帧至多一个动作，卡帧时不追赶连播。未播放也要推进冷却。每次换轮 reset()，读档传入已触发房号字典，不恢复演出中间状态。用 rng.seed 复现选取。

## 归灯镇适配

- scripts/runtime/house_events.gd 筛选地点、接收动作与清理。house_tracks.gd 配置六条相对时间轴。town_horror_audio.gd 统一驱动，与散点音效共用一条空间声道。关闭 guideng/horror_events/enabled 后重进可保留基础声景。关闭 guideng/audio_horror/enabled 会同时停用本模块。
- 仅在正式镇和连续剧情的自由探索中使用。客栈、第四间客房、庙殿、纸铺和剧情保护户不参与。普通住宅过门槛检查一次。夜间有宴席的指定住宅在门外检查，推门即静音。未命中不会在门槛重复掷骰。白天只允许额外脚步。
- 可触发机会白天 4%、夜间 20%，只剩一火加 5 个百分点。零火、对白、读线索、借火和剧情占用时让行。每轮每户最多一次，命中房号随 run 保存，结束后全局冷却 90～180 秒。读档重置计时。
- 门扇使用住宅原碰撞。关门须等身体、头显和已追踪手柄退出扫掠区，玩家可主动推门。窗口、临时灯灭和碗筷均在结束或打断后撤销，不写任务进度。VR 声源再降低 3 dB，不修改视角与移动。
- 在工程目录运行 godot --headless --script tests/environment/horror_events.gd。主镇专项使用 godot --headless --fixed-fps 60 --script tests/environment/town_house_events.gd -- --xr-sim。手柄实走使用 tests/environment/house_walk.gd。模拟无法检验真实头显的空间听感与舒适度。
