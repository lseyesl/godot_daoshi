# 《归灯镇》序章 · 小镇模块原型

[场景索引](scenes/README.md) · [游戏脚本索引](scripts/README.md) · [示例索引](examples/README.md) · [测试索引](tests/README.md) · [美术复拍索引](tools/art_validation/README.md)

当前采用范围、插件选用、规范和已知问题见[统一入口](../../docs/README.md)。下文保留各阶段的工程说明。

用 Godot 4.7.2 导入这个目录的 project.godot，按 F6 运行已打开的场景，或按 F5 运行项目。首次导入需要处理沈照的 GLB 贴图。

- F1 或手柄 Start 打开「行路手记」，暂停游戏并查看当前目标和操作。再次按原键、Esc 或手柄 B 返回。阅读信物时请先收起信物。左上角目标更新后显示约 8 秒，靠近可交互对象时显示菱形标记和按键。追逐中红色提示会先说明避险方法，出现「贴符定身」时才可贴符。
- 入夜后，可在街巷或家中靠近已显现的[六位亡魂](../../art/characters/townsfolk/README.md)，按 E 或手柄 X 交谈。入夜、深夜和将晓答话不同。再次按键可提前听答或告辞。
- 键鼠可用 WASD 移动，按住 Shift 跑，Space 跳，鼠标控制右肩镜头，方向键左右转灯，E 调查、挂灯和摇铃，R 重置，Esc 释放鼠标。
- 手柄可用左摇杆移动，右摇杆控制镜头。按住 LB 跑，A 跳，十字键左右转灯，X 调查、挂灯和摇铃，View 重置。PlayStation 手柄对应 L1、×、□、Share 或 Create。游戏按最近使用的设备切换按键提示，手柄提示使用 Xbox 键名。
- [材质库 1.0](addons/material_library/README.md) 在编辑器底部。F6 运行 `examples/materials/material_gallery.tscn` 查看图鉴，`examples/materials/material_courtyard.tscn` 查看双区院落。院落内 R 切雨、A 切老化、M 看影响图、N 切昼夜。见[验收记录](tools/art_validation/material_library.md)。
- 从主街进入客栈取账簿，沿客栈南侧窄巷进后院，在杂物棚找到字条和旧灯笼，再到桥头挂灯。也可从客栈后门进后院、越过石桥探路。
- 四个新增插件可在项目设置的插件页管理。打开 `examples/architecture/procedural_courtyard.tscn` 按 F6 查看独立组合示例，选中 House、Roof、Lane、Scatter 修改参数。各插件目录内的 README 说明尺寸、碰撞及限制。执行 `godot --headless --script tests/procedural_kit.gd` 复测。
- 原始模块存放在 scenes/world/town/town.tscn。正式布局由 scenes/world/town/inn_quarter.tscn 和 scripts/world/old_streets.gd 组成，在 scenes/parts 中按文件名选择独立模块并放入场景。对路、墙和梁柱等主体优先使用 0.25 m 网格吸附。建筑标准为 3 m 开间、1.5 m 半开间、3 m 楼层。每块墙的 +X 沿跨度由左到右，+Y 向上，+Z 朝外。临街民居、铺面和客栈都引用该模块库。
- 仅在替换整套 Blender 导出时，使用随包提供的 town-kit.glb、town-recipe.json 和 scripts/assemble.gd 执行下方命令重建 parts 和 town 场景。通过 Godot 编辑器改过的生成场景应另存。

东岸新增茶铺、粮仓、望河亭和集市门。建筑可从 scenes/buildings 独立拖入场景，组成它们的梁柱、墙件和屋顶仍可在 scenes/parts 内单独使用。新增的河柳、黑松、银杏、枯槐和街巷道具也放在 parts 中。scenes/world/town/east_bank.tscn 保留旧岸线布局供查阅。

```sh
godot --headless --path . --script scripts/assemble.gd
godot --headless --path . --script scripts/assemble_east_bank.gd
```

本版包含可进入的客栈首层和后院。客栈二层、街边民居和铺面以外观为主，桥头取渡牌后，夜间可上旧寺，在院内回声结束后去西鼓亭还槌，再到东钟亭拓印、牵内绳回返。普通晨钟保留任务。

沈照的人体基于 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。

## 东岸山径与破败寺院

从南口绕过更楼，到客栈前沿封门铺向西折回桥头。过桥向南，绕过染坊到山脚。西街在标高 0 至 6 米间逐级上升。北面的井巷连到高巷，东岸有渡口和水磨两条回路。47 个建筑地块包括保留的客栈及纸扎铺。为容纳可进入的工作间，纸扎铺与 30 号地块互换，船棚改在东岸。其余铺面和民居以外观为主。

