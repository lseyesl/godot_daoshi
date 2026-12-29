# 归灯镇 · 游戏脚本

从这里找实现。编辑器中 F5 启动[主镇](../scenes/main.tscn)，F6 运行当前场景。单元入口有[住一宿](../scenes/one_night.tscn)和[红线](../scenes/red_thread.tscn)。[剧情配置和校验](../story/)与[可复用插件](../addons/)仍独立维护。

## 维护约定

- 顶层同名 GDScript 是现有场景、预加载、继承和命令行使用的稳定入口。它们只继承下方的实现，保留原路径与 UID。编辑逻辑请打开分类目录。旧脚本的类型判断和派生关系依赖这些入口，引用既有类型时沿用原入口。
- 新增独立单元放在 `episodes/<篇名>/`，场景按[单元场景规范](../scenes/episodes/README.md)放在 `scenes/episodes/<篇名>/`。沿用主镇的章节继承 `res://scripts/town.gd`。共用的房屋交互与手记放在 interaction，通用插件不反向依赖游戏脚本。新脚本直接在所属目录创建，不需要额外的顶层入口。
- 离线组装会写入场景与部件，可能覆盖人工编辑。只在需要重建且有备份的副本中使用。运行时调地图可先看 world 和 temple。
- 复测见[测试索引](../tests/README.md)与[复拍索引](../tools/art_validation/README.md)。从工程目录运行 `bash tests/story_suite.sh`。改《红线》另跑 `godot --headless --fixed-fps 60 --script tests/red_walk.gd`，再分别追加 `-- reverse` 和 `-- early`。

## 主镇运行 · runtime
- [residents.gd](runtime/residents.gd) 按调查记录、跨轮记忆和主线进度管理六位亡魂的显现、开关门、交谈与模型加载。[resident_routes.gd](runtime/resident_routes.gd) 提供主镇路点、时段与活动配置。[NPC Behavior System](../addons/npc_behavior/README.md) 统一执行 A* 寻路、跨午夜作息、让行与动作调度。[resident.gd](characters/resident.gd) 用 [Character System](../addons/character_system/README.md) 驱动六人原生动作和脚底接地，复用掌柜表情驱动。
- [survival.gd](runtime/survival.gd) — [三盏阳火](../addons/player_survival/README.md)、声画、追踪、避难及余烬记忆

