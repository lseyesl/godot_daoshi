# 回归测试索引

- [游戏音频](runtime/town_score.gd) 用 `godot --headless --fixed-fps 60 --script tests/runtime/town_score.gd` 检查主菜单、245 个独立资源、夜檐风铃的昼夜切换与室内衰减、信物、声音避让、追逐循环和退场。
- [场景目录与离线重建边界](../scenes/README.md) · `godot --headless --script tests/validation/scene_layout.gd`

在 [Godot 工程根目录](../README.md) 运行。新检出先安装 [Terrain3D](../terrain/README.md)，再执行 `godot --headless --import`。用 Godot 4.7.2 按固定 60 FPS 运行，检查退出码及日志中的脚本错误。

## 常用入口
- [NPC Behavior System](../addons/npc_behavior/README.md) 独立验证用 `godot --headless --script addons/npc_behavior/check.gd`。只复制该插件到空工程也可运行。
- 六人动作与口型用 `godot --headless --script examples/townsfolk/check_motion.gd`。脚底与衣摆用 `godot --headless --fixed-fps 60 --script tests/ground_contact.gd -- residents`，去掉 `-- residents` 回归原有五人。六人同时步行时的 IK 开关对照用 `godot --headless --fixed-fps 60 --script examples/townsfolk/ground_bench.gd`，追加 `-- --full-sole` 可测完整鞋底采样。记录物理帧之间的墙钟时间，包含引擎调度，不能据此推算头显帧率。
- 主镇六位亡魂的调查条件、暮鼓显现、深夜执念、表情、手柄提示、字幕让位、跨区寻路、返家让行与晨钟隐去用 `godot --headless --fixed-fps 60 --script examples/townsfolk/check_town.gd`。图形复拍和同机位开销对比见[市井六人](../../../art/characters/townsfolk/README.md)。
- 船工、纸扎女匠与守殿人的 24 个形态键、眨眼、夜间显现和退场用 `godot --headless --fixed-fps 60 --script tests/story/spirit_faces.gd`。
- 掌柜夜间显现、借火、三组迎客对话与退场用 `godot --headless --fixed-fps 60 --script tests/story/innkeeper_face.gd`。图形复拍见[掌柜说明](../../../art/characters/innkeeper_face/README.md)。
- 道士随身铃、三种符式、阳火、存档与手柄输入使用 `tests/story/taoist.gd` 和 `tests/story/taoist_pad.gd`，模拟 XR 使用 `tests/story/xr_ritual.gd -- --xr-sim`。实际输入复拍见[操作说明](../../../docs/design/taoist-abilities-v1.md)。
- 归门记忆、住户木牌、账簿夹签和存档兼容使用 `godot --headless --fixed-fps 60 --script tests/story/return_memory.gd`。图形复拍用 `godot --resolution 1024x640 --script tests/story/return_memory.gd -- "${TMPDIR:-$PWD}"/return-views`。
- 探索声源与剧情让位用 `godot --headless --fixed-fps 60 --script tests/story/discovery_audio.gd`。
- 夜间异常与中断用 `godot --headless --fixed-fps 60 --script tests/story/house_anomalies.gd`，图形模式复拍用 `godot --resolution 768x480 --script tests/story/house_anomalies.gd -- "${TMPDIR:-$PWD}"/house-views`。
- 灯影巷五机位昼夜一致性、阴天光照、灯笼摆动与雾区复现、石阶上行与下行使用 `godot --headless --fixed-fps 60 --script tests/architecture/lantern_lane.gd`。
- 中模生成器与手绘院落用 `godot --headless --script tests/architecture/mid_poly.gd` 和 `godot --headless --script tests/architecture/mid_court.gd`。单包验证可在独立工程复制前一个测试脚本，在 -- 后指定 buildings、roofs、paths、rocks、scatter 或 paint。
- 木构立面、碰撞、自定义窗与存取回归用 `godot --headless --script tests/architecture/timber_facade.gd`。可单独复制建筑插件和该测试运行。
- 屋脊、重檐、重复构建与存取用 `godot --headless --script tests/architecture/crown.gd`，仅需 procedural_roofs。