上山主线从东街起，水平展开约 179 米。先过溪桥和竹林，半山亭朝东北可见两级瀑布。穿过坟地和栈道，沿北侧石脊至听瀑台后南折，再登石阶到标高 32 米的旧寺。原寺院整体平移，院墙和山门保持原有相对位置。旧山径 GLB 仅供参考。

### 街屋尺度和铺装

沈照的身体网格高约 1.78 米。单开间民居的门板从原型的 1.75 米调整到 2.14 米，临街面至少 4.46 米。门窗随街道方向布置，屋檐和河岸的避让由 tests/terraces.gd 校验。桥位两岸间距由 7 米增至 9.2 米，渡口和南段向外展宽。桥面、桥栏、桥台和护岸共用 terrain/terraces.gd 中的 banks 函数。

街面用扫描石块，山路以分块石阶为主，保留跨溪木桥和架空栈道。踏步单级高差不超过 16 厘米，行走碰撞使用连续坡面。详见[石材来源和投影尺度](terrain/stone/README.md)。瀑布按抛落轨迹分股，水花由粒子生成，潭面泡沫与昼夜亮度同步。

### 修改布局

- 第二版街区与河网、第三版山路控制点编入 terrain/plan.gd。运行时无需外部规划文件。仓库内可运行 `python3 tools/sync_terraces.py` 从 docs/level 重建该资源与客栈场景。同步前备份手改内容。
- 地形改动须备份 terrain/regions 后运行 `godot --headless --script terrain/bake.gd -- --replace`。路面和景物在运行时组装，编辑器静态视口中只会显示预置部分。
- `godot --headless --fixed-fps 60 --script tests/terraces.gd` 检查八条支巷、客栈、纸扎铺、渡口、调查挂灯、鬼影及三处观瀑机位。采样检查物理射线和镜头视锥，不计算雾、非碰撞植被或透明度。

## 归灯镇河街夜景

全镇采用低照度冷色夜景，河道保留低雾，客栈和渡口用不同强度的暖灯定位。新增更楼、可进入的纸扎铺、渡口候船棚和两栋封门民居。新建筑单独保存在 `scenes/buildings/`，可用 `scripts/assemble_night_quarter.gd` 重建。

## 晨钟暮鼓

白天可以进屋查物。暮鼓后，调查过的物件或主线进度会引出[对应的亡魂](../../art/characters/townsfolk/README.md)。他们从家中出发，深夜换区，反复做一件没做完的事。凌晨三点起分批走回家，晨钟响后只留下物件。

场景从 16:00 白天开始，一个昼夜约 6 分钟。18:00 旧寺前院西侧的鼓亭响暮鼓，进入黑夜。06:00 东侧的钟亭响晨钟，隐去所有亡魂及其伴生灯光。两座亭沿入寺中轴相对，从山门往里看右钟左鼓。破瓦顶保留钟鼓上方的遮蔽，缺瓦处露出木椽。右上角显示时辰与昼夜，靠近钟亭或鼓亭能听到更清晰的报时声。两段报时均使用 CC0 录音。 [音效来源与许可证](assets/time/README.md)

## 小镇与旧寺的鬼影

- 纸扎铺女匠在铺内工作台旁显形。从背巷的铺门往里看，仍可遇见纸偶残影。
- 渡口船工出现在候船棚的木板上。河灯游魂仍沿旧渡口旁的河面漂走。
- 旧寺守殿人从西侧残碑院走过，沿用适配到新骨架的巡走动作。
- 桥头掌柜站在桥边原来等灯的位置，调查线索和挂灯流程沿用原场景。

只有黑夜才会出现亡魂。除未超度的桥头掌柜在夜间一直等灯，其余鬼影每夜可遇见一次，玩家需靠近并且让它们进入第三人称视野，墙体会遮挡视线。白天可以继续调查和挂灯。

角色的游戏版 GLB 在 `assets/spirits/`。亡魂材质使用模型的原贴图，再叠加各自的雾色与显形效果。出场点在 `scenes/systems/town_apparitions.tscn`，桥头掌柜在 `scenes/main.tscn`。

## 序章音效

