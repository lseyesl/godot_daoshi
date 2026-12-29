# 组件目录与选型

[返回入口](../README.md) · [按需求复用](reuse.md) · [专项测试](../../prototypes/gui_deng_town/tests/README.md)

本次工作区有 25 个配置启用的编辑器插件、9 个其他模块。表中数字为 plugin.cfg 版本，横线表示不通过编辑器插件注册。点击名称查看说明或实现，末列为工程内的调用、编辑或验证入口。启用编辑器插件不代表主镇逐帧运行它。Terrain3D 需另装，XR Tools 随库提供。路径相对 prototypes/gui_deng_town。

|组件|版本|何时选用|边界与定位|
|---|---|---|---|
|[character_system](../../prototypes/gui_deng_town/addons/character_system/README.md)|2.0.0|角色换模、动作、挂点、步频与脚底IK|不决定目的地。看 characters/townsfolk.tres|
|[npc_behavior](../../prototypes/gui_deng_town/addons/npc_behavior/README.md)|1.0.0|共享路网、时段、让行与动作编排|不写骨骼或存档。看 scripts/runtime/residents.gd|
|[player_survival](../../prototypes/gui_deng_town/addons/player_survival/README.md)|-|阳火、借火与消耗规则|主镇探索适配在 scripts/runtime/survival.gd|
|[story_runtime](../../prototypes/gui_deng_town/addons/story_runtime/README.md)|1.0.0|任务前置、世界状态、字幕、演出序列与存读协调|具体剧情由 story/prologue.tres 等配置|
|[horror_event_system](../../prototypes/gui_deng_town/addons/horror_event_system/README.md)|1.1.0|落脚、目击、随机演出、条件等待与冷却|牌楼见 scripts/episodes/prologue/one_more_step.gd，住宅见 scripts/runtime/house_events.gd|
|[director_system](../../prototypes/gui_deng_town/addons/director_system/README.md)|1.1.0|镜头编排与复拍|使用 scenes/systems/director.tscn，勿用拍摄捷径完成玩家任务|
|[resident_catalog](../../prototypes/gui_deng_town/addons/resident_catalog/README.md)|1.1.0|查住户、物件，从物件创建故事入口|编辑器工具。查场景数据用 tests/resident_catalog.gd|
|[episode_editor](../../prototypes/gui_deng_town/addons/episode_editor/README.md)|1.0.0|编辑、检查和试玩单元故事|编辑器工具，任务运行仍走 Story Runtime|
|[procedural_buildings](../../prototypes/gui_deng_town/addons/procedural_buildings/README.md)|2.5.0|新房体、立面和结构样板|优先试装 examples/architecture/procedural_courtyard.tscn，保留原镇手工件|
|[procedural_roofs](../../prototypes/gui_deng_town/addons/procedural_roofs/README.md)|2.2.0|只改屋顶形式、出檐与瓦面|与房体配合验证 tests/procedural_kit.gd|
|[building_interiors](../../prototypes/gui_deng_town/addons/building_interiors/house.gd)|-|住宅室内、阁楼与室内结构|住户线索仍在游戏层。看 scripts/interaction/dwellings.gd|
|[procedural_paths](../../prototypes/gui_deng_town/addons/procedural_paths/README.md)|2.2.0|道路曲线、铺装与碰撞|不做角色寻路。看 scripts/world/street_profile.gd|
|[procedural_scatter](../../prototypes/gui_deng_town/addons/procedural_scatter/README.md)|2.2.0|按范围和约束散布杂物|关键物证手工定位。看 scripts/world/old_streets.gd|
|[terrain_3d](../../prototypes/gui_deng_town/addons/terrain_3d/../../terrain/README.md)|1.1.0|编辑共享山体高度与区块|先装原生插件。看 terrain/foothills.tscn|
|[procedural_rocks](../../prototypes/gui_deng_town/addons/procedural_rocks/README.md)|1.1.0|山石与岸石生成|核对岸线接地。看 terrain/ridge_dressing.gd|
|[procedural_trees](../../prototypes/gui_deng_town/addons/procedural_trees/README.md)|3.0.0|程序树配方、枝冠和树种试制|正式四树的分级与烘焙另查 scripts/world/masters/README.md|
|[vegetation_wind](../../prototypes/gui_deng_town/addons/vegetation_wind/wind.gd)|-|既有植被风力与着色器|先查 scripts/world/town_trees.gd，避免给自带风动的网格二次位移|
|[river_water](../../prototypes/gui_deng_town/addons/river_water/README.md)|1.4.0|河段、宽度、水面材质和涟漪|河道适配见 scripts/world/valley.gd|
|[procedural_waterfall](../../prototypes/gui_deng_town/addons/procedural_waterfall/README.md)|1.0.0|垂直水帘、落水区、白沫和岸石|见 scripts/temple/temple_hillside.gd|
|[material_library](../../prototypes/gui_deng_town/addons/material_library/README.md)|1.0.0|复用可调材质预设、局部替换|北湖木板 scripts/world/north_lake.gd 与湿石 terrain/stone/wet.gd 已引用|
|[environment_materials](../../prototypes/gui_deng_town/addons/environment_materials/README.md)|-|延续原镇环境材质与共享配色|先查 scripts/world/old_streets.gd，保留已有材质引用|
|[art_style](../../prototypes/gui_deng_town/addons/art_style/README.md)|-|手绘色板、表面换肤和可选画面实验|局部调用 scenes/interiors/room_lining.gd 不代表启用全屏笔触|
|[day_night](../../prototypes/gui_deng_town/addons/day_night/README.md)|2.0.0|天空、太阳月亮和时段光照|由 scripts/runtime/town_clock.gd 提供时间，勿新增第二时钟|
|[weather_system](../../prototypes/gui_deng_town/addons/weather_system/README.md)|1.1.0|降雨、湿润与干燥过程|联动入口见 tests/weather_system.gd，避免直接改剧情状态|
|[environment_influence](../../prototypes/gui_deng_town/addons/environment_influence/README.md)|1.1.0|局部遮雨、湿度与植被影响场|见 scripts/world/inn_influence.gd|
|[local_fog](../../prototypes/gui_deng_town/addons/local_fog/README.md)|1.0.0|有界局部流雾|全镇协调在 scripts/runtime/town_atmosphere.gd|
|[lighting_director](../../prototypes/gui_deng_town/addons/lighting_director/director.gd)|-|随位置与时段混合局部光色及风力|接入 scripts/runtime/town.gd，勿取代剧情灯和拍摄导演|
|[ambient_wildlife](../../prototypes/gui_deng_town/addons/ambient_wildlife/README.md)|1.6.0|12 种动物的觅食、感知、侧飞避人、追近再避让、趋光与安全返回|栖点在 scripts/runtime/town_wildlife.gd，人形作息用 NPC Behavior|
|[ambient_audio](../../prototypes/gui_deng_town/addons/ambient_audio/README.md)|1.1.0|室内外环境底声、区域权重和方向声|见 scripts/runtime/town_audio.gd，音乐播放另走 town_score.gd|
|[audio_horror](../../prototypes/gui_deng_town/addons/audio_horror/README.md)|-|定向惊吓声与环境异常提示|见 scripts/runtime/town_horror_audio.gd，字幕和剧情优先级归游戏|
|[godot-xr-tools](../../prototypes/gui_deng_town/addons/godot-xr-tools/../xr_system/README.md)|4.5.2|上游手柄、抓取、指针和振动能力|保留许可和两项自动加载，项目适配放 xr_system|
|[xr_system](../../prototypes/gui_deng_town/addons/xr_system/README.md)|-|主镇OpenXR、舒适移动、手记、手柄与校高|仅显式进入。看 scripts/runtime/pcvr.gd|
|[art_debugger](../../prototypes/gui_deng_town/addons/art_debugger/views.gd)|-|拍摄时看线框、法线、覆盖和树木分级|仅诊断，不将调试材质写回场景|
|[art_validation](../../prototypes/gui_deng_town/addons/art_validation/README.md)|1.0.0|基准复拍、差异、性能筛查和几何检查|由 tools/art_validation/capture.gd 接入，风格仍需人工签审|
