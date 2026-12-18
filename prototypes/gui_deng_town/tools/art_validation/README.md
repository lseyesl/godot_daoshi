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

- [town_overcast](environment/town_overcast.gd) — 正式主场景六处玩家视角正午与午夜，输出 12 张 PNG 及 views.json。运行 `godot --resolution 1280x800 --fixed-fps 60 --audio-driver Dummy --script tools/art_validation/environment/town_overcast.gd -- /tmp/town-after`。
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
- [streets](architecture/streets.gd) — 主镇街道，追加版本标签，如 new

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

- [town_trees](vegetation/town_trees.gd) — 主镇树木，追加版本标签，如 new
- [tree_growth](vegetation/tree_growth.gd) — 四棵样树约束、调试、风动与贴根
- [tree_portraits](vegetation/tree_portraits.gd) — 树种轮廓和枝叶细节

## 录像与专题说明

```bash
godot --resolution 800x500 --fixed-fps 12 --write-movie /tmp/court.avi --script tools/art_validation/story/court_replay.gd
```

更多细节见[局部雾](local_fog.md)、[材质库](material_library.md)和[天空](sky_v2.md)。现有脚本的原 UID 跟随分类实现，顶层同名脚本只负责兼容旧路径。新增工具直接归类，在本页注明参数、分辨率及写入范围。工具间继承或预加载直接指向分类实现。

《借伞》复拍用 `godot --resolution 960x600 --fixed-fps 60 --script tools/art_validation/story/umbrella.gd -- /tmp/umbrella-preview`，需要图形环境。查看檐下双伞、停步湿印、听门提示、侧门双响、题字与送别。布景特写隐藏角色，脚步镜头保留角色。

## 灯影巷昼夜

运行独立的 [灯影巷场景](../../examples/architecture/lantern_lane.tscn)。设置 LANE_OUT 后冻结行走，在同一场景依次渲染 5 个固定机位的昼夜 PNG。动态效果统一固定在 4.2 秒，另拍古槐转角夜景 motion0～3，分别后移 0.24、0.61、1.34、5.90 秒。views.json 各项依次为相机全局变换、垂直视角、全帧绘制调用次数。最后一项会随平台和阴影设置变化。

```bash
LANE_OUT=/tmp/lantern-lane godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
```

灯影巷 V3 的 N 键在阴天和深夜之间切换，F 冻结摆动与雾气，R 恢复固定相位。另可按 18 帧每秒采样古槐转角，保存 72 帧实际渲染，输出到单独目录。帧率指采样间隔。

```bash
LANE_FILM=1 LANE_OUT=/tmp/lamp-frames godot --resolution 864x540 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
ffmpeg -framerate 18 -i /tmp/lamp-frames/%03d.png -frames:v 72 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart /tmp/lanterns.mp4
```

### 全镇巡查

`godot --resolution 768x480 --fixed-fps 60 --audio-driver Dummy --script tools/art_validation/town/review.gd -- /tmp/review` 拍 41 组昼夜图。目录后加 `signs` 追加四处地标的三个角度，或给出空格分隔的机位名进行局部复拍。views.json 依次记录相机变换、视场角、时间、雨量、曝光、绘制调用、角色位置、水平角、俯仰角和灯火时间。室内采用测试开门，不能代替实走。

以 `rain_` 为机位名前缀可录制饱和湿度的雨天。记录末尾为帧绘制图元数，含多次渲染，不能视为模型独立三角形或帧耗。两批完整巡查用 `python3 tools/art_validation/town/review_metrics.py /tmp/base/views.json /tmp/review/views.json /tmp/views.csv`，相机、时间、雨量或曝光变化达到 0.001 的行单列。门扇姿态与加载状态仍需查图。

后院转身和镇口短途行走可用 `godot --resolution 576x360 --fixed-fps 12 --audio-driver Dummy --script tools/art_validation/town/route_reel.gd -- /tmp/route` 录制 72 帧。两个镜头各 3 秒，固定采样不能用于测试帧率。另跑 `godot --headless --fixed-fps 60 --script tests/runtime/yard_camera.gd` 检查两轮实走的取信转身。

### 环境生物

在工程目录下使用图形渲染。主镇工具隐藏角色与 HUD，记录开关两种状态下的绘制开销和 120 次更新均值。输出路径后可追加机位名，如 cat、gate。独立演示捕获 12 张图，加 movie 输出从 0000 开始的 24 fps 帧序列。

```bash
godot --audio-driver Dummy --resolution 768x480 --script tools/art_validation/town/wildlife.gd -- /tmp/town-fauna
godot --audio-driver Dummy --resolution 640x400 --script addons/ambient_wildlife/render.gd -- /tmp/demo-fauna movie
```

### 环境生物 1.3 正式镇动作复拍

载入 main.tscn，固定时段和相机，隐藏 HUD 和主角，按相同观察者轨迹驱动。前两段保留桥头和客栈原栖点，后两段仅在内存中布置双栖点会车和门内食点。退出即清理。相机不改变地图。无需图像时切换到 --headless，仅导出轨迹。

```bash
godot --fixed-fps 60 --resolution 544x340 --audio-driver Dummy --script tools/art_validation/town/wildlife_motion.gd -- /tmp/wildlife-main
godot --fixed-fps 60 --resolution 544x340 --audio-driver Dummy --script tools/art_validation/town/wildlife_motion.gd -- /tmp/wildlife-door corner
```

第一条输出 150 帧，依次为桥头 45 帧、客栈 45 帧、交会 60 帧，按 15 fps 播放。第二条输出 168 帧，按 12 fps 播放。各目录的 tracks.csv 保存相对镜头锚点的坐标，帧序号在每个镜头从零重新开始。

## 导演双机位

从工程目录执行 `godot --audio-driver Dummy --fixed-fps 60 --resolution 768x432 --script tools/art_validation/town/director.gd -- /tmp/town-shots`。需图形会话与 FFmpeg，使用空输出目录。追加 `preview` 只出首、中、尾帧和面板。正式模式输出面板、两份 MP4 和两份方案。用 [导演测试](../../tests/README.md) 回读。

## 《多一步》导演短片

在正式镇运行 [拍摄脚本](town/one_more_step.gd)，再用 [后期脚本](town/one_more_step.py) 混音、调色和剪辑。需要图形会话、Godot 4.7.2、Python 3、NumPy、SciPy、Pillow、FFmpeg 和思源宋体或 Noto Serif CJK SC。命令从 Godot 工程目录执行，传入独立的空目录，避免覆盖同名帧。先按工程说明完成资源导入。

```sh
godot --audio-driver Dummy --fixed-fps 60 --resolution 900x504 --script tools/art_validation/town/one_more_step.gd -- /tmp/step-frames
python3 tools/art_validation/town/one_more_step.py /tmp/step-frames /tmp/step-film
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
godot --audio-driver Dummy --fixed-fps 60 --resolution 900x504 --script tools/art_validation/town/step_retake.gd -- /tmp/step2
python3 tools/art_validation/town/step_retake.py /tmp/step2 /tmp/step2-film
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
godot --disable-render-loop --audio-driver Dummy --resolution 1000x600 --fixed-fps 60 --script tests/story/one_more_step.gd -- /tmp/gate-steps
```

传空输出目录时走主路径并隐藏 HUD，四张截图依次为牌楼、回头、原位空路、前路。使用主镇游戏相机与正常物理帧，指定起始站位和时刻，通过移动输入及玩家相机的连续旋转触发。不会调用导演轨或强置恐怖事件阶段。去掉目录参数后运行完整自动化，包含存档与中断。