石板路和石桥、木地板和渡口等候亭、碎石山径分别使用不同脚步。跳起和落地跟随脚下材质，走跑时可听见衣摆和腰带。三件调查物与桥头挂灯各有自己的声音。白天鸟声与夜间虫声平滑切换，河水按距离衰减，客栈、纸扎铺和旧寺殿内会压低户外声。六处亡魂各有现身提示和贴身声，短暂显现的五处另有消退声，清晨停止亡魂声音。 主菜单「声音鉴赏」可试听 128 段配乐和 110 条音效，内含剧情提示。详见[游戏音频和实录](../../docs/design/audio-comfyui/README.md)。

## 暮鼓 · 山谷灰盒

从主场景运行。外圈山体、河谷、南侧支流和入镇古道由 `scripts/world/valley.gd` 在运行时生成，编辑器中的原始街区与地形 GLB 保持原样。镇碑朝南，过第一座桥到镇门，再沿主街到原来的挂灯桥。第一次进入镇南街区前，游戏时间最晚停在 17:30，之后恢复完整昼夜循环。深水及越界回到最近的稳定地面，保留调查进度。

- 扩建时先修改 `margin()` 中各区边界。新区域与老区取最小值，山体、林带及越界检查共用同一个边界。默认 Godot +X 向东，-Z 向北。
- 南路中心由 `lane()` 定义，路面高度由 `grade()` 定义。支流在 Z=32 至 39 米之间，桥宽 2.5 米。镇内旧河道保持原宽，上下游从 Z=-51 和 15 米处接出。
- 溪桥标高 3 米，旧寺根节点位于 (129, 32, −27)。山门前 2.5 米为原有寺院台基外沿。
- 修改后运行 `godot --headless --fixed-fps 60 --script tests/valley_route.gd`，自动检查从山口跑至前院的路线、暮鼓时段、落水与四面越界恢复。测试需要先完成资源导入。

本阶段只封闭地形。镇外山口暂由岩壁封住，尚未连接终章回返和信件事件。

## 程序化树木

在编辑器打开 `scenes/previews/procedural_tree.tscn`，选中根节点，在检查器切换山松、枯槐、垂柳、银杏。修改 Tree Seed 重新长出枝干和树冠，修改 Colour Seed 仅改变树皮和叶色。Distant 为远景简模，树根延伸到地面以下以适应坡面。单树预览不含碰撞，放置时可按需要另配。

在 `scenes/main.tscn` 选中 Valley，展开 Procedural Trees。这里修改的参数在重新运行场景时生效。

| 参数 | 默认值 | 作用 |
|---|---:|---|
| Forest Seed | 93712 | 古道与山坡的分布、树形和初始颜色。镇内固定树位只换外观 |
| Colour Seed | 212 | 只改色，保留位置和形状 |
| Ridge Density | 1 | 山坡采样密度，范围 0–2，不影响古道 |
| Dead Fraction | 0.22 | 古道旁枯槐出现概率，范围 0–1 |

近景树使用独立网格。山坡复用 8 种简化山松，按树型和空间分区批量绘制。街区使用独立地基碰撞，古道使用树干碰撞。登山路沿线另有竹林与山松。运行 `godot --headless --script tests/tree_generator.gd` 检查四个树种的种子复现、独立换色和预览刷新。

## River Water · 动态河道

插件安装和参数见 [插件说明](addons/river_water/README.md)。主场景运行时由 Valley 生成 MainRiver 和 SouthFork，替换原有静态河面。TempleHillside 将山溪分为三个水段，以 14 米和 10 米的水帘相接。普通水段使用同一个着色器，各自有独立流速、波幅和光照参数。独立编辑旧街区时仍会看到静态占位水面。

运行 `godot --headless --script tests/river_water.gd` 检查网格、宽度曲线、实例隔离、暂停、逆流和冲击。镇内深水触发恢复前会在落水点产生涟漪。恢复位置由场景脚本控制。

## Terrain3D 山体与程序化山石

新检出后首次打开项目前，运行 `python3 tools/install_terrain3d.py` 安装固定版本的官方原生扩展。见 [地形编辑和独立场景操作](terrain/README.md)。主场景 Valley 的 Use Terrain 3D 默认启用。取消勾选会回退到粗网格。新地形从预烘焙区块读取，保留原有镇内建筑、溪桥、旧寺、昼夜与越界恢复逻辑。修改地形后运行 `godot --headless --fixed-fps 60 --script tests/valley_route.gd` 检查通行。

## 镇口至廊桥样板路线

从南边石碑沿石灯进入牌坊，沿坡过旧摊棚和红绳老槐，穿巷到河边客栈。首次调查账簿会触发一次门槛脚步事件。玩家可继续移动、转向或调查，不改变原有三件线索和桥头挂灯条件。重开后可再次触发。

