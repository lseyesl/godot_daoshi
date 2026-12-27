# 验收记录 · 旧版第314次提交

[审查结论与待办](audit.md) · [执行规范](../standards/README.md) · [逐户数据](homes.csv)

Godot 4.7.2 stable Linux，使用已有导入缓存和本地 Terrain3D 1.1.0。工作区未改游戏资产与逻辑。以下为有界抽样，不覆盖全部测试文件、连续真人游玩或所有设备。表内“通过”只代表该脚本断言与退出状态。警告、首次异常和重试分别记录。

## 本轮运行的 35 个专项入口

从 prototypes/gui_deng_town 执行，替换下方脚本路径。XR 启动项额外传入 `-- --xr-sim`。一次运行一个脚本以减少相互干扰。初次批量审查有多个独立进程并发，不用这些运行做耗时排名。

```sh
godot --headless --fixed-fps 60 --script tests/story/xr_boot.gd -- --xr-sim
godot --headless --fixed-fps 60 --script tests/validation/scene_layout.gd
godot --headless --fixed-fps 60 --script tests/interiors.gd
godot --headless --fixed-fps 60 --script ../../scripts/godot/audit_homes.gd
```

最后一条为额外的[逐户采样](../../scripts/godot/audit_homes.gd)。取以 HOME, 开头的行并去掉该前缀即可复建 CSV。逐户加载室内读取实际布局、外壳米数、阁楼、家境档和物证，无存档写入。剧情铺面单列，原版表示保留专用室内。采样使用临时移动定位，不算通行实走。