```bash
# 剧情回归，包含两条实走分支。可在命令尾追加日志目录
bash tests/story_suite.sh
# 按分类直接运行，或沿用旧命令
godot --headless --fixed-fps 60 --script tests/story/red_walk.gd -- reverse
godot --headless --fixed-fps 60 --script tests/red_walk.gd -- reverse
```

[剧情套件](story_suite.sh) 依赖 Bash 和 GNU timeout，遇错停止。它只覆盖指定组合，改《红线》还要单独运行 red_walk。下表参数放在 `--` 后，不带参数运行默认检查。截图用图形环境并去掉 `--headless`，先建独立输出目录。基线模式仅作比较，不能代替正式检查。

## 建筑与室内

- [inn_kit](architecture/inn_kit.gd) — 客栈进门与上下楼
- [interiors](architecture/interiors.gd) — 室内外通行
- [procedural_kit](architecture/procedural_kit.gd) — 建筑、屋顶、曲线与散布，图形模式可传 PNG 文件路径
- [street_fit](architecture/street_fit.gd) — 街屋道路贴合
- [north_market](architecture/north_market.gd) — 北市登台、上下场门、后台与两家店宅的调查和返回
- [street_kit](architecture/street_kit.gd) — 路口、平台与台阶

## 角色与动作

- [character_matrix](characters/character_matrix.gd) — 模型与动作组合
- [character_standalone](characters/character_standalone.gd) — 独立骨架映射与重开
- [character_system](characters/character_system.gd) — 角色系统接口
- [character_variation](characters/character_variation.gd) — 角色步态差异
- [ground_contact](characters/ground_contact.gd) — 足底与衣摆接地，可传 baseline
- [shen_zhao_gait](characters/shen_zhao_gait.gd) — 沈照步态
- [sleeve_clearance](characters/sleeve_clearance.gd) — 袖口穿模，可传 quick、blend 或 baseline

## 天气、水体与声音

- [ambient_audio](environment/ambient_audio.gd) — 区域环境声
- [day_night](environment/day_night.gd) — 昼夜时钟
- [day_night_v2](environment/day_night_v2.gd) — 云层、月相与 HDRI
- [environment_influence](environment/environment_influence.gd) — 影响图与遮蔽
- [local_fog](environment/local_fog.gd) — 局部雾
- [river_water](environment/river_water.gd) — 河道与涟漪
- [town_atmosphere](environment/town_atmosphere.gd) — 镇内氛围
- [waterfall](environment/waterfall.gd) — 瀑布与撞岩
- [weather_close](environment/weather_close.gd) — 关窗时停止音频。用实时命令 `godot --headless --script tests/weather_close.gd`，固定帧率加速可能让混音器来不及释放资源
- [weather_system](environment/weather_system.gd) — 降雨、湿润和恢复

## 材质

- [material_library](materials/material_library.gd) — 预设、网格与预览
- [material_library_integration](materials/material_library_integration.gd) — 双院联动与重复构建

## 剧情运行时
- [三盏阳火](story/survival.gd) — 正式镇禁忌、声画与存档。连续实走见[存续验收](../../../docs/design/player-survival-v1.md)。

- [story_edges](runtime/story_edges.gd) — 流程边界
- [story_quests](runtime/story_quests.gd) — 任务依赖
- [story_regions](runtime/story_regions.gd) — 区域和检查点
- [story_runtime](runtime/story_runtime.gd) — 事件运行时
- [story_save](runtime/story_save.gd) — 存档与恢复
- [story_sequence](runtime/story_sequence.gd) — 演出顺序、暂停与取消
- [story_standalone](runtime/story_standalone.gd) — 独立锚点和重载
- [story_validation](runtime/story_validation.gd) — 剧情引用与静默模式
- [story_walk](runtime/story_walk.gd) — 实走序章，传 chapter 走《住一宿》两轮，分别从账簿与桥钩开始

## 单元剧与交互
- 第四间客房 — [阶段约束](story/fourth_memory.gd)、[进出与存档](story/fourth_room.gd)和[正式路线](../tools/art_validation/town/fourth_room_walk.gd)。