按 Q 或手柄 RB 切换镜头所在肩侧。镜头在客栈、入镇巷道、山间和奔跑时平滑调整。晨雾和暮色根据原时钟连续变化，钟鼓和鬼魂仍以 06:00、18:00 为分界。场景使用 GL Compatibility。街屋墙面材质及来源见 [assets/weather](assets/weather/README.md)。

地标与路缘在 scripts/world/lantern_walk.gd 中生成。tests/terraces.gd 检查入店、换肩、账簿触发次数、灯光复原、原有交互和观瀑视线。仓库内设计文档位于 docs/art/guide/README.md。

## 夜访旧寺与回返

收齐线索到桥头挂灯，入夜后转灯、摇铃并拾取渡牌，再于夜里穿过旧寺内门。脚步和鼓声平息后，到西鼓亭归还鼓槌。到东钟亭的两张纸签前移动，交互提示随站位变为“拓下四人的姓名”或“拓下那一夜的口供”。选定后再次按调查键牵动内绳。日常晨钟保留进度，内绳会让沈照回到山口。信背记录保留至重启场景或退出程序。

可用 `godot --headless --fixed-fps 60 --script tests/inner_bell.gd` 验证两个分支，用 `godot --headless --fixed-fps 60 --script tests/temple_walk.gd` 验证前院往返。用 `godot --audio-driver Dummy --script tools/art_validation/bell_replay.gd -- "${TMPDIR:-$PWD}"/inner-bell` 导出五张演示图。

## 建筑与屋顶 2.0 样板

打开 `examples/architecture/abandoned_inn.tscn` 编辑双层废弃客栈。使用 `examples/architecture/inn_walk.tscn` 按 F6 实走，进入正门沿右墙上楼，Q 换肩，R 回街口，Esc 释放鼠标，单击重新捕获。样板与主线地图独立。默认主工程 F5 仍进入归灯镇。

```sh
godot --headless --fixed-fps 60 --script tests/inn_kit.gd
godot --resolution 1280x800 --script tools/art_validation/inn_kit.gd -- "${TMPDIR:-$PWD}"/inn-kit
```

第二条需显示器。图 0～4 依次为悬山、硬山、歇山、庑殿、攒尖，5～9 为门面、楼梯、近檐、夜景和肩后。插件说明见 addons/procedural_buildings 与 addons/procedural_roofs。

## 道路与散布 2.0

客栈外增加同层交叉口、渠岸、石阶和平台。F6 运行 examples/architecture/inn_walk.tscn，从门口向外到路口，朝世界 +X 登阶，沿 -X 到渠边。编辑 examples/architecture/abandoned_inn.tscn 的 Street、Lane、Canal 和 Inn，观察同级散布节点留出净空。道路参考第 3 物理层地面，跨层道路请关闭 join_paths。

```sh
godot --headless --fixed-fps 60 --script tests/street_kit.gd
godot --resolution 1280x800 --script tools/art_validation/street_kit.gd -- "${TMPDIR:-$PWD}"/street-kit
```

## 环境影响 1.0

在 examples/architecture/abandoned_inn.tscn 选择 Influence，调整 Rain、Bank Reach 和 View，移动子节点改变积水或遮雨位置。材质和苔藓共享影响图，参考 addons/environment_influence/README.md。旧镇保留原有区域参数，复用排水沟栅格化函数。

```sh
godot --headless --fixed-fps 60 --script tests/environment_influence.gd
godot --resolution 1280x800 --script tools/art_validation/influence.gd -- "${TMPDIR:-$PWD}"/field
```

## 天气样板 1.0

运行 examples/architecture/inn_walk.tscn，按数字键 1、2、3 或手柄十字键左、下、右选择停雨、小雨、大雨。默认雨势从零逐渐升至 0.66。进屋听屋檐雨声，去水渠看雨纹，在门外停雨观察积水逐渐消退。样板设置全量润湿 14 秒、干燥 38 秒。主镇默认天气保持原状。详见 addons/weather_system/README.md。

```sh
godot --headless --fixed-fps 60 --script tests/weather_system.gd
godot --resolution 1280x800 --script tools/art_validation/weather.gd -- "${TMPDIR:-$PWD}"/rain
godot --resolution 896x560 --script tools/art_validation/weather.gd -- "${TMPDIR:-$PWD}"/rain-frames movie
```