|脚本|首轮|验证摘要|
|---|---|---|
|[addons/npc_behavior/check.gd](../../prototypes/gui_deng_town/addons/npc_behavior/check.gd)|通过|PASS independent schedules, reopen, yielding, gate, pause, replan, gestures, rest and invalid config|
|[examples/townsfolk/check_motion.gd](../../prototypes/gui_deng_town/examples/townsfolk/check_motion.gd)|通过|PASS 6 residents, 42 loops, speech and blink|
|[tests/art_review.gd](../../prototypes/gui_deng_town/tests/art_review.gd)|通过|PASS saved scene, ground/seam/overlap, repeat, partial, camera, blank, image and budget checks|
|[tests/character_standalone.gd](../../prototypes/gui_deng_town/tests/character_standalone.gd)|通过|PASS standalone BoneMap, missing animation fallback, save/reopen and rebuild|
|[tests/day_night_v2.gd](../../prototypes/gui_deng_town/tests/day_night_v2.gd)|通过|Sky v2 failures 0|
|[tests/environment/audio_horror.gd](../../prototypes/gui_deng_town/tests/environment/audio_horror.gd)|通过|PASS spatial, wall, look, cooldown, priority, reset and bus cleanup|
|[tests/environment/town_wildlife.gd](../../prototypes/gui_deng_town/tests/environment/town_wildlife.gd)|通过|Town wildlife failures 0|
|[tests/environment_influence.gd](../../prototypes/gui_deng_town/tests/environment_influence.gd)|通过|PASS field binding, profiles, shelter, rain, vegetation, isolation, layout updates and reload|
|[tests/episodes.gd](../../prototypes/gui_deng_town/tests/episodes.gd)|通过|Episode editor, early visit, day/night, manifestation, save/load, ending, cycle and catalog entry: errors 0|
|[tests/interiors.gd](../../prototypes/gui_deng_town/tests/interiors.gd)|失败|退出 134，首次进程在 3 号户后发生线程错误和信号 11|
|[tests/local_fog.gd](../../prototypes/gui_deng_town/tests/local_fog.gd)|通过|Local fog failures 0|
|[tests/material_library.gd](../../prototypes/gui_deng_town/tests/material_library.gd)|通过|Material Library presets / mesh / preview failures 0|
|[tests/materials/art_style.gd](../../prototypes/gui_deng_town/tests/materials/art_style.gd)|通过|art style OK|
|[tests/materials/material_library_integration.gd](../../prototypes/gui_deng_town/tests/materials/material_library_integration.gd)|通过|Material Library integration 20 rebuilds / weather / reopen failures 0|
|[tests/procedural_kit.gd](../../prototypes/gui_deng_town/tests/procedural_kit.gd)|通过|PASS building, roof, curve editing, collision, scatter, packed reload|
|[tests/resident_catalog.gd](../../prototypes/gui_deng_town/tests/resident_catalog.gd)|通过|Catalog entries 206 errors 0|
|[tests/river_water.gd](../../prototypes/gui_deng_town/tests/river_water.gd)|通过|PASS channel, width profile, material isolation, pause, reverse and ripple|
|[tests/runtime/town_score.gd](../../prototypes/gui_deng_town/tests/runtime/town_score.gd)|通过，有警告|PASS 238 unique audio streams, menu, cue priority, pursuit loop, pause and exit|
|[tests/story/director_studio.gd](../../prototypes/gui_deng_town/tests/story/director_studio.gd)|通过|Director failures 0|
|[tests/story/discovery_audio.gd](../../prototypes/gui_deng_town/tests/story/discovery_audio.gd)|通过|Discovery errors 0|
|[tests/story/innkeeper_face.gd](../../prototypes/gui_deng_town/tests/story/innkeeper_face.gd)|通过|Keeper failures 0|
|[tests/story/ritual_gesture.gd](../../prototypes/gui_deng_town/tests/story/ritual_gesture.gd)|通过|Gestures failures 0 max nib error 0.00000113913507|
|[tests/story/spirit_faces.gd](../../prototypes/gui_deng_town/tests/story/spirit_faces.gd)|通过|Spirit face failures 0|
|[tests/story/survival.gd](../../prototypes/gui_deng_town/tests/story/survival.gd)|通过，有警告|PASS survival feedback|
|[tests/story/taoist_pad.gd](../../prototypes/gui_deng_town/tests/story/taoist_pad.gd)|通过|Gamepad failures 0|
|[tests/story/view_modes.gd](../../prototypes/gui_deng_town/tests/story/view_modes.gd)|通过|PASS switch, eye, chapter and director isolation|
|[tests/story/xr_boot.gd](../../prototypes/gui_deng_town/tests/story/xr_boot.gd)|通过|模拟主镇、手记固定与拖动、射线与抓取|
|[tests/story/xr_comfort.gd](../../prototypes/gui_deng_town/tests/story/xr_comfort.gd)|通过|PASS open path, thin wall, drop|
|[tests/story/xr_inputs.gd](../../prototypes/gui_deng_town/tests/story/xr_inputs.gd)|通过|PASS trigger, grip, face buttons, reconnect neutral, locomotion|
|[tests/story/xr_tools.gd](../../prototypes/gui_deng_town/tests/story/xr_tools.gd)|通过|PASS XR Tools lab|
|[tests/street_fit.gd](../../prototypes/gui_deng_town/tests/street_fit.gd)|通过，有警告|Street fit failures 0|
|[tests/tree_generator.gd](../../prototypes/gui_deng_town/tests/tree_generator.gd)|通过|PASS four species, colour independence, repeatability, editable preview|
|[tests/validation/scene_layout.gd](../../prototypes/gui_deng_town/tests/validation/scene_layout.gd)|失败|退出 1，159 个场景中两个样板未分类|
|[tests/vegetation/town_tree_lod.gd](../../prototypes/gui_deng_town/tests/vegetation/town_tree_lod.gd)|通过，有警告|四级、风动、松树笔尖、11 棵街树净空与禁用分支|
|[tests/waterfall.gd](../../prototypes/gui_deng_town/tests/waterfall.gd)|通过|PASS waterfall geometry, placed rock contacts, effects, rain, rebuild and scene round trip|

## 复测和静态核验

- 首轮 33 项通过，其中 4 项出现退出警告。2 项未通过。场景分类确定失败。室内首轮失败，随后原命令重试退出 0，走完 47 户，覆盖 92 条调查文字、12 组物件，入口采样中最多同时驻留 9 个房间。重试期间另有短时户型采样进程。根因未确定，仍保留 H01。按各入口最后一次结果统计为 34 项通过、1 项失败。
- 文档检查覆盖 34 条组件记录、11 份正式 GLB，另用临时目录表把 Character System 版本改成 0.0.1，成功识别一项版本冲突。项目代码不使用该临时表。
- [本轮交付目录](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/audits/b211cb2)保留审查表、逐户结果和室内两次运行及场景分类的原始日志。

