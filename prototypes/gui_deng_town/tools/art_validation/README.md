# 技术美术复拍索引

从 [工程根目录](../../README.md) 运行，使用图形显示，先导入资源。下表链接指向实现。旧路径如 `tools/art_validation/capture.gd` 仍然可用，编辑器沿用原入口。示例入口见[场景索引](../../examples/README.md)。

## 如何复拍

默认在 `--` 后传一个预先建好的绝对输出目录，通常输出 PNG。表中注明了额外参数和例外。常规检查建议 1280×800、固定 60 FPS。前后对比应使用相同引擎、渲染器、分辨率、时段和机位，分开保存每次的输出。

```bash
out=$(mktemp -d)
mkdir -p "$out/base" "$out/after"
godot --fixed-fps 60 --resolution 1280x800 --script tools/art_validation/capture.gd -- "$out/base" bridge day-night review=
godot --fixed-fps 60 --resolution 1280x800 --script tools/art_validation/town/capture.gd -- "$out/after" bridge day-night "review=$out/base"
python3 tools/art_validation/compare.py "$out/base" "$out/after" "$out/diff"
```

[compare.py](compare.py) 比较两组相同机位并生成差图和 metrics.md。[audit.py](audit.py) 依次接收 Compatibility、Forward+ 和输出目录，检查指定十机位四时段矩阵。两者需要 Pillow。

## 主镇与路线

- [town_overcast](environment/town_overcast.gd) — 正式主场景六处玩家视角正午与午夜，输出 12 张 PNG 及 views.json。运行 `godot --resolution 1280x800 --fixed-fps 60 --audio-driver Dummy --script tools/art_validation/environment/town_overcast.gd -- "${TMPDIR:-$PWD}"/town-after`。
- [capture](town/capture.gd) — 主镇定点与几何报告。目录后接机位名、day-night 或 four-times，可加 profile。review= 留空生成新基准，等号后传基准目录执行验收
- [route](town/route.gd) — 固定路线回放与 views.json，仅传输出目录
- [atmosphere_walk](town/atmosphere_walk.gd) — 正式镇连续进店与夜返。默认奔跑，walk 步行，linger 留下账簿再回店。命令和对照见[路线规范](../../../../docs/design/atmosphere-route.md)。
- [survival_walk](town/survival_walk.gd) — 继承正式镇路线，夜返牌楼后分为失败和自救。命令见[存续验收](../../../../docs/design/player-survival-v1.md)。
- [fourth_room_walk](town/fourth_room_walk.gd) — 山口到桥头两次应答、客栈门前对照、查账与回街。命令见[需求文档](../../../../docs/design/fourth-room.md)。

## 建筑与室内

- [influence](architecture/influence.gd) — 客栈环境影响图
- [inn_kit](architecture/inn_kit.gd) — 客栈屋顶和室内机位
- [interiors](architecture/interiors.gd) — 住宅内外与通行
- [residents](architecture/residents.gd) — 住宅陈设与住户痕迹
- [roof_catalog](architecture/roof_catalog.gd) — 屋顶类型对照
- [street_kit](architecture/street_kit.gd) — 客栈街口和石阶
- [courtyards](architecture/courtyards.gd) — 传入目录和版本标签，960×540 记录 6 个街面机位、可见绘制调用及图元数。标签后追加 `market` 复拍北市六机位，追加 `wings` 查看两家后院、铺面、后台与台上视野。追加 `opera` 在台前、台上南望、药铺后院拍 14 时和午夜，并拍台口近景。该模式在每次定位后刷新 LOD、灯光和显形状态，第三次绘制后记录可见通道计数。前后对照均需用同一模式。每组分别使用独立版本标签，以免覆盖统计文件。另以 2304×2304 运行并在标签后追加 `plan` 拍全镇。两次均用 `--rendering-method gl_compatibility --fixed-fps 60 --disable-vsync`。俯拍关闭距离与遮挡裁剪，另设曝光，不计入街景性能。
- [prop_walk](architecture/prop_walk.gd) — 主镇[器物替换表](../../../../scripts/blender/environment/props.md)。用 `--rendering-method gl_compatibility --fixed-fps 60 --disable-vsync` 和 `--resolution 768x432`，脚本后传入 `-- 已有目录 版本标签` 复拍六机位昼夜。384×216 另用新标签追加 `walk` 采样后巷 25 个位置。旧版和新版使用相同脚本、相同机位顺序，避免跨机位比较未刷新的场景状态。
- [prop_levels](architecture/prop_levels.gd) — 384×384 单件复拍，参数 `-- 已有目录 版本标签 mask`。距离序列 1 至 72 米，8 米和 18 米额外与强制近景渲染的透明轮廓比较交并比。原镇无 LOD 时用标签 `old`，省略 mask。单独验收用 `godot --headless --fixed-fps 60 --script tests/architecture/painted_props.gd`。
- [stage_visibility](architecture/stage_visibility.gd) — 使用同样的 Compatibility 和固定步长参数，脚本参数为已有输出目录及唯一版本标签。默认 960×540 复拍台上南望 14 时和午夜。追加 `walk` 在 384×216 采样西阶至街口 35 个位置。两种模式都可用新标签在独立进程追加 `unoccluded` 关闭遮挡，核对每一位置的露出。追加 `profile` 在 480×270 依次隐藏各类几何，按相邻行差值估算可见提交量。JSON 每项依次为相机变换、调用、图元。前后版本都先短视锥预热 16 帧，不混用其他工具的计数。
- [streets](architecture/streets.gd) — 主镇街道（含西坊长街、北坊后街固定机位），追加版本标签，如 new。标签后追加 `north_market` 仅复拍北坊与北市，并补拍戏台日夜。

