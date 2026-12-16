# 归灯镇场景索引

路径相对本目录。先用 Godot 4.7.2 在工程目录运行 `godot --headless --import`，再运行 `godot --headless --script tests/validation/scene_layout.gd` 检查全部场景。

## 运行与编辑

- F5 运行 [main.tscn](main.tscn)。[住一宿](one_night.tscn)和[红线](red_thread.tscn)继承主场景，分别用 F6 运行。三个入口保持稳定。
- 主场景挂载 [客栈街区](inn_quarter.tscn)、[旧寺山路](temple_hillside.tscn)和[亡魂](town_apparitions.tscn)。山路挂载[旧寺](ruined_temple.tscn)和[时钟](town_clock.tscn)。运行时街屋另见 [old_streets.gd](../scripts/world/old_streets.gd)。
- 单独查看[旧寺预览](ruined_temple_preview.tscn)、[地形研究](terrain_study.tscn)和[程序化单树](procedural_tree.tscn)。旧寺预览与主镇共享庭院资源，编辑共享资源会影响游戏。
- [完整建筑](buildings/)可独立实例化。[室内](interiors/)含房间与住户配置。[通用组件](parts/)和[寺院组件](temple_parts/)按模块复用。

## 重建边界

在独立副本从工程目录运行。下列工具会覆盖对应输出。保留手工摆放时，先比较差异，再选取需要的改动。日常运行无需重建。

| 离线命令 | 写入范围 |
|---|---|
| `godot --headless --script scripts/assemble.gd` | [原始模块地图](town.tscn)和镇区配方对应的通用组件 |
| `godot --headless --script scripts/assemble_east_bank.gd` | [东岸](east_bank.tscn)、东岸组件与建筑 |
| `godot --headless --script scripts/assemble_ruined_temple.gd` | [旧寺庭院](ruined_temple.tscn)和寺院组件 |
| `godot --headless --script scripts/assemble_night_quarter.gd` | [夜街](town_night_quarter.tscn)与对应建筑，依赖已有镇区和寺院组件 |
| `python3 tools/sync_terraces.py` | 从原始模块地图筛选[客栈街区](inn_quarter.tscn)，同时重写 terrain/plan.gd，需保留仓库 docs/level 输入 |

长期改动优先修改配方或组装逻辑，手摆实例可放在上层场景。改模块时保持 module_id 和住户资产 ID 稳定。入口、山路、时钟、亡魂和预览由编辑器维护。