## 先前的回归证据

审查基线 旧版第314次提交 与前次交付 旧版第308次提交 的 Godot 工程目录 Git 树对象相同，均为 `a273f5b94bc42d56246890171f78add85a33f3b5`。旧历史清理后仅保留此次比对结果。该比对只涉及受控文件，不能保证缓存、外部插件和硬件相同。此前批次的部分测试在代码提交前执行，不能用树哈希证明每次进程的工作区完全相同。以下不计入本轮 35 项。

- [剧情套件](../../prototypes/gui_deng_town/tests/story_suite.sh)上次 23 项通过。覆盖独立加载、任务、序列、区域、存读、角色、桥头、探索、庭院、内钟、寺院、环境音、天气、美术、街路、山谷、主线、单夜与章节。主线及章节各完成两轮实走。复测用 `bash tests/story_suite.sh`。
- [六人回归与性能记录](../../art/characters/townsfolk/README.md)包含表情、整夜交谈及让行、步行返家、晨钟清场。84 组接地与动作混合检查通过，平地最大滑移 0.34 毫米，手杖独立统计。原五人接地也通过。分别执行 `examples/townsfolk/check.gd`、`examples/townsfolk/check_town.gd`、`tests/ground_contact.gd`，最后一项追加 `-- residents` 复测六人。
- 西巷相同镜头 640×360 软件渲染，隐藏与开启六人时分别为 928 和 941 次绘制，1,358,847 与 1,393,487 个图元。并非六人同时入镜。无画面平地六人同行，完整鞋底采样两轮物理帧间隔中位数 14.93、17.66 ms，精简后 3.76、5.22 ms。均不作为实机帧率。
- [既有 XR 验证](../design/xr-system-v2.md)记录无设备回退、模拟手柄和单目复拍。[技术美术记录](../art/guide/technical-art.md)第 27 节为历史场景复拍。未用历史样图替代本版本双眼验收。
- [现场角色对照](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/live-vs-v07)为统一身高和光照的独立静态 GLB 比较。v07 在 Godot 4.7.2 单独载入，不含主镇动作回归。另见[原始 v07 数据](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v07/models)与[候选验证脚本](../../scripts/blender/second/verify.gd)。

## 如何复核文档与模型

运行 `python3 scripts/check_project_docs.py`。脚本用标准库读取文档相对链接、插件目录、注册配置、版本和正式人物 GLB 的 JSON 区块，按角色路径输出三角面、图元分组、形态键名和内置动作数。对照当前审查表中的正式路径与面数，检查十人形态键名集合一致及市井动作配置。更换审查基线时同步更新脚本指向，勿改写旧实测结果。它不解析远程页面、执行蒙皮或验证挂点，不能代替 Godot 和 Blender 验收。失败时先核对资产路径、缺失插件和版本，再判断该更新文档还是修正应用。资产名及配置格式变化需同步维护读取逻辑。

## 道路生成与树木分档复测

Godot 4.7.2 无头模式。以 Terrain3D 同一地形反复生成 20 条道路，只计中心线与铺面生成，两个版本交错各 9 轮，中位耗时由 368.26 ms 降至 173.28 ms。18 次路面与路基网格数组哈希一致。每条路只缓存当次采样的网格四角，高度仍按点插值，备用地形走原连续采样。用 `tests/street_fit.gd` 检查地表、巷道和坡度，含负坐标与网格重用断言，两种地形均通过。

树木从当前档先判断是否越界，保持原切换距离与回差。用 `tests/vegetation/town_tree_lod.gd` 覆盖四级边界、跳档、往返、树冠净空和风动。另以 49 棵模拟树和 256 个镜头点对照，移动时每次判档中位耗时由 86.56 降至 84.56 微秒。收益小，云端并行运行有噪声。以上均为局部 CPU 开销，不能用于推算整帧或头显性能。