## 角色与动作

- [character](characters/character.gd) — 角色外观与姿势
- [character_matrix](characters/character_matrix.gd) — 角色与动作组合
- [character_stage](characters/character_stage.gd) — 试装台角色和动作

## 天空、天气与水体

- [day_night](environment/day_night.gd) — 独立昼夜样板，可追加 movie 导出序列
- [fog_study](environment/fog_study.gd) — 局部雾独立样板
- [local_fog](environment/local_fog.gd) — 镇内雾气，追加 old 或 new
- [sky_bench](environment/sky_bench.gd) — 天空性能采样，追加模式 0–3，3 启用 HDRI。输出 PNG 与 JSON
- [sky_bridge](environment/sky_bridge.gd) — 桥边三种天空配置
- [sky_study](environment/sky_study.gd) — 天空与河面联动，固定 960×600，含 study.json
- [sky_town](environment/sky_town.gd) — 主镇多时段，追加 old 或 new，new 包含 HDRI 对照
- [town_moisture](environment/town_moisture.gd) — 镇内湿润效果
- [waterfall](environment/waterfall.gd) — 瀑布和撞岩，可追加 movie
- [weather](environment/weather.gd) — 客栈天气与积水，可追加 movie

## 材质

- [material_controls](materials/material_controls.gd) — 参数响应测试，固定 384×384，不传目录，检查控制台和退出码
- [material_library](materials/material_library.gd) — 材质图鉴、双院干湿与指标，固定 1600×1000
- [material_thumbnails](materials/material_thumbnails.gd) — 图鉴及缩略图，使用 1600×1000。会写入工程 addons/material_library/thumbnails，只在需要更新插件资源时运行

## 剧情与界面

- [bell_replay](story/bell_replay.gd) — 夜访与钟声演出
- [bridge_replay](story/bridge_replay.gd) — 桥头仪式，可追加 movie
- [court_replay](story/court_replay.gd) — 庭院回声录像，不传目录。使用下方录像命令
- [encounter](story/encounter.gd) — 掌柜遭遇
- [interaction_hud](story/interaction_hud.gd) — 交互提示
- [one_night](story/one_night.gd) — 《住一宿》
- [resident_catalog](story/resident_catalog.gd) — 住户目录面板
- [resident_hud](story/resident_hud.gd) — 住户阅读提示

## 植被