后两条需要图形显示。movie 输出每秒 8 帧共 96 张画面，压缩了天气变化时间。测试画面隐藏角色，独立实走工程中角色可操作。

用 `godot --headless --script tests/weather_close.gd` 模拟播放雨声时正常关窗。Godot 4.7.2 的 --quit-after 会直接终止场景，绕过关窗信号，在音轨播放期间可能输出资源占用警告。正常关窗会先停止音轨，等待混音器释放后退出。

## 程序化瀑布 1.0

旧寺上瀑、下瀑沿用溪流控制点和昼夜调色，水帘由 addons/procedural_waterfall 生成。岸石生成后重新计算撞击点。主镇保留原天气，独立样板使用 Weather System 1.1 展示雨势变化。运行 examples/environment/waterfall/waterfall.tscn，按 1、2、3 或手柄 X、Y、B 切换雨量，空格或手柄 A 看撞岩近景。参数限制见 addons/procedural_waterfall/README.md。

```sh
godot --headless --fixed-fps 60 --script tests/waterfall.gd
godot --resolution 1280x800 --script tools/art_validation/capture.gd -- "${TMPDIR:-$PWD}"/town-falls falls upper pool day-night
godot --resolution 1120x700 --script tools/art_validation/waterfall.gd -- "${TMPDIR:-$PWD}"/falls
godot --fixed-fps 8 --resolution 896x560 --script tools/art_validation/waterfall.gd -- "${TMPDIR:-$PWD}"/falls-frames movie
```

## 局部流雾与主镇环境

[Local Fog System 1.0](addons/local_fog/README.md) 可独立使用。按 F6 运行 `addons/local_fog/demo/local_fog.tscn`，空格开关雾，F 冻结，R 重放，Q 切档。主镇的雾区、灯火与石材响应由 `scripts/runtime/town_atmosphere.gd` 协调。近处客栈投影通过场景根节点 Porch Shadows 在启动前选择，默认关闭。见[复测记录](tools/art_validation/local_fog.md)。

## 昼夜与天象 2.0

主镇沿用 TownClock 的六点晨钟、十八点暮鼓。DayNightSky 接收时刻与山地权重，统一生成天空、太阳、月亮、环境光、方向光和雾，随后由 lighting_director 应用区域与轮回色调。主镇保留默认天气。

运行 examples/environment/day_night/day_night.tscn，数字键 1～4 或手柄十字键左、上、右、下切换时段，R 或 Y 切换雨势，空格或 A 切换速度。F 冻结相位，T 停时，H 切换 HDRI，M 切月相，L 预览闪电，C 切档。主镇默认标准程序化，保留颜色环境光。见[插件说明](addons/day_night/README.md)及[验收和复拍](tools/art_validation/sky_v2.md)。

```sh
godot --headless --fixed-fps 60 --script tests/day_night.gd
godot --headless --fixed-fps 60 --script tests/day_night_v2.gd
godot --headless --fixed-fps 60 --script tests/terraces.gd
godot --headless --fixed-fps 60 --script tests/inner_bell.gd
godot --resolution 1280x800 --script tools/art_validation/capture.gd -- "${TMPDIR:-$PWD}"/sky-town bridge upper four-times
godot --resolution 1120x700 --script tools/art_validation/day_night.gd -- "${TMPDIR:-$PWD}"/sky-sample
godot --fixed-fps 8 --resolution 896x560 --script tools/art_validation/day_night.gd -- "${TMPDIR:-$PWD}"/sky-frames movie
```

## 区域环境音效 1.0

主镇使用 AmbientMixer。按角色脚底上方 1.4 米判断房间和音源距离，鸟鸣与虫鸣跟随 TownClock 的白天和黑夜平滑切换。客栈、纸扎铺和大殿共享室内底声，河流、溪水、竹林风与两段瀑布保留空间定位。钟鼓、亡魂、脚步、交互声和内院回声保持独立。

运行 examples/audio/ambient_audio.tscn 自动试听，左右移动，确认键切换昼夜，取消键恢复自动。编辑器配置见 addons/ambient_audio/README.md。录制前创建输出目录。

```sh
godot --headless --fixed-fps 60 --script tests/ambient_audio.gd
godot --headless --fixed-fps 60 --script tests/art_validation.gd
godot --fixed-fps 12 --write-movie "${TMPDIR:-$PWD}"/ambient/walk.png res://examples/audio/ambient_audio.tscn -- --record-walk
```

## 技术美术验收 1.0