- [town.gd](runtime/town.gd) 保留主场景生命周期、章节覆盖点和交互入口。独立章节在 `super._ready()` 返回时需要完整的街区与锚点。
- [town_loader.gd](runtime/town_loader.gd) 由菜单管理，桌面新游戏、读档、导演和 XR 共用脚本预热、后台读取与退出回收。不要在工作线程操作场景树。
- [town_setup.gd](runtime/town_setup.gd) 按依赖顺序装配街区、区域、客栈楼梯、静态合批和树木。修改锚点、庭院或光源时先检查组装顺序。
- [town_display.gd](runtime/town_display.gd) 安装 HUD 并在分钟或昼夜提示变化时刷新时间，标签仍归场景管理，供章节和 XR 共用。
- [street_archive.gd](world/street_archive.gd) 读取[街区离线烘焙](../tests/README.md#街区离线烘焙与分区加载)清单。街屋、客栈、旧寺和道路仍以可编辑场景及建造脚本为源。只在 [bake_streets.gd](../tools/bake_streets.gd) 生成运行资源，禁止手改清单和分块。
- [district_stream.gd](runtime/district_stream.gd) 按屋顶和木作单元的包围盒异步预取近景。移动门窗、调查挂点、房间和物理碰撞保持原有生命周期。XR 和角色共用视口的上传预算，避免同时上传。
- [town_visibility.gd](runtime/town_visibility.gd) 缓存固定街区两档网格共用的世界包围盒。整片移动或重建时需重建缓存。门扇、窗扇、调查对象和角色不可并入固定遮挡面。
- [dwellings.gd](interaction/dwellings.gd) 调度室内资源。游戏逐帧调用 `stream`，过门和当前房间优先。读档和拍摄工具需要同步挂载已就绪的资源时调用 `advance`。
- [town_clock.gd](runtime/town_clock.gd) — 昼夜时钟和报时
- [town_audio.gd](runtime/town_audio.gd) — 环境与交互声源
- [arrival_atmosphere.gd](runtime/arrival_atmosphere.gd) — 正式镇山口至客栈的声音、檐帘、客位与黄昏节奏，见[路线规范](../../../docs/design/atmosphere-route.md)
- [discovery_audio.gd](runtime/discovery_audio.gd) — 探索声源、字幕与演出避让，见[试听及触发说明](../assets/foley/town/README.md)
- [house_anomalies.gd](runtime/house_anomalies.gd) — 夜间住户异常，触发条件与复拍见[说明](../../../docs/design/house-anomalies.md)
- [town_atmosphere.gd](runtime/town_atmosphere.gd) — 灯光、潮湿与局部雾

## 角色 · characters
- [掌柜表情](characters/innkeeper_performance.gd) 读取剧情时钟，调用[形态键控制器](characters/innkeeper_expressions.gd) 叠加情绪、口型与眨眼。

- [player.gd](characters/player.gd) — 移动、相机和动作
- [ritual_gesture.gd](characters/ritual_gesture.gd) 与 [ritual_grip.gd](characters/ritual_grip.gd) — 沈照持铃、画符与局部手指权重，见[验收说明](../../../docs/design/taoist-abilities-v1.md)。
- [apparition.gd](characters/apparition.gd) — 亡魂显隐与表现

## 交互与调查 · interaction

- [dwellings.gd](interaction/dwellings.gd) — 房屋出入、住户痕迹与调查信号
- [episodes.gd](interaction/episodes.gd) — 住宅单元故事接入与进度
- [interaction_hud.gd](interaction/interaction_hud.gd) — 操作提示与行路手记

## 街区与地形 · world

- [landscape_builder.gd](world/landscape_builder.gd) — 场景搭建基类
- [old_streets.gd](world/old_streets.gd) — 街屋、道路与地块
- [lantern_walk.gd](world/lantern_walk.gd) — 山口至桥头的固定地标
- [valley.gd](world/valley.gd) — 河谷、山脊与入镇道路
- [street_profile.gd](world/street_profile.gd) — 路面标高与排水
- [paving_contacts.gd](world/paving_contacts.gd) — 路面贴合采样
- [inn_influence.gd](world/inn_influence.gd) — 客栈周边湿润影响

## 旧寺 · temple

- [temple_hillside.gd](temple/temple_hillside.gd) — 山道、高台与寺院环境
- [temple_finish.gd](temple/temple_finish.gd) — 门庭装饰和材质
- [hall_dressing.gd](temple/hall_dressing.gd) — 殿内陈设
- [ruined_temple_preview.gd](temple/ruined_temple_preview.gd) — 独立寺院预览

## 序章 · episodes/prologue
- [return_memory.gd](episodes/prologue/return_memory.gd) — 上轮流水、旧门和住户留牌，见[轮回环境](../../../docs/design/return-memory.md)

- [exploration_director.gd](episodes/prologue/exploration_director.gd) — 探索节奏与事件触发
- [bridge_echo.gd](episodes/prologue/bridge_echo.gd) — 桥面脚印与回声
- [bridge_ritual.gd](episodes/prologue/bridge_ritual.gd) — 桥灯仪式、掌柜与渡牌
- [court_echo.gd](episodes/prologue/court_echo.gd) — 寺院回声
- [inner_bell.gd](episodes/prologue/inner_bell.gd) — 内绳、拓印与轮回

## 第四间客房 · episodes/fourth_room

- [隐门、进出与回应](episodes/fourth_room/room.gd) · [跨轮记忆](episodes/fourth_room/memory.gd) · [验收](../../../docs/design/fourth-room.md)

## 住一宿 · episodes/one_night

- [one_night.gd](episodes/one_night/one_night.gd) — 单元入口与流程
- [evidence_book.gd](episodes/one_night/evidence_book.gd) — 证物查看
- [keeper_encounter.gd](episodes/one_night/keeper_encounter.gd) — 掌柜追赶
- [inn_tea.gd](episodes/one_night/inn_tea.gd) — 客栈茶具和蒸汽
- [yard_lamp.gd](episodes/one_night/yard_lamp.gd) — 庭院灯面预览

## 借伞 · episodes/borrowed_umbrella

- [umbrella.gd](episodes/borrowed_umbrella/umbrella.gd) — 借还、候暮、跟随、敲门和送别。与住一宿共用时钟及入口。场景组件见 [props.gd](../scenes/episodes/borrowed_umbrella/props.gd)。

## 红线 · episodes/red_thread

- [red_thread.gd](episodes/red_thread/red_thread.gd) — 单元入口、事件顺序和手记
- [red_cord.gd](episodes/red_thread/red_cord.gd) — 线索、布样与红结演出
- [red_sounds.gd](episodes/red_thread/red_sounds.gd) — 木声、叩窗与铃声
- [red_silk.gdshader](red_silk.gdshader) — 原路径保留的丝线材质

## 离线组装 · assembly

- [assemble.gd](assembly/assemble.gd) — 镇子与基础部件
- [assemble_east_bank.gd](assembly/assemble_east_bank.gd) — 东岸建筑
- [assemble_night_quarter.gd](assembly/assemble_night_quarter.gd) — 夜间街区
- [assemble_ruined_temple.gd](assembly/assemble_ruined_temple.gd) — 旧寺部件与场景

环境生物由 runtime/town_wildlife.gd 绑定栖地、时钟和玩家，runtime/wildlife_events.gd 只读前轮调查记录。物种、声音与动画在 addons/ambient_wildlife。

导演适配层 [runtime/director_studio.gd](runtime/director_studio.gd) 绑定正式镇、演员与单元预设。通用轨道逻辑归 addons/director_system。

- [《多一步》](episodes/prologue/one_more_step.gd) 由主镇按场景入口挂载。脚步使用 player.foot_contact，显形由 exploration_director 分配空闲时段，视觉位置相对 LanternWalk。通用时序与视线查询见 [Horror Event System](../addons/horror_event_system/README.md)。

### 归门、题字与动物

主镇与正式战役用 `player.begin_return` 处理初入和轮回返镇。短时虚弱只作用于沈照的表情、上身与步态，停步恢复较快，跳跃和 XR 移动保持原值。读档调用 `return_to_gate(town,true)` 清掉瞬时状态，不增加存档字段或扣阳火。施法姿态优先于疲态。

常设牌匾在建镇后用 `world/inscriptions.gd` 按原文设置字形、设色和相对字号。增删牌匾时按[字体说明](../assets/type/boards/README.md)重建子集，保留读向。任务文字与 UI 单独处理。

环境生物共 12 种、32 处栖点。新栖点追加在旧编号之后，保留原种子。主镇所有栖点开启插件局部状态机。渡口蛙群沿末端木板排列，跳水时触发主河水波。灯蛾跟随灯笼挂点和亮度。铃响时由宿主检查室内、八米距离与实体遮挡，鱼、萤火虫、飞蛾和蜘蛛只响应靠近。新增栖点要检查实际街面高度、玩家视线、退路及昼夜显隐，不能只看节点的 visible 属性。
