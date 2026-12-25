# 归灯镇 · 工程示例

在 Godot 4.7.2 中打开 [工程](../project.godot)。新检出请先按[地形说明](../terrain/README.md)安装 Terrain3D，再导入项目。**F5** 进入[正式菜单](../scenes/systems/game.tscn)，可单独打开[主镇](../scenes/main.tscn)用 F6 运行。**F6** 运行当前打开的场景。以下按操作目的选择入口。

要比较角色体型，打开[市井六人](townsfolk/gallery.tscn) 后按 F6。W 切换待机和步行，Tab 隐藏新增配件并统一材质，左右键看近景，1–7 切换表情。见[源文件、重建与复拍](../../../art/characters/townsfolk/README.md)。

要改客栈布局，打开[建筑样板](architecture/abandoned_inn.tscn)。要进客栈听雨，打开[客栈漫游](architecture/inn_walk.tscn)，按 F6，再按 **3** 切大雨，用 WASD 走进正门。

## 建筑 · architecture

| 场景 | 操作 | 观察重点 | 主要插件 |
|---|---|---|---|
| [灯影巷 · 昼夜漫游](architecture/lantern_lane.tscn) | 1～5 定位，N 阴天与深夜，F 冻结流雾与灯笼摆动，R 重置相位，单击捕获鼠标，WASD 行走，Esc 释放 | 从客栈绕影壁上石阶到祠堂，回望入口 | procedural_buildings、procedural_roofs、procedural_paths、procedural_trees、art_style、local_fog |
| [中模手绘院落](architecture/mid_court.tscn) | F6 后按 1 原版、2 中模、3 中模手绘，Tab 切换全景、檐口、铺地 | 相同光照下比较筒瓦、叠托、石板与落叶 | procedural_buildings、procedural_roofs、procedural_paths、procedural_rocks、procedural_scatter、procedural_trees、art_style |
| [木构立面对照](architecture/timber_study.tscn) | 1～5 房型、6～7 窗门、V 切换 2.4 与 2.5、空格切换基础立面、W 破败 | 同光照对比斗拱、门扇、格窗和残损 | procedural_buildings、procedural_roofs、art_style |
| [组合庭院](architecture/procedural_courtyard.tscn) | 编辑器选 House、Roof、Lane 或 Scatter 修改参数，F6 预览 | 重建后屋顶和屋身对齐，道路碰撞与散布避让 | procedural_buildings、procedural_roofs、procedural_paths、procedural_scatter |
| [双层客栈](architecture/abandoned_inn.tscn) | 编辑器调整 Inn、Street、Lane、Canal 和 Influence，切换 View | 街口衔接、台阶、水渠、遮雨和潮湿范围 | 上述四项及 environment_influence、environment_materials、river_water |
| [客栈漫游](architecture/inn_walk.tscn) | F6，WASD 移动，鼠标观察，Q 换肩，R 回街口，1/2/3 停雨、小雨、大雨，Esc 放开鼠标 | 实例化同一客栈，沿右墙上下楼，对比檐内外雨声和水渠雨纹 | 双层客栈依赖及 weather_system、character_system |

## 植被 · vegetation

四景共用 [tree_growth.gd](vegetation/tree_growth.gd)。F6 后空格切换环境约束，Tab 切换变体，D 查看生长调试，R 重建，W 切换风。共用 procedural_trees 和 vegetation_wind。

| 场景 | 操作与观察重点 |
|---|---|
| [院墙树](vegetation/tree_courtyard.tscn) | 空格对照枝条是否避开墙和屋檐 |
| [水岸树](vegetation/tree_bank.tscn) | Tab 切换水源位置与强度，比较枝冠偏向。另用 environment_influence |
| [崖壁树](vegetation/tree_cliff.tscn) | Tab 切换坡面条件，D 检查贴根和向上生长方向 |
| [行道树](vegetation/tree_avenue.tscn) | 空格切换道路避让，检查通行空间，Tab 比较方向约束 |

## 材质 · materials