打开底部“技术美术验收”，默认机位 bridge upper，选择昼夜或四时段。先“保存新基准”，改动并保存后再“运行验收”。机位清单见 tools/art_validation/capture.gd 的 VIEWS。勾选性能采样后主镇使用 1920×1080，每机位每时段预热 8 帧、采样 30 帧。普通模式使用 1280×800。结果在 user://art_validation，详见 addons/art_validation/README.md。

主镇检查岸树根部、瀑布岸石和山崖底环、同层屋顶投影与 Terrain3D 分区边界。边界在 X 或 Z 为 0 的两条线上每米取一组，两侧各偏移 2 毫米，跳过非地形碰撞，分别核对与边线插值的高差，达到 5 厘米即标记。未登记模型和局部材质仍需人工比对。原有命令行参数和跨渲染器 audit.py 保留。

```sh
godot --headless --script tests/art_review.gd
godot --resolution 1280x800 --script tools/art_validation/capture.gd -- "${TMPDIR:-$PWD}"/art-base bridge upper day-night review=
godot --resolution 1280x800 --script tools/art_validation/capture.gd -- "${TMPDIR:-$PWD}"/art-after bridge upper day-night review="${TMPDIR:-$PWD}"/art-base
```

## 序章事件导演

`scripts/episodes/prologue/exploration_director.gd` 在游戏层协调账簿回声、桥灯、水边与纸扎铺亡魂、内院回声和轮回。时钟与调查目标仍沿用原来的控制器。事件期间可以转身、离开或继续任务。

- 白天可调查账簿、后院字条和旧灯笼并挂灯。入夜后等暮鼓与回声结束，贴近灯钩。方向键或手柄十字键左选山路，右选桥面。按 E 或手柄 X 摇铃。挂灯和靠近都不会自动触发。
- 默认朝桥。铃声被闷住，掌柜扯绳，灯光渐暗，七个湿鞋印停在桥缝前。演出结束后可原地转灯重试。演出期间走远超过 8 米或天亮也保留挂灯和朝向。
- 朝山路摇铃，听清亮铃尾，脚步转向桥外的石路。掌柜收手、消散，客栈留下退房印。灯下渡牌需另按调查键拾取，可留到白天或次夜。此轮掌柜不再出现。拾取后日志指向东岸渡口，接近船工位置后提示旧寺。渡口章节暂未接入，取牌即开放还槌。
- 其他亡魂先检查距离、视野和遮挡，同一时刻只安排一个短暂显形。两者同时可见时，拿到字条会让女匠优先于纸人，挂灯后船工优先于水面灯影。显形结束间隔四秒。剧情期间暂停环境随机异响，风、水和虫鸣保留。
- 紧张度随夜间调查、回声和显形升高，结束后逐渐回落，由现有区域调色控制器应用。晨钟不重置调查进度。旧寺牵绳回返后，选姓名的桥柱留下四张浅色名签，选口供则留下一张朱红纸签。只保留本次运行中最近一次拓印。
- 手铃由 `scripts/episodes/prologue/bridge_ritual.gd` 合成两种衰减包络。脚步、木响和盖印复用现有音源。

```sh
godot --headless --fixed-fps 60 --script tests/bridge_ritual.gd
godot --headless --fixed-fps 60 --script tests/exploration_director.gd
godot --resolution 1280x800 --audio-driver Dummy --script tools/art_validation/bridge_replay.gd -- "${TMPDIR:-$PWD}"/bridge-shots
mkdir -p "${TMPDIR:-$PWD}"/bridge-movie
godot --fixed-fps 10 --write-movie "${TMPDIR:-$PWD}"/bridge-movie/bridge.png --script tools/art_validation/bridge_replay.gd -- "${TMPDIR:-$PWD}"/bridge-movie movie
```

复拍工具使用主场景和真实事件逻辑，直接设置线索与时刻，隐藏角色和常规界面。演出视频采用前推的检查机位，正常游玩保留第三人称操控。纸签对照通过两次模拟回返拍摄。

## 角色换模

F6 打开 [角色试装台](examples/characters/character_swap.tscn)，左右选择沈照、掌柜、船工、女匠或守殿人，上下切换动作，M 或手柄 Y 切换原版与短步动作库，空格暂停，鼠标拖动转身。角色配置位于 `characters/`，详见 [Character System 2.0](addons/character_system/README.md)。运行时调用 `player.switch_profile(profile, motion)` 或 `player.switch_motion(motion)`，四名人形鬼魂通过 `visual.switch_profile(profile)` 换模。角色外观选择不写入跨进程存档。