- [bridge_ritual](story/bridge_ritual.gd) — 桥头仪式与重试
- [court_echo](story/court_echo.gd) — 庭院回声
- [episodes](story/episodes.gd) — 单元故事，可传截图目录
- [exploration_director](story/exploration_director.gd) — 探索导演与触发顺序
- [inner_bell](story/inner_bell.gd) — 内院钟声与印记
- [one_night](story/one_night.gd) — 《住一宿》流程
- [red_walk](story/red_walk.gd) — 《红线》，可传 reverse 反序、early 提前到访或 movie 跑步。截图目录须放首位并用绝对路径
- [resident_catalog](story/resident_catalog.gd) — 住户目录，可传导出 CSV 文件路径
- [resident_visit](story/resident_visit.gd) — 入户调查
- [temple_walk](story/temple_walk.gd) — 寺院钟鼓实走

## 地形与路线

- [terraces](terrain/terraces.gd) — 高台
- [terrain_study](terrain/terrain_study.gd) — 山体与崖石
- [valley_route](terrain/valley_route.gd) — 山谷路线，传 night 检查夜路

## 美术检查

- [art_review](validation/art_review.gd) — 验收插件、机位与报告
- [art_validation](validation/art_validation.gd) — 主镇几何、材质与建筑部件
- [painted_props](architecture/painted_props.gd) — 七件市井器物的三级包围盒、主镇实际实例与合批、车轮接地和门前净空。见[替换清单](../../../scripts/blender/environment/props.md)。

## 植被