- [东方手绘志怪](materials/painted.tscn) — F6 后按 1 看入口、2 看夜间客栈、3 看老槐树。空格切换原版与手绘样板。手绘模式按 W 对照干湿石板，重新选择机位恢复默认湿度。使用 one_night 的临时实例，重载机位需要等场景初始化。
- [镇口牌楼四版](materials/gate_study.tscn) — F6 后用 1～4 切换现有手绘、结构、材质、环境。机位与时刻固定。复拍和测试见[对照记录](../../../docs/art/gate-study.md)。
- [材质图鉴](materials/material_gallery.tscn) — F6 并排查看八种预设的色调、纹理和编号。入口直接实例化 material_library 的插件内图鉴。
- [双院雨区](materials/material_courtyard.tscn) — F6，R 切西院雨势，A 切老化，M 切影响图，N 切昼夜。用东院对照交界处湿润和遮雨。依赖 material_library、weather_system、environment_influence、procedural_buildings、procedural_paths、procedural_roofs 和 procedural_trees。

## 环境 · environment

- [河谷昼夜](environment/day_night/day_night.tscn) — F6，1–4 换时段，R 切雨，H 对照程序天空和 HDRI，F 冻结相位，T 停时，M 切月相，L 闪电，C 画质，空格变速。观察云层、天光和河面反射。依赖 day_night、weather_system、river_water、procedural_rocks。见 [HDR 来源](environment/day_night/sky_maps/SOURCES.md)。要比较遮雨声请用[客栈漫游](architecture/inn_walk.tscn)。
- [瀑布](environment/waterfall/waterfall.tscn) — F6，1/2/3 切雨量，空格切近景。观察水帘撞岩处和下方水面。依赖 procedural_waterfall、procedural_rocks、river_water、weather_system。

## 声音 · audio

[环境声漫游](audio/ambient_audio.tscn) — F6 自动循环 24 秒。左右键手动穿过街巷、客栈、河岸，Enter 切昼夜，Esc 恢复自动。看四路电平并听鸟鸣、夜虫、室内声与流水的交叉淡化。依赖 ambient_audio。

## 角色 · characters

[掌柜表情](innkeeper_face/stage.tscn) — F6，1～7 切换情绪，空格模拟说话，按住 Tab 对照原版。复用正式主镇模型和 24 通道控制器。四位角色的[头颈动态复拍](innkeeper_face/check_weld.gd)与[发际线漏底检查](innkeeper_face/check_hairline.gd)见[复测命令](../../../art/characters/innkeeper_face/README.md#颈部与交领)。

[角色试装](characters/character_swap.tscn) — F6，左右遍历五人，上下换动作，M 或手柄 Y 换动作库，左键拖动旋转。行走、跑动和跳跃时用空格暂停或继续。对照身高、骨架与动作适配。依赖 character_system 和工程角色配置。

## 验收 · validation

[技术美术样板](validation/art_review.tscn) — F6 可查看场景。art_validation 使用 Front 和 Side 两个机位检查四时段明暗、石块贴地和占地重叠。主工程底部面板默认拍主镇，打开样板不会自动切换拍摄目标。自动回归运行 `godot --headless --fixed-fps 60 --script tests/art_review.gd`。详见[工具说明](../addons/art_validation/README.md)。

要单独复拍样板，将下列代码保存到工程外的 `"${TMPDIR:-$PWD}"/art_sample.gd`，在有图形显示的工程根目录运行。脚本只在本次进程内切换目标，输出目录请使用新路径。

```gdscript
extends "res://addons/art_validation/capture.gd"
func run() -> void:
	ProjectSettings.set_setting("application/run/main_scene","res://examples/validation/art_review.tscn")
	await super.run()
```

```bash
godot --fixed-fps 60 --resolution 960x600 --script "${TMPDIR:-$PWD}"/art_sample.gd -- "${TMPDIR:-$PWD}"/review-base Front Side four-times review=
godot --fixed-fps 60 --resolution 960x600 --script "${TMPDIR:-$PWD}"/art_sample.gd -- "${TMPDIR:-$PWD}"/review-check Front Side four-times review="${TMPDIR:-$PWD}"/review-base
```

## 维护

每个示例按主要用途只收录一次，联动场景用链接互引。共享脚本与场景同类存放，有专属资源包或多组独立示例再增加子目录。新增或移动时同步更新本页、脚本、测试和复拍命令，保留 UID 与导入设置。插件自带示例由插件维护。正式游戏不得依赖本目录。
