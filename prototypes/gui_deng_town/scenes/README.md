# 归灯镇场景索引

路径相对本目录。先用 Godot 4.7.2 在工程目录运行 `godot --headless --import`，再运行 `godot --headless --script tests/validation/scene_layout.gd` 检查全部场景。

## 运行与编辑

- F5 进入 [正式菜单](systems/game.tscn)，F6 可独立运行 [main.tscn](main.tscn)。[住一宿](one_night.tscn)和[红线](red_thread.tscn)继承主场景，分别用 F6 运行。三个入口保持稳定。
- 新篇章按[单元场景规范](episodes/README.md)放入 `episodes/<篇名>/`。镇区地图在 [world/town](world/town/)，寺院在 [world/temple](world/temple/)。
- 主场景挂载 [客栈街区](world/town/inn_quarter.tscn)、[旧寺山路](world/temple/temple_hillside.tscn)和[亡魂](systems/town_apparitions.tscn)。山路挂载[旧寺](world/temple/ruined_temple.tscn)和[时钟](systems/town_clock.tscn)。运行时街屋另见 [old_streets.gd](../scripts/world/old_streets.gd)。
- [河桥风格样板](previews/bridge_study.tscn)和[四树样板](previews/tree_masters.tscn)可用 F6 单独运行。地形研究场景依赖 Terrain3D，未安装时分类测试只检查该预览文件的存在性。
- 单独查看[旧寺预览](previews/ruined_temple_preview.tscn)、[地形研究](previews/terrain_study.tscn)和[程序化单树](previews/procedural_tree.tscn)。旧寺预览与主镇共享庭院资源，编辑共享资源会影响游戏。
- [完整建筑](buildings/)可独立实例化。[室内](interiors/)含房间与住户配置。[通用组件](parts/)和[寺院组件](temple_parts/)按模块复用。

## 重建边界

在独立副本从工程目录运行。下列工具会覆盖对应输出。保留手工摆放时，先比较差异，再选取需要的改动。日常运行无需重建。

| 离线命令 | 写入范围 |
|---|---|
| `godot --headless --script scripts/assemble.gd` | [原始模块地图](world/town/town.tscn)和镇区配方对应的通用组件 |
| `godot --headless --script scripts/assemble_east_bank.gd` | [东岸](world/town/east_bank.tscn)、东岸组件与建筑 |
| `godot --headless --script scripts/assemble_ruined_temple.gd` | [旧寺庭院](world/temple/ruined_temple.tscn)和寺院组件 |
| `godot --headless --script scripts/assemble_night_quarter.gd` | [夜街](world/town/town_night_quarter.tscn)与对应建筑，依赖已有镇区和寺院组件 |
| `python3 tools/sync_terraces.py` | 从原始模块地图筛选[客栈街区](world/town/inn_quarter.tscn)，同时重写 terrain/plan.gd，需保留仓库 docs/level 输入 |

长期改动优先修改配方或组装逻辑，手摆实例可放在上层场景。改模块时保持 module_id 和住户资产 ID 稳定。入口、山路、时钟、亡魂和预览由编辑器维护。

## 组件分类与兼容

[梁柱墙体](parts/structure/) · [屋瓦山墙](parts/roofing/) · [门窗](parts/joinery/) · [地面道路](parts/roads/) · [桥梁河岸](parts/bridges/) · [道具陈设](parts/props/) · [植被](parts/vegetation/)

静态引用直接使用分类后的场景路径。配方、运行时按名称加载和住户目录共用 [modules.gd](parts/modules.gd)。新增配方组件时用唯一文件名登记分类，运行 `godot --headless --script tests/resident_catalog.gd` 核对物件索引。旧资产 ID 仍为 `parts/ledger` 等，原门窗保留 `parts/joinery/door` 和 `parts/joinery/window`。外部工具若拼接旧文件路径，改用 `preload("res://scenes/parts/modules.gd").path(key)`。

[导演拍摄入口](systems/director.tscn) 用 F6 独立运行，详见 [拍摄说明](../addons/director_system/README.md)。

桌面菜单载入 [同镇行程](systems/campaign.tscn)。独立入口沿用各自的剧情与档案。正式场景用 View 翻阅，Y 回应。分别向 tests/runtime/story_walk.gd、tests/story/umbrella_walk.gd、tests/story/red_walk.gd 追加 `-- campaign` 检查合并流程。红线测试从药铺起步。
