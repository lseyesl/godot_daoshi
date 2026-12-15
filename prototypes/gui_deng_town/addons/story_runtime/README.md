# Story Runtime

Godot 4.7。复制整个目录，在项目设置启用插件。脚本可直接 preload，无 Autoload 依赖。插件不载入游戏资源。

- 给现有 Node3D 加 anchor_id 元数据，或使用 StoryAnchor3D。每个场景新建 anchors.gd 实例，调用 scan(root) 和 require(ids)，检查 errors。point、frame 读取世界坐标或变换，route 读取 Path3D。相同 ID 只允许出现一次。
- state.gd 提供 temporary、run、memory、permanent。reset_cycle 清除前两类并增加轮数。save_game/load_game 保存有版本的纯数据快照，不保存临时演出、节点或资源。旧版本拒绝加载，调用方负责迁移和还原场景。默认游戏不自动写档。
