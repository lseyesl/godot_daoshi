# Story Runtime

Godot 4.7。复制整个目录，在项目设置启用插件。脚本可直接 preload，无 Autoload 依赖。插件不载入游戏资源。

- 给现有 Node3D 加 anchor_id 元数据，或使用 StoryAnchor3D。每个场景新建 anchors.gd 实例，调用 scan(root) 和 require(ids)，检查 errors。point、frame 读取世界坐标或变换，route 读取 Path3D。相同 ID 只允许出现一次。
- state.gd 提供 temporary、run、memory、permanent。reset_cycle 清除前两类并增加轮数。save_game/load_game 保存有版本的纯数据快照，不保存临时演出、节点或资源。旧版本拒绝加载，调用方负责迁移和还原场景。默认游戏不自动写档。

## 任务和线索

quest.gd 是 Resource。items 的每个稳定 ID 对应 name、note、sound。required_items 是必需 ID 集合，其余物品可选。goals 按日志优先级排列，用 id、needs、text 表示目标、前置事实和提示。optional_goals 允许跳过对应前置，同时保留日志引导。进度由游戏层传入，资源不写入运行状态。先运行 issues()，再使用 can_start、objective 和 tally。

## 交互、身份和道具

Interaction.offer 收集已通过距离和遮挡检测的候选。优先级高者获选，同级按距离和 ID 选择。交互前重新取候选。bind 只补缺失的 InputMap 动作，不覆盖自定义绑定。actors.register 以 actor_id 元数据注册，并拒绝重复。prop.bind 按 socket_id 注册子节点，在实例上复制发光材质。动态根节点设置 story_dynamic=true，合批前调用 Prop.dynamic。

## 演出

sequence.gd 的 start 接收按秒排序的 at/event 数组。advance 依序返回当帧跨越的所有事件，每项只发一次。paused 暂停，cancel 中断后由调用者释放道具和光照。presentation.gd 按 ID 和分支查询文本和声音，缺音时 play 返回 false。captions.gd 按所有者和优先级显示字幕，清除上层后恢复下层。编辑共享资源前使用 duplicate(true)。

## 空间区域与恢复点

region.gd 以 Node3D 和局部 AABB 构建。contains 查询世界点，follow 绑定声光节点，bind_grade 更新调色中心和包围范围。锚点移动后调用 refresh。旋转调色区使用世界轴对齐外包框。
checkpoints.gd 记录稳定地面位置及阶段 ID。封路区域写入 exclusions。recover 跳过旧阶段、禁区和探测失败的位置，再验证入口。无候选返回 Vector3.INF。clear_at 检查地面坡度和角色形状净空。