- [study_approach](vegetation/study_approach.gd) — 山口松和旧街老槐的移动、侧拍和仰视，传入输出目录
- [study_views](vegetation/study_views.gd) — 主镇七机位昼夜对照，传入输出目录，用 `--legacy-trees` 复拍旧版，追加 `day pairs` 比较切档开销，见[烘焙与复拍](../../scripts/world/masters/README.md#主镇四树)
- [town_trees](vegetation/town_trees.gd) — 主镇树木，追加版本标签，如 new
- [tree_growth](vegetation/tree_growth.gd) — 四棵样树约束、调试、风动与贴根
- [tree_portraits](vegetation/tree_portraits.gd) — 树种轮廓和枝叶细节

## 录像与专题说明

```bash
godot --resolution 800x500 --fixed-fps 12 --write-movie "${TMPDIR:-$PWD}"/court.avi --script tools/art_validation/story/court_replay.gd
```

更多细节见[局部雾](local_fog.md)、[材质库](material_library.md)和[天空](sky_v2.md)。现有脚本的原 UID 跟随分类实现，顶层同名脚本只负责兼容旧路径。新增工具直接归类，在本页注明参数、分辨率及写入范围。工具间继承或预加载直接指向分类实现。

《借伞》复拍用 `godot --resolution 960x600 --fixed-fps 60 --script tools/art_validation/story/umbrella.gd -- "${TMPDIR:-$PWD}"/umbrella-preview`，需要图形环境。查看檐下双伞、停步湿印、听门提示、侧门双响、题字与送别。布景特写隐藏角色，脚步镜头保留角色。

## 灯影巷昼夜

运行独立的 [灯影巷场景](../../examples/architecture/lantern_lane.tscn)。设置 LANE_OUT 后冻结行走，在同一场景依次渲染 5 个固定机位的昼夜 PNG。动态效果统一固定在 4.2 秒，另拍古槐转角夜景 motion0～3，分别后移 0.24、0.61、1.34、5.90 秒。views.json 各项依次为相机全局变换、垂直视角、全帧绘制调用次数。最后一项会随平台和阴影设置变化。

```bash
LANE_OUT="${TMPDIR:-$PWD}"/lantern-lane godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
```

灯影巷 V3 的 N 键在阴天和深夜之间切换，F 冻结摆动与雾气，R 恢复固定相位。另可按 18 帧每秒采样古槐转角，保存 72 帧实际渲染，输出到单独目录。帧率指采样间隔。

```bash
LANE_FILM=1 LANE_OUT="${TMPDIR:-$PWD}"/lamp-frames godot --resolution 864x540 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
ffmpeg -framerate 18 -i "${TMPDIR:-$PWD}"/lamp-frames/%03d.png -frames:v 72 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "${TMPDIR:-$PWD}"/lanterns.mp4
```

### 全镇巡查

`godot --resolution 768x480 --fixed-fps 60 --audio-driver Dummy --script tools/art_validation/town/review.gd -- "${TMPDIR:-$PWD}"/review` 拍 41 组昼夜图。目录后加 `signs` 追加四处地标的三个角度，或给出空格分隔的机位名进行局部复拍。views.json 依次记录相机变换、视场角、时间、雨量、曝光、绘制调用、角色位置、水平角、俯仰角和灯火时间。室内采用测试开门，不能代替实走。

以 `rain_` 为机位名前缀可录制饱和湿度的雨天。记录末尾为帧绘制图元数，含多次渲染，不能视为模型独立三角形或帧耗。两批完整巡查用 `python3 tools/art_validation/town/review_metrics.py "${TMPDIR:-$PWD}"/base/views.json "${TMPDIR:-$PWD}"/review/views.json "${TMPDIR:-$PWD}"/views.csv`，相机、时间、雨量或曝光变化达到 0.001 的行单列。门扇姿态与加载状态仍需查图。

后院转身和镇口短途行走可用 `godot --resolution 576x360 --fixed-fps 12 --audio-driver Dummy --script tools/art_validation/town/route_reel.gd -- "${TMPDIR:-$PWD}"/route` 录制 72 帧。两个镜头各 3 秒，固定采样不能用于测试帧率。另跑 `godot --headless --fixed-fps 60 --script tests/runtime/yard_camera.gd` 检查两轮实走的取信转身。

### 环境生物

在工程目录下使用图形渲染。主镇工具隐藏角色与 HUD，记录开关两种状态下的绘制开销和 120 次更新均值。输出路径后可追加机位名，如 cat、gate。独立演示捕获 12 张图，加 movie 输出从 0000 开始的 24 fps 帧序列。

```bash
godot --audio-driver Dummy --resolution 768x480 --script tools/art_validation/town/wildlife.gd -- "${TMPDIR:-$PWD}"/town-fauna
godot --audio-driver Dummy --resolution 640x400 --script addons/ambient_wildlife/render.gd -- "${TMPDIR:-$PWD}"/demo-fauna movie
```

### 环境生物 1.6 第一人称全程复拍

正式战役从山口连续走过镇门、主街和客栈柜台，出门过廊桥到渡口。通过移动输入和视线控制行走，保留碰撞、HUD、天气、剧情与默认渲染。种子 673，物理每秒 60 步，只指定开始时间（白天 7.30 小时、夜晚 18.03 小时），之后照常走时。全程约 178 米、179 秒。游戏时钟会从黄昏推进至将近晨钟。下方命令的输出目录应在仓库外。

```bash
out=$(mktemp -d)
route=tools/art_validation/town/wildlife_route.gd
for mode in day night; do
    godot --fixed-fps 12 --write-movie "$out/$mode.avi" --script "$route" -- "$out/$mode" "$mode" --first-person > "$out/$mode.log" 2>&1 || break
done
```

仅做自动检查时用 `--headless --fixed-fps 60` 替换固定帧率和写入影片两个选项。日志的 CLOSE 为每只鸟躯干参考点与相机的最短距离及进入 0.6 米内的物理步数，STEP 为疑似踩踏，CUE 为栖点开始播放的音效。发生贴脸、跳变、阻塞或中途跨越昼夜边界时失败退出。CSV 每 0.2 秒采样 16 米内的活跃栖点，distance 按栖点原点，inview 按个体中心视锥，unblocked 按到中心的射线，span 为投影估算。几何估算不能代替同时间实录的明暗、遮挡、声音与体感检查。离线录帧不用于测实时性能。

### 环境生物 1.5 第一人称特写复拍

从工程目录运行，输出目录须可写。保留正式栖点、真实体型、碰撞行走、脚步、空间声和摇铃。载入 main.tscn 后调用 set_first_person，固定时段、路线与视线。脚本隐藏 HUD、暂停剧情和配乐、推迟随机异常，关闭太阳阴影、泛光与多重采样，按镜头收窄视场角和远裁剪面。所有调整只在录制进程中生效。固定帧率录制不可用于判断实时性能。

```bash
godot --fixed-fps 20 --write-movie "${TMPDIR:-$PWD}/wildlife.avi" --script tools/art_validation/town/wildlife_walk.gd
```

可在命令后追加 `-- water glow` 只拍指定段。片段顺序为 bell（铃惊乌鸦）、verge（路边蛇）、water（渡口蛙鱼和蜻蜓）、pier（梁下蜘蛛）、bats（河面蝙蝠）、moths（灯下飞蛾）、glow（近退两程萤火虫）。按日志 START 和 CUT 的帧号剪掉段间机位切换。

### 环境生物 1.3 正式镇动作复拍

载入 main.tscn，固定时段和相机，隐藏 HUD 和主角，按相同观察者轨迹驱动。前两段保留桥头和客栈原栖点，后两段仅在内存中布置双栖点会车和门内食点。退出即清理。相机不改变地图。无需图像时切换到 --headless，仅导出轨迹。

```bash
godot --fixed-fps 60 --resolution 544x340 --audio-driver Dummy --script tools/art_validation/town/wildlife_motion.gd -- "${TMPDIR:-$PWD}"/wildlife-main
godot --fixed-fps 60 --resolution 544x340 --audio-driver Dummy --script tools/art_validation/town/wildlife_motion.gd -- "${TMPDIR:-$PWD}"/wildlife-door corner
```

第一条输出 150 帧，依次为桥头 45 帧、客栈 45 帧、交会 60 帧，按 15 fps 播放。第二条输出 168 帧，按 12 fps 播放。各目录的 tracks.csv 保存相对镜头锚点的坐标，帧序号在每个镜头从零重新开始。

## 导演双机位

从工程目录执行 `godot --audio-driver Dummy --fixed-fps 60 --resolution 768x432 --script tools/art_validation/town/director.gd -- "${TMPDIR:-$PWD}"/town-shots`。需图形会话与 FFmpeg，使用空输出目录。追加 `preview` 只出首、中、尾帧和面板。正式模式输出面板、两份 MP4 和两份方案。用 [导演测试](../../tests/README.md) 回读。

## 《多一步》导演短片

在正式镇运行 [拍摄脚本](town/one_more_step.gd)，再用 [后期脚本](town/one_more_step.py) 混音、调色和剪辑。需要图形会话、Godot 4.7.2、Python 3、NumPy、SciPy、Pillow、FFmpeg 和思源宋体或 Noto Serif CJK SC。命令从 Godot 工程目录执行，传入独立的空目录，避免覆盖同名帧。先按工程说明完成资源导入。

```sh
godot --audio-driver Dummy --fixed-fps 60 --resolution 900x504 --script tools/art_validation/town/one_more_step.gd -- "${TMPDIR:-$PWD}"/step-frames
python3 tools/art_validation/town/one_more_step.py "${TMPDIR:-$PWD}"/step-frames "${TMPDIR:-$PWD}"/step-film
```

第一条命令在输出目录参数后附加 `preview` 时每镜只写首尾帧，仅用于检查构图。附加 `56` 时只重拍镜号 5 与 6。正式渲染共九个机位段、528 个 PNG 和落脚记录 steps.json。按 16 fps 播放，物理模拟为 60 Hz。项目锁定画幅时视口约 806 × 504，后期居中裁切并缩放至 1280 × 720。第二条命令可附加 `--font /绝对路径/字体.otf` 指定片名所用中文字体，默认使用 Linux 的 Noto Serif CJK 字体集合。

### 镜头与声音

| 镜号 | 成片秒数 | 镜头内容及剪接依据 |
|---|---|---|
| 0 | 00–04 | 暮鼓，沿石路推近牌楼。以门柱为下一镜的位置参照。 |
| 1 | 04–09 | 跟沈照走向归灯镇，建立落脚节拍。 |
| 2 | 09–12 | 顺接右手和腰带，衣摆停下后再多响一步。 |
| 3 | 12–16 | 切回身后的空桥，留下水声与木响。 |
| 4 | 16–20 | 沿原方向继续进镇，近处脚步的间隙混入另一组声音。 |
| 5 | 20–24 | 正面反拍，沈照继续向前，掌柜留在他身后的路上。 |
| 6 | 24–27 | 沿上一镜的方向收紧，刚才的站位空了。近处又响了一步。 |
| 7 | 27–30 | 切回肩后，掌柜已在前路。 |
| 8 | 30–33 | 推近掌柜，衣料与低响收住。 |
| 回环 | 33–37 | 晨钟响，重用开场同一段门楼画面，镇口空无一人。 |
| 片名 | 37–40 | 黑底出字，留最后一步再切黑。 |

掌柜的现身、瞬移和钟鼓时序是短片调度。会话锁定黄昏，在独立场景中回放沈照的运动与骨骼。其他演员由镜头切换调度。没有修改可玩地图或剧情。声轨由项目内的[脚步与环境录音](../../assets/foley/README.md)、[钟鼓](../../assets/time/README.md)、竹风及脚本合成的低音组成。静音渲染后，按落脚信号生成双声道混音。色调和片名只在合成时生效。

## 《多一步》第二版 · Director System 1.1

在 Godot 工程根目录、图形会话下执行。依赖同上，使用新的空目录。

```sh
godot --audio-driver Dummy --fixed-fps 60 --resolution 900x504 --script tools/art_validation/town/step_retake.gd -- "${TMPDIR:-$PWD}"/step2
python3 tools/art_validation/town/step_retake.py "${TMPDIR:-$PWD}"/step2 "${TMPDIR:-$PWD}"/step2-film
```

拍摄脚本继承第一版脚本。建议先在另一目录加参数 `preview` 预览关键帧。正式模式输出镜号 0–8 共 480 帧及 events.json，片尾又加 32 帧。可以在目录后追加镜号集合（例如 `25678`）局部重拍。脚本通过游戏角色控制器驱动行走，按落脚信号加入声音事件。表演轨叠加胸、颈、头和手臂动作，显隐轨控制掌柜。姿态只用已有骨骼，没有做眼球和独立指节表演。调度不写入游戏进度。

| 时间 | 画面与声音 |
|---|---|
| 0–7 秒 | 暮鼓、门楼、跟拍。 |
| 7–12 秒 | 侧拍停步。8.52 秒前完成收势，8.875 秒画外补一步。随后收臂、偏头。 |
| 12–18.5 秒 | 空桥停留 2.5 秒，切回肩后继续走。 |
| 18.5–25 秒 | 连续反拍。21.75 秒左后方出现脚步。视线转向后方，22.5 秒利用身体遮挡让掌柜退场，回到同一构图。24.875 秒右侧近响。 |
| 25–28 秒 | 肩后显现，沈照后缩。掌柜近景只留半秒。 |
| 28–32 秒 | 左侧门灯消失，晨钟，片名后保留最后一步。 |

交付版沿用首版的开场、跟拍、空桥与穿门原始帧并重新裁时，补拍镜号 2、5、6、7、8。全量运行会重新拍所有镜头，环境细节可能有差异。独立剪辑脚本读取导演事件表，处理脚步起音、环境声避让、立体声、色彩与片尾。主镇视口 806 × 504，后期裁切放大到 1280 × 720、16 fps。场景设为黄昏，钟鼓与显灵时机只用于本片。

## 正式游戏《多一步》复拍

```sh
godot --disable-render-loop --audio-driver Dummy --resolution 1000x600 --fixed-fps 60 --script tests/story/one_more_step.gd -- "${TMPDIR:-$PWD}"/gate-steps
```

传空输出目录时走主路径并隐藏 HUD，四张截图依次为牌楼、回头、原位空路、前路。使用主镇游戏相机与正常物理帧，指定起始站位和时刻，通过移动输入及玩家相机的连续旋转触发。不会调用导演轨或强置恐怖事件阶段。去掉目录参数后运行完整自动化，包含存档与中断。

## 住宅六段第一人称实录

从工程目录执行。只录一段时在末尾追加 `-- intruder`，也可指定 window、lodging、bed、feast 或 echo。需要完整声音时使用 Movie Maker 的 24 FPS 固定步长，避免用实时录屏记录软件渲染时的卡顿。

```bash
godot --disable-vsync --fixed-fps 24 --write-movie "${TMPDIR:-$PWD}"/houses.avi --script tools/art_validation/town/house_films.gd > "${TMPDIR:-$PWD}"/houses.log 2>&1
grep -E '^(FILM|START|SOUND|END|CUT)' "${TMPDIR:-$PWD}"/houses.log
```

[复拍脚本](town/house_films.gd) 使用 main.tscn 正式民居、玩家的第一人称相机、碰撞移动和原有门窗、角色、灯光及音效。预设时刻和起点，按候选选种。逐帧驱动主镇恐怖音频适配器，按行走距离触发角色脚步，镜头转向为复拍编排。暂停其余剧情调度、配乐和 HUD，不改变正式设置。夜景固定 22 时，额外脚步用 14 时。软件渲染取景使用 11 米远裁面、0.69 倍三维分辨率，关闭日光阴影、辉光和 MSAA。录制帧率不表示实机性能。

FILM 和 CUT 之后是事件键和帧号，以起帧为闭区间、末帧为开区间。须检查每段 END 与 CUT 为 true。可按起帧和长度分别除以 24 换算为秒，再用 FFmpeg 在同一时间范围裁切视频与双声道音轨，导出 H.264 + AAC。成片见[实录目录](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/house-films-v11)。

## 住宅加载与回访

```bash
godot --headless --fixed-fps 60 --script tests/architecture/room_streaming.gd
godot --disable-render-loop --audio-driver Dummy --fixed-fps 60 --resolution 896x560 --script tools/art_validation/architecture/room_bench.gd -- "${TMPDIR:-$PWD}"/room-bench
```

在正式主镇依次定位至 13、40、10、36、10、40、13 号屋。每站按物理帧推进，等 12 米范围的住宅就绪后再测 100 次常驻更新。第一圈包含生成与部分折返，后两圈测同路线缓存。PEAK_US 为单次住宅更新峰值，STREAM total 是一圈住宅更新的累计 CPU 微秒，不含等待物理帧的时间。static_MiB 为 Godot 静态分配采样，不代表显存或整个进程的峰值。

图形模式另测 13、35 号室内与 40 号门前。隐藏角色及界面，独立相机预热两帧，再取五次强制绘制的中位数，截图写盘不计时。对照旧版本时使用同一份脚本。旧版直接同步加载所有附近房间。不要把离线渲染耗时换算为玩家帧率。

### 主镇室内器物

[room_props](architecture/room_props.gd) 固定客栈及五户的昼夜机位。[room_levels](architecture/room_levels.gd) 独立测量每件近中远的实际提交图元。进入工程目录，先创建输出目录及其 parts 子目录。OUT 使用绝对路径。基线使用相同的拍摄脚本，将 after 改成 old。仅在相机矩阵和可见范围一致时对比。

```bash
godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --disable-vsync --resolution 720x405 --script tools/art_validation/architecture/room_props.gd -- "$OUT" after
godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --disable-vsync --resolution 384x384 --script tools/art_validation/architecture/room_levels.gd -- "$OUT/parts"
```

逐项比较 parts/lod.json 与[室内清单](../../../../scripts/blender/environment/room_props.json)的 lod 字段。单件使用顶点色预览，整屋材质、剧情光源和合批开销以主镇为准。

## GNM 角色同机位复拍

在工程目录运行 `godot --audio-driver Dummy --resolution 1680x540 --fixed-fps 60 --script tools/art_validation/characters/gnm.gd -- "$SHOTS"`。分别输出主要五人和市井六人的待机、步行及跑步站位图。使用正交检查灯光，主镇亡魂材质和实际肩后视角另行复拍。

#### 人物同屏成本

在上述 gnm.gd 命令的输出目录参数后追加 `profile`。额外导出 profile.json 与两组角色各四张透视图。固定 1680 × 540、水平视角 68°，关闭标签，保持跑姿，依次拉远至 6、12、24、48 米。groups 的每个值依次为可见绘制调用和图元数。actors 逐人记录可见 ArrayMesh 的三角面、材质去重数、表面数、带 LOD 的表面数及未分级三角面。整组用相同机位和模型配置复测，不得用文件三角面推算帧率。

在 prop_walk.gd 的输出目录与版本名后追加 `cast`，按默认日夜顺序拍摄。最后一个机位为夜间戏台南望。逐次隐藏一个可见的 Character System 模型，三帧后读取当前调用和图元，恢复后再检测下一位。JSON 以 without_ 加节点路径标识。此项仅用于归因，不与 walk 同用。

沈照和主镇十名 NPC 的[四档运行版制作、回归与复拍](../../../../docs/validation/actor-lod.md)。

### 主镇山路和寺院复查

在工程根目录、带显示器的 Godot 中拍摄。改动前后选用不同输出目录，保持同一分辨率、第一人称视角与时段。

```sh
godot --resolution 960x600 --rendering-method gl_compatibility --fixed-fps 60 --script tools/art_validation/capture.gd -- user://mountain-after eyes day-night trailhead stairs bamboo planks bend pines switchback approach ascent temple court courtyard hall altar
godot --headless --fixed-fps 60 --script tests/art_validation.gd
godot --headless --fixed-fps 60 --script tests/valley_route.gd -- night
godot --headless --fixed-fps 60 --script tests/temple_walk.gd
```

- 把 `day-night` 改成 `debug=14` 可看坡地、远岸和院内树冠分档，近至远依次是青、绿、橙、紫。沿路往返时检查竹根落地、折返净空、瀑布远岸树冠与峭壁、禅院屋檐和银杏的间距。
- 山道与院落使用 `scripts/temple/hillside_trees.gd` 管理独立树组，复用主镇预烘焙模型和风动。改树后复测岸松近景顶点与地形高度，检查逐树 LOD 滞回，避免重复登记。
- 山门、步道亭和大殿装饰在正式场景装配。供桌与佛像离线生成命令为 `godot --headless --script tools/art_validation/architecture/bake_temple_altar.gd`。同步提交生成的 `assets/temple_altar.res`。独立旧寺模块预览只用于检查原始构件，最终以主镇实景和交互测试为准。