- [tree_detail](vegetation/tree_detail.gd) — 细节与配色
- [tree_generator](vegetation/tree_generator.gd) — 树种生成与可重复性
- [tree_growth](vegetation/tree_growth.gd) — 生长约束与旧版基准
- [tree_planting](vegetation/tree_planting.gd) — 批量种植与手工节点保护
- [tree_studies](vegetation/tree_studies.gd) 与 [study_wind](vegetation/study_wind.gd) — [主镇 49 棵活树](../scripts/world/masters/README.md#主镇四树)，验证行走分档、跨档树冠相交、净距、风动和过渡遮罩
- [tree_standalone](vegetation/tree_standalone.gd) — 独立树木插件

## 兼容与维护

根目录同名 .gd 仅继承分类脚本，保留既有命令、参数和退出码。维护时改链接指向的实现。复制单个测试到独立插件工程时取分类目录里的实现和对应 UID。旧版生长基准 [tree_v1.json](tree_v1.json) 继续保留原路径。新增测试直接放入对应分类并补充索引，只有既有命令才需要兼容入口。批量运行时不要同时枚举顶层入口和分类实现。

### 《借伞》

- `godot --headless --fixed-fps 60 --script tests/story/umbrella_walk.gd` 从山口实走，不传送。不取客栈证物，验证读纸、借还、试敲、老槐候暮、停步回响、多敲与送别。
- `godot --headless --fixed-fps 60 --script tests/story/umbrella.gd` 定点验证抢敲、天明、读档、跨轮记忆、掌柜演出互斥、两种完成顺序与渡牌保留。
- `godot --headless --fixed-fps 60 --script tests/story/umbrella_revisit.gd` 验证四次停步的变化、先借伞再读纸、跳过练字纸直接送别及跨轮补读。

### 手绘样板
- `godot --headless --script tests/materials/art_style.gd` 检查单独换肤和材质共享。
- `godot --headless --fixed-fps 60 --script tests/materials/painted_samples.gd` 顺序检查入口、客栈、老槐、返回入口与空格还原。

### 正式小镇技术美术回归

- `godot --headless --fixed-fps 60 --script tests/validation/town_review.gd` 校验地标匾座、四个支路标识、观瀑台投影、双肩巷口视线和静态批次距离。
- `godot --headless --fixed-fps 60 --script tests/runtime/yard_camera.gd` 继承两轮剧情实走，记录后院转身最小镜头距离。需配合 [巡查复拍](../tools/art_validation/README.md) 复查实际遮挡。

### 正式归门

在工程目录运行 `godot --headless --fixed-fps 60 --script tests/story/arrival.gd`，再追加 `-- --xr-sim` 复测。覆盖疲态恢复、读档与轮回、17 处题字和字形、入口摇铃、避让、返回途中再惊飞、昼夜出没、异常优先级和阳火。XR 模拟不能替代真机检查。

### 环境生物

主镇测试覆盖 35 处栖点、12 个物种、受惊后的实际位移与安全返回、雨天和灯光条件、剧情覆盖及重置。用图形模式再跑一次 town_wildlife.gd 检查萤火虫发光网格的实际缩放。第一人称视频命令见[复拍指南](../tools/art_validation/README.md)。

在工程目录执行。第一项需要图形设备，其余各项支持无窗口运行。

```bash
godot --audio-driver Dummy --script addons/ambient_wildlife/check.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/forage_check.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/field_trial.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/navigation_check.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/refuge_check.gd
godot --headless --fixed-fps 60 --script tests/environment/wildlife_events.gd
godot --headless --fixed-fps 60 --script tests/environment/town_wildlife.gd
```

导演系统的姿态叠加、声音边界、显隐和存取用 `godot --headless --fixed-fps 60 --script tests/story/director_studio.gd`。复拍后可追加 `-- "${TMPDIR:-$PWD}"/town-shots/slot-001.take "${TMPDIR:-$PWD}"/town-shots/slot-002.take` 比对两机位的动作轨。独立工程用 `godot --headless --script addons/director_system/check.gd`。

### 恐怖事件 · 多一步

空工程复制插件后运行 `godot --headless --script addons/horror_event_system/check.gd`。主镇执行 `godot --headless --fixed-fps 60 --script tests/story/one_more_step.gd`，核对夜间两次停步、回望换位、白天、逆行、跑过、读档、回门和打断。复拍参数见[复拍说明](../tools/art_validation/README.md)。

- 住宅分帧加载与回访缓存用 `godot --headless --fixed-fps 60 --script tests/architecture/room_streaming.gd`。检查当前房屋优先、离开释放、静态网格复用、碰撞和内衬、临时状态隔离、缓存容量及封门铺排除。计时见[复拍索引](../tools/art_validation/README.md#住宅加载与回访)。

### 室内器物与剧情挂点

- [room_parts](architecture/room_parts.gd) 逐户导出桌灯、调查内容与碰撞，并检查合批网格的三级索引和灯火开关。参数和对照方法见[器物清单 02](../../../scripts/blender/environment/props.md#室内器物替换清单-02)。
- [household_groups](architecture/household_groups.gd) 复核成套家具分布、点灯和调查。调整布局时先比较原版及新版的 KIT 输出，再核对住户编号。

### 地形切换与北市回归

在工程目录分别运行 `godot --headless --fixed-fps 60 --script tests/street_fit.gd` 和 `godot --headless --fixed-fps 60 --script tests/interiors.gd`。安装 Terrain3D 时默认走插件地形，再分别追加 `-- fallback` 强制走备用网格。两种地形使用相同的药铺后弄 18° 上限与水磨双向通行、调查和窗扇断言。无插件时，分类检查只跳过依赖原生类型的地形预览，仍核对场景文件和其余预览的加载。

沈照和主镇十名 NPC 的[四档运行版制作、回归与复拍](../../../docs/validation/actor-lod.md)。

## 街区离线烘焙与分区加载

在 Godot 4.7.2 安装 Terrain3D 并完成工程导入后，从工程目录运行以下命令。第一条会重建 `assets/street_runtime/` 下的正式资源。运行前检查工作区，避免覆盖其他正在生成的内容。调整屋面、门窗、街屋、铺路、地形、客栈或旧寺时，保留原始场景和建造脚本，烘焙完成后一起检查版本差异。

```bash
godot --headless --fixed-fps 60 --script tools/bake_streets.gd
godot --headless --script tests/architecture/street_archive.gd
godot --headless --fixed-fps 60 --script tests/architecture/baked_roads.gd
godot --headless --fixed-fps 60 --script tests/architecture/baked_roads.gd -- fallback
godot --headless --fixed-fps 60 --script tests/architecture/baked_static.gd
godot --headless --fixed-fps 60 --script tests/architecture/district_streaming.gd
godot --headless --fixed-fps 60 --script tests/architecture/district_streaming.gd -- --xr-sim
# 需图形环境。读档时两个主镇短时共用视口，检查遮挡剔除和 XR 上传预算。
godot --disable-render-loop --audio-driver Dummy --fixed-fps 60 --script tests/architecture/district_handover.gd -- --xr-sim
```

- Terrain3D 与备用地形各自保存道路、路肩、碰撞、门槛坡道、路缘、落叶、遮挡面和街区网格。共享客栈与旧寺固定构件，加载时按当前天气和灯光重新绑定材质。手工调整过的构件应回退到现场组装。
- 编辑器按 `scripts/world/street_archive.gd` 中的输入文件校验版本。新增几何依赖时更新输入列表，清单协议变化时升级 VERSION。缺失近景文件或输入变更时回退现场生成。发行包内源脚本可能已编译，导出前必须先在工程里校验。若删除或重排街区，按检查报告只清理已经失去引用的旧产物。
- 以 15 米网格聚合每个屋面和木作。按相机至近远网格联合包围盒的最短距离调度，跨区时保留重叠的近景资源。桌面在 31 米内预取、19 米恢复、23 米降档、37 米外回收。XR 相应为 28.26、16.26、19.26、34.26 米，双眼共用一个网格。只卸载近景资源，保留远景、屋檐阴影、交互和碰撞。镜头静止时仍需收取后台结果。
- 复拍命令末尾追加 `stream` 可按生产预算等待首个机位就绪。默认复拍用 `pin_details()` 固定全部细节资源以便离线比较，禁止在游戏入口使用。附加 `--procedural-town` 可直接运行建造逻辑，用于排查缓存差异。XR 项目入口和真实头显仍需独立验证。

## 主镇加载、遮挡与 XR

在工程目录运行。桌面入口输出总加载时间与最长帧间隔。XR 模拟核对正式场景切换和双手，室内测试模拟同一渲染帧内的四次物理更新。街区检查验证门窗开口、双眼距离余量、近景稳定和远窗三角面预算。

```bash
godot --headless --fixed-fps 60 --script tests/runtime/game.gd
godot --headless --fixed-fps 60 --script tests/runtime/game.gd -- --xr-sim
godot --headless --fixed-fps 60 --script tests/architecture/room_streaming.gd -- --xr-sim
godot --headless --fixed-fps 60 --script tests/street_fit.gd
out=$(mktemp -d)
for mode in desktop xr
do
    set --
    if [ "$mode" = xr ]; then set -- --xr-sim; fi
    godot --disable-render-loop --audio-driver Dummy --resolution 896x504 --fixed-fps 60 --script tools/art_validation/architecture/stage_visibility.gd -- "$out" "$mode" "$@"
done
```

保持同一渲染后端、分辨率和机位，分别保存白天、夜间的截图与可见绘制计数。XR 模拟为单视图，真机需另测双眼帧时间。对比加载时用独立进程，关闭其他导入与回归进程。同步装配的时间包含在总耗时中。

## 角色资产与发布包

在工程目录运行。关闭编辑器后，已有的 Terrain3D v1.1.0 安装先按[地形说明](../terrain/README.md)检查导出保护。输出文件放到工程外。

```bash
out=$(mktemp -d)
godot --headless --fixed-fps 60 --script tests/characters/close_stream.gd
godot --headless --export-pack "Windows Desktop" "$out/windows.zip"
python3 tests/validation/actor_pack.py "$out/windows.zip"
```

检查导出日志是否出现脚本或资源错误。Windows 预设排除沈照、四位主线亡魂和六位市井亡魂的高精制作模型及其原始贴图。制作源仍参与编辑器导入及四档对照。新增角色时同步检查导出排除规则和 actors_runtime 目录。验证脚本按 catalog.json 核对场景、两档按需资源及制作源排除项，并检查运行贴图、手部场景和动作骨架是否随包提供。

Godot 4.7.2 在同一工程仅切换排除规则，两次 ZIP 导出由 443.43 MiB 降至 250.50 MiB。移除 11 个制作模型和 18 张贴图及各自的导入映射，保留文件中仅 UID 缓存变化。Linux 无头引擎配套本机 Terrain3D 动态库，使用精简包运行 tests/runtime/game.gd 和 tests/characters/close_stream.gd 通过。ZIP 是资源包，仍需平台可执行文件和原生扩展，不能据此确认 Windows 或头显的实机表现。

主镇发布检查还覆盖 3 个旧亡魂、3 个对比模型、4 个离线建筑套件的导入映射和载荷。保留纸扎女匠旧版模型供 `characters/short_steps.tres` 引用，纸人及河灯也必须在包内。木材、苔石、灰泥和铺石共用材质库贴图。增加新资产前核对 UID、场景依赖和脚本动态路径，再更新排除项与测试。