## 剧情运行时

独立插件见 [Story Runtime](addons/story_runtime/README.md)，[架构计划](../../docs/architecture/story-runtime.md)。在工程根目录执行 `godot --headless --fixed-fps 60 --script tests/story_runtime.gd` 验证场景挂点、状态作用域和夜间回门。

序章资源在 `story/prologue.tres`，默认允许取牌后直接归还鼓槌。清空 optional_goals 后需要先到渡口。任务验证见 `tests/story_quests.gd`。

玩家输入使用 request_interaction，演出及测试可直接调用 interact。方向选择使用 turn_hill、turn_bridge。亡魂使用 actor_id，灯笼绳头使用 socket_id=cord。可动机关在根节点加 story_dynamic 元数据以退出静态合批。

演出资源在 `story/presentation.tres`。修改 tracks 的 at 调节转灯演出，保持既有事件顺序。beats 对应七个桥面脚印、四次内院声响和账簿的两声脚步及结束点。phase_lock 和 dawn_lock 分别控制暮鼓和晨钟后的保留时间，单位为秒。字幕按内绳、桥灯、账簿、内院的优先级调度。玩家离开或天亮会取消尚未完成的桥灯演出。

区域与恢复见 `tests/story_regions.gd`。移动客栈时请同时移动 inn.room 标记。纸铺和正殿直接跟随建筑。安全点按进镇前、进镇后、掌柜离开后三阶段筛选。新封路需要向 Valley.checkpoints.exclusions 登记封闭体积。

### 存读与验收

主场景提供 `save_game("user://slot1.bin")` 和 `load_game("user://slot1.bin")`。前者返回 Error，后者返回 bool。脚本主动调用，默认无新菜单或自动写盘。存档保存已提交的任务、线索、时钟、灯与渡牌状态、鼓槌和拓印、轮回及记忆，读档从入口继续。演出瞬间、角色外观和精确站位不入档。拉铃、降绳和回门过渡期间拒绝操作。不兼容版本或无效进度保留当前场景。

初始化检查见 `story/validate.gd`。增加新的事实类型或事件处理器时同步维护该文件和 `scripts/runtime/town.gd`。序章支持配置已有目标和前置规则，新增交互行为仍需接入对应脚本。

在工程目录执行 `godot --headless --import`，然后执行 `bash tests/story_suite.sh "${TMPDIR:-$PWD}"/gui-deng-checks`。需要 Bash、GNU timeout 和 Godot 4.7.2。脚本逐项检查退出码与错误日志，输出目录可自选。单独运行 `godot --headless --fixed-fps 60 --script tests/story_walk.gd` 可验证默认地图连续两轮实走。改动路网时需更新测试中的路径和预期目标，不能用任务状态写入绕过路线。

## 《借伞》与《住一宿》交错试玩

打开 `scenes/one_night.tscn` 按 F6。在纸扎铺正门旁找一张练字纸，或从客栈檐下两把伞开始。按 E 或手柄 X 调查。借走缺角伞后，可在附近石面试敲，也可随时放回。沿入镇街回到系着布条的老槐下，可以独自等到天黑。留意停步之后的声音和水印。

F1 或 Start 查看行路手记。夜里背伞靠近侧门，J 或手柄 Y 翻看练字纸，E 或 X 用伞柄回应。也可以先听再决定，送别后或下一轮仍能回到侧门补读。敲错可以原地重试。完成或暂停这篇后，收齐客栈证物，去门槛或桥钩唤掌柜。两篇都没有强制的先后顺序。用内绳归门保留已读练字纸和送别结果。R 会重开整个场景。

## 《住一宿》试玩

打开 `scenes/one_night.tscn` 按 F6。F5 从正式菜单进入游戏。两个入口共用地图和角色。

1. 在山口按 J 或手柄 Y 拆信。左右键或十字键翻页，再按 J、Y 或 Esc 收起。阅读暂停游戏，已拿到的证物可以重读。
2. 进镇后去柜台和后院找齐账簿、字条、旧灯笼。顺序不限。也可以先到桥钩按 E 或手柄 X 察看焦痕，按 J 或 Y 翻阅纸角。拿到旧灯后再读纸角，看看两者有什么联系。纸角不计入三件必需证物。时间最迟停在 17:50。
3. 回客栈门槛或桥钩按 E 或手柄 X 候暮。听完暮鼓、脚步和掌柜的问话，挂灯并朝山摇铃。掌柜离场后时间恢复流动。
4. 沿用序章的渡牌、旧寺与回门流程。第二轮读信时会留下上一轮选择的拓印。

