# 《归灯镇》项目协作指南

- 游戏配乐由 `scripts/runtime/town_score.gd` 单轨播放，主菜单「声音鉴赏」使用 `score_catalog.gd`。音频索引和原始 WAV 的校验值见 [制作清单](docs/design/audio-comfyui/README.md)。保留空间声、听音谜题和剧情对白的优先级，修改后运行 `tests/runtime/town_score.gd` 和剧情套件。

## 开发前先定位已有能力

- 从[统一入口](docs/README.md)按任务查[组件目录](docs/architecture/plugin-catalog.md)、[复用指南](docs/architecture/reuse.md)、[决策记录](docs/decisions/README.md)和[执行规范](docs/standards/README.md)。先确认目标是正式战役、独立篇、工具还是候选资产。查配置、真实调用点和专项测试后再判断缺口。插件已启用、样板可运行与主镇已采用是三种不同结论。
- 优先配置已有组件，再考虑适配、扩展或新增。一个功能只保留一个权威驱动者，具体叙事留在游戏层。避免双重时钟、输入、寻路、动画、存读与资源生成。迁移后核对调用者、资源 UID 和兼容入口，再清理重复代码。按用户要求控制范围，评审不自动触发重制或替换。
- v07 人物和非人物重建包仍为候选。保留正式树木与河桥，已放弃的河桥整套换肤不作为开发默认值。不要将旧计划、孤立截图或剪影数据视为正式验收。
- 先查[问题与证据](docs/validation/audit.md)。新增、改版或停用组件时同步目录与适用范围。涉及标准、选型或验收结论时更新相应条目，在仓库根运行 `python3 scripts/check_project_docs.py`。区分本次实测、引用证据、失败和待验，记录版本与复测方法。文档检查不能替代运行回归。

## 游戏方向

- 第三人称中式民俗恐怖探索。落魄道士沈照进入封闭的山镇，追查亡魂与自己的旧事。终局以轮回呈现，沈照永远留在镇中。完整章节属于剧情设计，区分设计目标与可玩内容。
- 保持右肩视角、键鼠和手柄双输入。角色和建筑采用低多边形轮廓与克制的材质细节。沈照新造型不加补丁，角色外观以已确认的参考图为准。
- 用转角、遮挡、声源、灯火和昼夜差异引导探索。白天不显鬼，夜间保留可读的路线与交互目标。避免用全局压暗掩盖结构和穿插问题。
- 首段路线遵循[恐怖氛围规范](docs/design/atmosphere-route.md)。变更山口、摊棚、客栈或晚间声景时复走奔跑、步行和延迟取账三条路径。

- 小成本单人探索优先。用空间、声音、遮挡、信息差、环境异常和轮回变化制造恐惧。优先修复影响操作、辨认和探索的缺陷，复用已有资产与跨单元机制。精细表情、指节、动捕和高模不作为验收门槛。视频调度服务可玩体验，不能强行接管玩家视角。

## 成熟组件优先

- 新增通用能力前先查项目已有实现和维护活跃的成熟组件，核对许可、引擎与平台兼容性、性能和维护成本。满足需求时优先复用，用适配器承接游戏规则，避免重复实现和双重输入、物理或状态管理。
- 引入依赖时记录上游、固定版本、许可、升级与回退方式，先在隔离样板验证，再回归既有模式。仅在现有组件不满足需求时自研必要部分，并记录原因和验证方法。

### AI 修改 NPC 前的复用检查

先查 `addons/` 下插件说明、游戏调用点和对应回归。区分已有能力、配置缺口与确实缺失的功能，只处理需求涉及的部分。新增职业先改数据，调整活动地点先改路点。迁移时删除被替代的代码，避免同一角色被两套系统逐帧驱动。涉及通用接口时同步核对插件独立测试和主镇接入。

