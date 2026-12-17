# Horror Event System 1.0

复制本目录到 Godot 4.7.2 工程 addons，启用后可添加 HorrorEvent 节点，也可直接 preload("res://addons/horror_event_system/event.gd").new()。不需要 Autoload 或其他插件。

每个事件使用一个节点。宿主每物理帧调用 advance(dt, allowed, visual, speed, grounded, step, rear_visible, front_visible)。dt 为秒，speed 为水平速度绝对值，step 是单帧真实落脚脉冲。allowed 由区域、记忆和抢占决定，visual 允许第二段目击。可见性可用 sight.gd 的 visible(camera, base, mask, exclude, height, radius)，在物理帧中用角色脚底位置和遮挡层查询。四层各三个采样点，任一点可见即保守延迟显形。透明物体和无碰撞网格需由宿主选择合适遮挡层。

监听 cue。extra、near 是两次停步的声音，rear、front 是视线外放置，noticed、confronted 表示观察持续足够久，vanish 是来路消失。finished(bool) 表示完成并请求清理。cancelled 要立即撤场。interrupt() 带冷却，reset() 只清状态，读档或场景销毁时宿主应自行清理表现。完成去重与角色、声音资产由宿主处理。只看声音可传 visual=false。未目击超时可重试，持续看见时不会强行换位。

运行 godot --headless --script addons/horror_event_system/check.gd 验证参数、保存重开、抢占、视锥、墙体和两次显形。运行调试构建以启用断言。