暮鼓落下，掌柜会从客栈走向桥头。他喊沈照时，回头看他会引起追逐。近身面对掌柜按 E 或手柄 X 贴符，也可以绕到墙后。若被抓住，保留证物并回到候暮位置。

在后院拿到旧灯后，站在原灯位附近用左右方向键或手柄十字键试转亮面。观察两侧墙面上的光斑，听完第三步再换方向。两边都试过后，翻到旧灯笼页查看沈照的对照笔记。离开和中断都可以回来再试，挂灯继承最后一次试灯方向。朝桥摇铃会出现湿脚印，灯仍挂在原处，转向山路再摇铃即可送别掌柜。

在工程目录运行 `godot --headless --fixed-fps 60 --script tests/one_night.gd` 检查输入与时序。运行 `godot --headless --fixed-fps 60 --script tests/story_walk.gd -- chapter` 实走两轮。两项已纳入 story_suite。需要复拍时使用支持图形输出的环境执行 `godot --resolution 1280x800 --fixed-fps 30 --script tools/art_validation/one_night.gd -- "${TMPDIR:-$PWD}"/one-night`。截图脚本直接布置证物和桥头机位，路线验证以实走测试为准。

用同一命令替换脚本为 `tools/art_validation/encounter.gd` 可以复拍茶碗、门槛、抬腕、贴符和两侧投影。取到第二件证物后，回柜台可看到茶碗冒出热气，入夜后消散。

## 原镇街屋和路基

- 运行主场景查看。45 栋封闭建筑由 `scripts/world/old_streets.gd` 按地块组装。手工客栈、纸扎铺和渡口候船棚沿用原场景。封闭房屋仍用整体碰撞，不可推门进入。
- 可分别打开 `scenes/parts/joinery/door.tscn` 与 `window.tscn`。局部 −Z 朝街，原点对准门槛或窗洞下沿。洞口分别为 1.36 × 2.24 米和 1.22 × 1.26 米。在检查器的 Style 选择素门、镶板门、封门，或纸窗、菱格窗、破纸窗、木板窗。运行时按地块用途、楼层和破损等级选择样式，复用构件再按 22 米分区合并静态网格。只把相同材质、相同剔除方式的构件合在一起。
- `scenes/parts/joinery/street_roof.gd` 接收含檐口的地块宽深，单边退墙 0.36 米。屋顶和山墙共用坡面函数，破损只影响瓦片。别对整栋建筑做非均匀缩放。
- 镇内石板与南路在 Z=24 米接合。路面通过 `scripts/world/street_profile.gd` 获取地形插值。装饰用的路缘和落叶按 `scripts/world/paving_contacts.gd` 读取最终路面三角形。先生成 Terraces/Paving 再生成 LanternWalk，不要把路缘单独抬高。临河路段保留设计标高，路基侧面接入岸坡。土壤贴图、来源和着色器见 `terrain/soil/`。
- 在工程目录运行 `godot --headless --fixed-fps 60 --script tests/street_fit.gd`。去掉 `--headless` 可同时检查三张贴图绑定。复拍用 `godot --resolution 960x600 --fixed-fps 30 --script tools/art_validation/streets.gd -- /tmp town`。

### 街屋立面与灯火

- `scenes/parts/joinery/street_roof.gd` 的 `form_for` 按地块选双坡、马头墙、阁楼高窗或高脊起翘。生成器默认形制仍是双坡。运行 `godot --resolution 960x600 --fixed-fps 30 --script tools/art_validation/roof_catalog.gd -- /tmp` 可单独导出四张同尺寸瓦顶图。
- `frontage.gd` 以正立面墙脚为局部原点。房屋先收集地块，再选择挑出距离。增加木廊或雨棚时先检查邻屋与已占区域。装饰静态合批，门前石阶单独带碰撞。排水沟为表现用模型，无水流模拟。
- 生活痕迹按用途布置。封门铺有封条，染坊有褪色布，沿街木架上留有陶器和捆扎旧册。物件不带任务交互。改布局时同时复查染坊的院墙挂布和取景点。
- 17 盏街灯使用独立于任务道具的灯纸材质。`scripts/runtime/town_atmosphere.gd` 根据时钟调节灯纸、局部光源和少量窗后透光。保留客栈熄灯及桥头仪式逻辑。复测 `tests/town_atmosphere.gd`、`tests/street_fit.gd` 与 `bash tests/story_suite.sh`。