|需求|首选入口|边界|
|---|---|---|
|换模、动作、挂点、步频、脚底 IK|[Character System 2.0](prototypes/gui_deng_town/addons/character_system/README.md) 与 `characters/townsfolk.tres`|六人共享配置，按实例绑定各自四档场景。通过 resident.gd 的 perform 调用 play_action。面部沿用 innkeeper_expressions.gd 的 24 通道。调整作息无需重导模型或重做动画。|
|路网、跨午夜作息、让行、转向、动作序列|[NPC Behavior System](prototypes/gui_deng_town/addons/npc_behavior/README.md)|由一个宿主推进 advance。主镇地点、时段、职业参数在 resident_routes.gd 和 residents.gd，避免另写寻路循环、计时器或创建第二个时钟。|
|显现、跨轮线索、门、对话和存读档|[主镇适配](prototypes/gui_deng_town/scripts/runtime/residents.gd)|复用游戏时钟和交互入口。插件不读剧情。保留六人可选亡魂身份，不扩展主线送别、结局或存档字段。|

## 工程与当前玩法

- 先查[游戏脚本索引](prototypes/gui_deng_town/scripts/README.md)。业务逻辑在分类目录，原脚本路径用作场景和类型兼容入口，保留其 UID。新增单元按篇名放在 `scripts/episodes/`。
- [场景索引](prototypes/gui_deng_town/scenes/README.md)列出可编辑区和离线重建边界。三个既有游戏入口保留原路径，新增单元场景放在 `scenes/episodes/<篇名>/`。通用配方组件按分类登记到 `scenes/parts/modules.gd`，保留住户资产 ID。改场景路径后执行 `godot --headless --script tests/validation/scene_layout.gd`。
- 工作工程为 `prototypes/gui_deng_town/project.godot`，用 Godot 4.7.2 和 GDScript，默认 Compatibility。F5 从 `scenes/systems/game.tscn` 进入桌面菜单，Esc 暂停，R 确认后重开，F6 保留独立入口。项目内路径均相对该工程。技术美术目标与历轮实测见仓库 `docs/art/guide/technical-art.md`。
- 现有地图包括山口、街巷、客栈与后院、纸扎铺、桥头与渡口、竹林瀑布、山阶和旧寺。保留山谷封闭边界、可通行路径与第三人称镜头净空。保留可步入的街屋首层以及客栈、纸扎铺等独立场景。
- 客栈取账簿，后院找字条和旧灯笼，桥头挂灯。入夜转向山路摇铃，送走掌柜，拾取渡牌。正式篇渡口可停步听船并归还房牌，取得渡牌即可夜间完成内院回声，在西鼓亭还槌，东钟亭选姓名或口供，再主动牵内绳回山口。普通晨钟不重置任务。牵绳回门清理本轮状态并保留拓印记忆。正式桌面流程由 scenes/systems/campaign.tscn 统一序章、住一宿、借伞、红线、阳火和夜航。手柄 View 看信物，Y 回应，Start 看手记。保留三个 F6 入口。正式篇的空船、纸人、鼓亭调查可跨轮完成，集齐三份见证后主动牵绳才触发接灯人尾声。修改此链路须跑 tests/story/witnesses.gd、tests/story/ending.gd 和 tests/runtime/story_walk.gd -- campaign。
- 《住一宿》用 F6 运行继承场景 `scenes/one_night.tscn`。证物和对话见 `story/one_night.tres`，候暮与演出见 `scripts/episodes/one_night/one_night.gd`，翻阅见 `scripts/episodes/one_night/evidence_book.gd`。J 或手柄 Y 翻阅，取齐后在门槛或桥钩按 E 或手柄 X 候暮。茶碗和试灯见 `scripts/episodes/one_night/inn_tea.gd`、`scripts/episodes/one_night/yard_lamp.gd`，追近、贴符、遮挡与重试见 `scripts/episodes/one_night/keeper_encounter.gd` 和 `scripts/episodes/one_night/one_night.gd`。改街巷时复验掌柜路线，搬灯时复验两侧投影。保持默认场景的独立时钟，回归同时覆盖两个入口。
- 《借伞》与《住一宿》共用 F6 入口，逻辑见 `scripts/episodes/borrowed_umbrella/umbrella.gd`，布景在 `scenes/episodes/borrowed_umbrella/`。老槐候暮不启动掌柜，持伞和敲门结果在 run，读纸与送别在 memory。改动时运行 `tests/story/umbrella.gd` 与 `tests/story/umbrella_walk.gd`，保留两种完成顺序和单独探索。
- 《红线》用 F6 运行 `scenes/red_thread.tscn`。需求见 `docs/design/red-thread.md`。事件、线索和声源分别在 `scripts/episodes/red_thread/red_thread.gd`、`scripts/episodes/red_thread/red_cord.gd`、`scripts/episodes/red_thread/red_sounds.gd`。改药铺 9、织户 22、摇篮 10 或线轴 12 的房屋和巷道时，实走 `godot --headless --fixed-fps 60 --script tests/red_walk.gd`，再分别追加 `-- reverse`、`-- early`。保留自由回望和错过窗影后仍可通关的路径。
- [XR System 2.0](prototypes/gui_deng_town/addons/xr_system/README.md) 使用 [Godot XR Tools 4.5.2](docs/design/xr-system-v2.md)。保留上游目录、授权和两个自动加载，适配代码放在 xr_system。正式主镇只在显式启动 PCVR 或模拟时创建 XR 节点，独立样板为 addons/xr_system/demo/lab.tscn。默认第三人称，V 或按右摇杆切换第一人称。第一人称在肆号房门边交互退房，受困时在手记内重新长按交互键两秒。PCVR 通过工程目录 pcvr.cmd 单独启动。保留导演和独立章节相机，不全局开启 XR。修改视角或输入时复测桌面切换、模拟、无设备回退、第四间客房、导演及两轮回门。
- 两个入口共用 `scripts/interaction/interaction_hud.gd`。F1 或手柄 Start 打开行路手记。保持与信物页互斥，提示和目标使用当前交互判定，复拍用 `tools/art_validation/interaction_hud.gd`。
- [主镇街区预烘焙与异步加载](prototypes/gui_deng_town/tests/README.md#街区离线烘焙与分区加载)由 `tools/bake_streets.gd`、`scripts/world/street_archive.gd` 和 `scripts/runtime/district_stream.gd` 管理。改街屋、道路、地形和固定建筑时更新依赖并重烘焙，导出前运行街区清单、道路、静态建筑和桌面/XR 调度检查。不要将移动门窗、剧情挂点或碰撞并入按距离卸载的近景资源。
- `scripts/runtime/town.gd` 协调场景，`scripts/world/old_streets.gd` 与 `terrain/` 负责街区及地形，`scripts/temple/temple_hillside.gd` 负责山路场景。修改前查调用点，保留人工编辑内容，避免用旧导出流程覆盖现有布局。

- [回水湖](docs/design/north-lake.md) 在北市外，桌面端从旧木埠按 E 或手柄 X 驾船。保留木埠东侧靠岸区、船上独立移动与下船后的落水恢复。改湖岸或交互后运行 `godot --headless --fixed-fps 60 --script tests/terrain/lake_boat.gd -- loop`。

## 剧情运行时与改动入口

- 六阶段方案和维护索引见仓库 `docs/architecture/story-runtime.md`。Story Runtime 的通用能力集中在 `addons/story_runtime/`，使用说明见 `addons/story_runtime/README.md`。具体人物、谜题、剧情顺序和轮回规则留在游戏层。
- **任务与线索** 修改 `story/prologue.tres`。用必需物品 ID 判断是否收齐，日志和交互共用任务前置条件。默认 `ferry` 是可选的到访记录。到达渡口、目击船工、完成委托是不同事实。新增事实或行为时同步检查 `scripts/runtime/town.gd`、对应事件脚本和 `story/validate.gd`。
- **交互与角色** 玩家输入走 `request_interaction`，执行前重新确认目标。亡魂身份用 `actor_id`，角色骨骼挂点走 Character System，道具连接点用 `socket_id`。动态机关根节点标记 `story_dynamic=true`，避免被静态合批。
- **场景与恢复** 主镇实例为 `scenes/world/town/inn_quarter.tscn`。交互地点使用唯一的 `anchor_id`，跨父节点放置时转换坐标。搬客栈同步移动 `inn.room`，改桥检查桥面采样和 `bridge.hook`。剧情封路时更新 `Valley.checkpoints.exclusions` 或恢复阶段，复测落水和回门。
- **演出与声音** 台词、音源、事件和节拍在 `story/presentation.tres`。钟鼓交互窗口由 `phase_lock` 和 `dawn_lock` 控制。调整演出后检查离场、天亮和重试，确保字幕、灯光和道具恢复，奖励只发一次。
- **轮回与存档** 区分临时、本轮、跨轮记忆和永久状态。主场景通过 `save_game(path)`、`load_game(path)` 显式存读，见 `story/save.gd`。读档恢复已提交的进度，从入口继续，不还原精确站位或演出瞬间。正式流程的档案隔离和自动存档见 scripts/runtime/chronicle.gd。变更格式时检查版本和迁移策略，拒绝不兼容数据时保留当前进度。
- **归门后的环境** 只有牵内绳才调用 `scripts/episodes/prologue/return_memory.gd` 记录上一轮。普通晨钟、预览重置与读档不能生成经历。门扇以本轮明确操作优先，住户木牌不算调查进度。两轮路线及读档回归见 `tests/story/return_memory.gd` 和 `tests/story_suite.sh`。

- **单元故事** 在编辑器顶部「单元故事」编排住宅调查，见 `addons/episode_editor/README.md`。篇目和启用开关在 `story/episodes.tres`，校验见 `story/episodes.gd`，游戏接入见 `scripts/interaction/episodes.gd`。默认关闭《一线还家》。首次事件与普通复查互斥，按本轮进度去重。改住户资产时同步复核关联步骤，运行 `godot --headless --fixed-fps 60 --script tests/episodes.gd`。

## 插件与资产边界

- 《第四间客房》是[正式镇可选冒险收益路线](docs/design/fourth-room.md)。夜间在桥头回应掌柜，再去客栈临河窗，显形后在沈照牌处进房。知识在 memory.fourth_room，不能作为主线前置。保留客栈复火与天亮退出，改动后实走 tools/art_validation/town/fourth_room_walk.gd。
- [Player Survival System 2.0](prototypes/gui_deng_town/addons/player_survival/README.md) 仅启用在正式镇自由探索。夜间长按 F 或 Y 回应，或确认施符才会扣火。正常移动、回头与调查永远安全。按[阳火与借火](docs/design/player-survival-v2.md)区分外借与熄灭，H / 十字键下收回。导演只预览外观。改动后跑 tests/story/fire_{loans,appearance,restore}.gd，客房实走另加 FIRE_VOICE=1 验证门外分支。改动复测[存续路线](docs/design/player-survival-v1.md)，保留不触禁、燃符、逃回客栈与失败轮回路径。
- [道士能力 1.0](docs/design/taoist-abilities-v1.md) 用于正式镇桌面和 PCVR 自由探索。随身铃 B 与桥头摇铃分离。PCVR 右 A 听铃、右 B 开符，桥头可转灯时优先转灯。符纸由 xr_ritual.gd 复用空间手记面板和 sigil.gd，左 X 明确确认才可扣火。复测 tests/story/xr_ritual.gd -- --xr-sim。C 或左杆按下打开符纸，确认施符保留末火，不动外借火。改动复测 tests/story/taoist.gd 和 taoist_pad.gd。
- Horror Event System 1.1 见 `addons/horror_event_system/README.md`。正式主镇牌楼《多一步》由 `scripts/episodes/prologue/one_more_step.gd` 接入，探索调度器仲裁。白天仅脚步，夜间视线外换位，入镜用独立投影，不移动桥头本体。完成标记只写 state.run，不能推进任务或持有玩家输入。新事件优先扩展 scripts/runtime/house_tracks.gd 与 house_events.gd，必须让行剧情、允许中断、复用空间声和门窗，禁止强制移动或转动 VR 玩家。复测 tests/environment/{horror_events,town_house_events,house_walk}.gd。

- 导演拍摄 1.1 的姿态、演员显隐和声音轨见 `addons/director_system/README.md`。只从 `scenes/systems/director.tscn` 独立启动。新增存档入口要识别 director_session 元数据，单元与演员绑定放在 scripts/runtime/director_studio.gd。复测 tests/story/director_studio.gd。

- 环境生物 1.6 见 `addons/ambient_wildlife/README.md`。插件只负责局部活动，主镇栖点和轮回异常在 `scripts/runtime/town_wildlife.gd` 与 `wildlife_events.gd`。修改后运行独立图形检查、觅食、木箱避让、地形接触和 refuge_check.gd 追近检查及两个 environment 专项测试，另跑 tests/story/arrival.gd 核对正式入口与摇铃。正常视野走查用 tools/art_validation/town/wildlife_route.gd，复拍时区分主镇与演示。
- 工程示例按用途归类，新增或移动时同步维护 [示例索引](prototypes/gui_deng_town/examples/README.md)、脚本、测试和复拍命令。插件自带示例留在插件内，正式游戏不得依赖 `res://examples/`。
- 独立材质库见 `addons/material_library/`，只改选中表面或生成器公开槽，在 `examples/materials/material_courtyard.tscn` 演示环境联动，正式引用包括 `scripts/world/north_lake.gd`、`terrain/stone/wet.gd`。保留旧 `environment_materials`、原镇和人工资产。复测 `tests/material_library.gd`、`tests/material_library_integration.gd`，有图形环境时按 `tools/art_validation/material_library.md` 复拍。
- [中模与手绘方案](docs/art/stylized-mid-poly.md) 通过五个生成器的 mid_poly 显式启用。材质由 art_style/painted.gd 的 mid_palette() 独立提供。不要批量重写现有地图与手工组件。验证 tests/architecture/{mid_poly,mid_court}.gd，预览 examples/architecture/mid_court.tscn。
- 风格层 addons/art_style 是可选运行时模块，只通过实例覆盖换肤。保留原镇默认材质，验证 tests/materials/art_style.gd。

- 正式 11 人使用 [GNM 运行版 v13](prototypes/gui_deng_town/characters/README.md)。以第八版表情模型和旧动作源运行 `scripts/blender/second/runtime.py`，再用 `scripts/blender/second/skin.py` 校准手臂肤色和耳位，沈照另用 `scripts/blender/second/shen_profile.py` 修正侧脸与胡须。最后用 `scripts/blender/second/collars.py` 生成全员颈肩与衣领。在独立工程导入后用 `scripts/blender/second/verify_faces.gd` 验证 24 个表情通道。船工、纸扎女匠与守殿人保留 `assets/spirits/faces/` 路径，复验 `tests/story/spirit_faces.gd`。旧版导出脚本只供回退。
- 沈照和十名 NPC 的 GLB 为高精制作源。四位主线亡魂用 shen-rig.scn 做动作重定向，沈照使用 shen-zhao.scn，禁止从运行配置重新引用其高精 GLB。保留独立腰铃、发髻、阳火变色表面与道袍 UV2。沈照在 v13 之后还要从 [GNM 衣装源](art/characters/shen_zhao_gnm/README.md) 合入十根辅助骨和衣装修形，再烘焙运行版。禁止直接用 93 骨中间版覆盖正式沈照。主镇读取 `assets/actors_runtime/` 下的基础场景，近两档按距离异步加载。导出要包括同名 -0.res、-1.res 和 paint，避免将这些资源直接预加载。改源后按[运行版复烘与验收](docs/validation/actor-lod.md)重建并同步清单。改脸或对话时保留 24 个通道，复验 `tests/story/innkeeper_face.gd` 与桥头实走，见[表情说明](art/characters/innkeeper_face/README.md)。
- Character System 2.0 位于 `addons/character_system`，五份原有模型配置、市井六人共享模板和两份独立动作配置在 `characters/`。使用 switch_motion 切换动作，自动测量时从 visual.settings 读取本次有效尺寸。角色控制器和剧情状态保留在游戏层，换模通过 switch_profile，演出读取标准挂点，不直接查找导入骨名。试装见 `examples/characters/character_swap.tscn`，沈照、掌柜、船工和守殿人用 `shen-zhao-male-actions.res`，女匠保留 `shen-zhao-locomotion-library.res`。新角色按模型选择 Library 并设置独立 gait_seed。回归用 `tests/character_variation.gd`、`tests/shen_zhao_gait.gd`、`tests/character_matrix.gd`、`tests/character_system.gd`、`tests/character_standalone.gd` 与 `tests/bridge_ritual.gd`。

- [主镇四树](prototypes/gui_deng_town/scripts/world/masters/README.md#主镇四树)默认使用 studies 下的预烘焙资源，覆盖原位 39 松、6 柳、3 银杏和 1 老槐。旧模型仅用于独立预览及 `--legacy-trees` 对照。改动树位、分档或风动时校对 pine_layout 和 street_layout，复测 tree_studies、study_wind 与七机位昼夜实景。
- Procedural Trees 3.0.0 保留 2.0 默认，近景 Detailed Style 可选 Paint，归灯镇默认开启 painted_trees，按原树位分级。复测 tests/vegetation/{painted_trees,tree_guides,tree_lod,town_tree_lod}.gd。插件在 `addons/procedural_trees`。仅近景单树显式指定 Growth 时使用环境适应。默认单树及批量种植保留 1.0 入口。原镇树木使用同接口的 `detailed_tree.gd`，单树可选 Detailed Style，近景 Growth 优先，远山松最多 150 个三角形。禁止批量替换人工树位。四组独立样板见 `examples/vegetation/tree_{courtyard,bank,cliff,avenue}.tscn`，回归用 `tests/tree_{generator,detail,planting,growth,standalone}.gd`、`tests/environment_influence.gd` 和 `tests/art_validation.gd`，复拍用 `tools/art_validation/tree_growth.gd`。环境图为可选引用，外部场景变化后手动 Rebuild。

- 建筑、屋顶、道路、散布已提供独立编辑器节点，组合示例见 `examples/architecture/procedural_courtyard.tscn`，回归见 `tests/procedural_kit.gd`。
- 道路与散布 2.0 的路口、台阶和避让回归见 `tests/street_kit.gd`。建筑及屋顶 2.0 样板见 `examples/architecture/abandoned_inn.tscn`，用 `examples/architecture/inn_walk.tscn` 实走，回归见 `tests/inn_kit.gd`。原镇保留现有手工场景与布局。
- 改主镇街屋或道路先读[街屋尺寸与增删规范](docs/standards/streets.md)。只在 `docs/level/terraces-v2/layout.json` 维护地块和道路，保持门牌 ID。进入工程目录执行 `python3 -B tools/sync_terraces.py` 和 `python3 -B tools/sync_terraces.py --check`，一起提交计划与尺寸表。禁止用历史布局脚本或客栈草图覆盖正式资产。
- 街屋按原地块编号生成，门窗与瓦顶见 `scenes/parts/joinery/`，地面材质见 `terrain/soil/`。调整街屋、路肩或地形后复测 `tests/street_fit.gd`、`tests/terraces.gd` 和剧情实走，用 `tools/art_validation/streets.gd` 复拍。
- 主镇[市井六人](art/characters/townsfolk/README.md)是可选亡魂。白天只留物证，暮鼓后按调查和剧情显现，跨午夜延续行动，晨钟隐去。通用调度复测 `addons/npc_behavior/check.gd`，脚底接地复测 `tests/ground_contact.gd -- residents`。复测 `examples/townsfolk/check_town.gd`，同机位对比用 `examples/townsfolk/street_bench.gd`。冻结主镇复拍时同步更新时钟、显现和光照。
- 室内方案见仓库 `docs/design/building-interiors.md`。门框局部 +Z 进入室内。`addons/building_interiors/house.gd` 负责壳体、门窗及通行，`scripts/interaction/dwellings.gd` 负责交互、近距加载和存档，独立内景在 `scenes/interiors/`。1、30 号沿用手工客栈和纸扎铺，3 号为封门铺。47 户默认调查内容在 `scenes/interiors/residents.gd`，优先读取 `residents.tres` 的 edits。使用编辑器「住户与物件」按资产 ID 检索、分户配置调查物和剧情入口，标签与触发规则在同一资源的 metadata_by_id。新单元故事监听 town.dwellings.story_entered，保留 seen 读档去重，勿把剧情逻辑写入目录插件，详见 `addons/resident_catalog/README.md`。改目录后运行 `tests/resident_catalog.gd` 和 `tests/resident_visit.gd`。物件造型见 `keepsakes.gd`。复拍使用 `tools/art_validation/residents.gd` 和 `resident_hud.gd`。保留日夜查阅状态和剧情字幕优先级。移动门窗和室内实例不得静态合批，门前通道要避让院墙与杂物。
- 改街屋后运行 `godot --headless --fixed-fps 60 --script tests/interiors.gd`，再用 `tools/art_validation/interiors.gd` 检查室内、实际肩后镜头和异常空间。回归要包含两个游戏入口、读档与归门，不能只检查门前触发器。
- 环境影响插件见 `addons/environment_influence`，客栈样板的材质和苔藓共用影响图，复测用 `tests/environment_influence.gd`。天气插件见 `addons/weather_system`，在 `examples/architecture/inn_walk.tscn` 验证雨声、雾、积水和雨后干燥，回归用 `tests/weather_system.gd`。
- 程序化瀑布见 `addons/procedural_waterfall`，主镇两段瀑布用实际岸石网格查找撞击点，天气联动样板见 `examples/environment/waterfall/waterfall.tscn`，回归用 `tests/waterfall.gd`。
- 局部流雾插件 `addons/local_fog/` 只管理有限雾区。主镇 `scripts/runtime/town_atmosphere.gd` 协调雾区、潮湿与环境灯，剧情灯和寺院回声仍归各自脚本。复测 `tests/local_fog.gd`、`tests/town_atmosphere.gd`、`tests/story_suite.sh`，同机位工具见 `tools/art_validation/local_fog.md`。
- 昼夜天象 2.0 见 `addons/day_night`，独立样板为 `addons/day_night/demo/sky.tscn`。仅联动样板 `examples/environment/day_night/day_night.tscn` 加载 `examples/environment/day_night/sky_maps` 的可选全景图。主镇标准程序天空不默认开启 HDRI 或闪电。主镇由 town_atmosphere.relight 调用一次 sky.apply_at 并调整阴天与夜色，再由 lighting_director 做区域调色。同机位复拍见 tools/art_validation/environment/town_overcast.gd。复测 `tests/day_night.gd`、`tests/day_night_v2.gd` 与 `tests/valley_route.gd -- night`，复拍见 `tools/art_validation/sky_v2.md`。主镇只使用 TownClock 计时，光照由 DayNightSky 计算，钟鼓、亡魂和轮回分别用 `tests/terraces.gd` 与 `tests/inner_bell.gd` 复测。
- [Audio Horror System 1.0](prototypes/gui_deng_town/addons/audio_horror/README.md) 仅接正式镇。区域与优先级见 scripts/runtime/town_horror_audio.gd，保持晨暮、探索线索、借火与单元事件优先。改动跑 tests/environment/{audio_horror,town_horror_audio}.gd 和剧情套件，实录 tools/audio/record_town.gd。
- 区域音效见 `addons/ambient_audio`，试听 `examples/audio/ambient_audio.tscn`，回归用 `tests/ambient_audio.gd`。
- 序章事件导演见 `scripts/episodes/prologue/exploration_director.gd`，夜间桥灯脚印与轮回纸签见 `scripts/episodes/prologue/bridge_echo.gd`，转灯摇铃与渡牌见 `scripts/episodes/prologue/bridge_ritual.gd`，回归用 `tests/exploration_director.gd` 与 `tests/bridge_ritual.gd`。主镇音源与房间由 `scripts/runtime/town_audio.gd` 配置，钟鼓、脚步与任务声保留在游戏层。
- 编辑器底部“技术美术验收”面板见 `addons/art_validation`，主镇拍摄和几何采样由 `tools/art_validation/capture.gd` 提供，回归用 `tests/art_review.gd`。保存修改前的基准，修改后运行验收，切勿用候选结果覆盖对照依据。剧情、亡魂、任务、轮回和归灯镇专用坐标留在游戏层。
- 编辑器插件放在 `addons/<名称>/`，包含版本、注册与注销入口、使用说明和可调预览。用 `project.godot` 的 editor_plugins 核实启用状态。仅由脚本调用的模块应单独说明。保留 Terrain3D 第三方代码和许可。
- 生成器使用局部坐标、可复现种子和可替换资源。重建仅清理自身生成物。建筑默认 3 m 开间、3 m 层高，+Y 向上、+Z 朝外。优先复用现有组件，检查门洞、台阶、碰撞、贴地和绘制开销。

## 验证与维护

- [测试索引](prototypes/gui_deng_town/tests/README.md) 列出分类实现和参数。保留现有测试命令，顶层同名脚本用于兼容。
- 在工程目录首次执行 `godot --headless --import`，再按变更运行 `godot --headless --fixed-fps 60 --script tests/art_validation.gd` 及相关专项测试。插件需验证单独加载、参数变化、重复生成与场景保存重开。
- 改任务、路线、交互、声画、存档或轮回后，在工程目录运行 `bash tests/story_suite.sh`，需要 Bash 和 GNU timeout。保留 `tests/story_walk.gd` 从出生点连续实走姓名、口供两轮的覆盖。改路网时同步更新路径，不能通过传送或写入任务状态绕过实走。
- 视觉变更按[美术复拍索引](prototypes/gui_deng_town/tools/art_validation/README.md)选择工具，保留 `tools/art_validation/capture.gd` 等兼容入口。使用同机位、同时段复拍，按先轮廓、再结构、后细节逐项复验。全镇变动复查日夜、路线、交互和回返。区分软件渲染统计与目标硬件帧率。
- 变更工程入口、可玩流程或插件边界时同步维护本指南与相关说明。提交前检查差异，排除缓存、无关文件和用户未提交的其他工作。

## 隐私与提交前检查

- 本仓库公开。禁止提交个人邮箱、真实姓名与账号的对应关系、电话、证件号码、私人住址、定位信息、机器用户名、本地绝对路径、密钥、密码、令牌、Cookie 或含凭据的 URL。文件名、提交说明、作者、提交者、日志、截图、音视频标签、Blender 源文件、压缩包及生成报告同样适用。保留第三方许可证依法要求的署名和联系方式。
- 仓库所有者指定的唯一公开提交邮箱为 `lseyesl@163.com`，提交名用公开账号 `lseyesl`。新检出后运行 `git config --local user.name lseyesl`、`git config --local user.email lseyesl@163.com` 和 `git config --local core.hooksPath .githooks`。Git 不会随克隆自动启用钩子。不要使用他人身份代签。
- 提交前查看 `git diff --cached` 并运行 `python3 scripts/check_privacy.py`。默认检查暂存内容和实际 Git 身份，commit-msg 钩子另查提交说明。首次导入、发布和批量重建后运行 `python3 scripts/check_privacy.py --all`，检查整个索引。压缩的 Blender 文件需 Python zstandard 或 zstd 命令。检查报错或命中时停止提交，按对象 ID 用 `git ls-files --stage` 在本机定位，清理源头、重新生成并暂存后复查。禁止跳过钩子或把原始隐私值复制到报告中。
- 路径相对仓库、脚本或工程目录解析，Blender 使用相对引用或内嵌资源。临时输出使用系统临时目录或被忽略的工作目录。交付前人工复核画面、声音、元数据和嵌套文件，自动检查无法判断所有私人内容。发现已经公开的凭据应立即告知所有者并优先撤销或轮换。

## 自动提交与推送

- 除非用户明确另有要求，每完成一个需求或一项独立改动，完成相应验证后立即单独提交并推送到项目约定的远端分支，无需再次确认。分阶段任务每完成一个阶段就执行一次。
- 只提交本次相关文件。推送后核对远端提交哈希并报告结果。若推送失败，保留本地提交，说明阻塞原因，禁止强制覆盖远端历史。

## 成果预览与交付

- 把需要用户查看的参考图、渲染图、对照表和交付文件上传到 Hugging Face Bucket `hf://buckets/lseyesl/mv_assets/godot_daoshi/`，核对上传结果后，在回复里给出可打开的目录或文件链接。
- 预览图使用 PNG 或 JPG。模型文件附上可在浏览器中查看的预览图。

## 项目技能

- 按[技能选用与同步](docs/architecture/reuse.md#项目技能)和同级 `skills/index.md` 选择入口，使用前阅读 `.agents/skills/<名称>/SKILL.md`。技能负责制作和审查，运行时能力仍先查[插件目录](docs/architecture/plugin-catalog.md)。
- 街区、动线与探索用 `level-design`，建模与 GNM 用 `blender-python-modeling`，角色动作看 `continuous-action`，镜头与风格参考看 `film-directing`，二维拆件用 `2d-cutout-animation`。旧技能名按复用指南迁移。
- 项目保留指向同级 `lseyesl/skills` 的相对软链接。每次同步后按 `../skills/skills.json` 核对增删和更名，在游戏仓库根运行 `python3 scripts/check_project_docs.py --skills`。只提交项目链接与相关改动。缺少同级检出时先恢复来源，不能批量删除链接。
