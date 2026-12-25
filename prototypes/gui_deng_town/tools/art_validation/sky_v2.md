# 归灯镇 · Day Night Sky 2.0 实测

原版代码取自本次升级前的 旧版第56次提交。需求取自 HF 的 godot_daoshi/docs/day-night-sky-v2.md。交付目录为 godot_daoshi/day-night-sky-v2/。先看 01-weather 至 06-route 六张 JPG，按需查看同名主题的原始 PNG。所有场景由 Godot 实际渲染，合图只缩放排版并加说明。

## 默认选择

主镇只在 scripts/town.gd 创建天空时选择标准档，保留原颜色环境光和单方向光。主镇不装载全景图，不自动闪电。标准档相对轻量档的天空中位开销差约 0.49 ms，提供第二云层和星闪。旧场景不指定 quality 时仍走兼容分支。广角桥头仰视可见云边，常规肩视中桥亭挡住大部分天空，HDRI 对常规游玩画面的收益有限。考虑贴图切换尖峰和夜间冷色偏移，建议只在有反射需求的特写中试用。低配设备优先试轻量档，仍有帧预算压力时用兼容档。

## 视觉及功能验收

|条件|实测结论|证据|
|---|---|---|
|A1 通过|仅插件目录和空工程设置，导入、启动独立样板成功。用临时驱动在真实编辑器禁用、重启用、切档、预览、保存重开并重启进程。每次保持一个环境、一个主光。另测不同实例独立。|editor.png、tests/editor1、editor2、iso-import、day_night.log|
|A2 通过|原版与新版各扫描全天，跨午夜、停止推进、外部跳时、停风、转向及重复 apply_at 通过。兼容模式正午与升级前基准 PNG 完全一致。|bench0.png、compat.png、tests/day_night_v2.log|
|A3 通过|午夜仰视按 45° 转完整一圈。首尾 RGB 绝对差均值 0.00001 / 255，未见接缝。关闪烁和云层，相位相差 20 秒星图完全一致。满云遮月，半透明区域衰减星光。|turn-0 至 8、stars、cloud、wind、05-motion|
|A4 通过|正午与午夜各五轮晴雨，实际 intensity 优先，断开后恢复手动。雾、环境光、曝光与主光恢复。完整天气插件验证雨停和干燥。|01-weather、tests/weather_system.log|
|A5 通过|三时段、空图、缺失中段、单图、切回、阴雨覆盖及跨午夜均复测。23.99 与 0.01 小时整图平均差 0.024 / 255。默认不显示 HDR 背景，未见第二日盘。|03-hdri、blend、probe、differences.txt|
|A6 通过|新月、上弦、满月、下弦有对应亮面。程序月面实拍，外部月面测试验证纹理绑定。手动、固定种子自动触发、主动关闭和到期复原通过。低刺激闪电重置后原图逐字节相同。|04-moon、storm-base、storm-flash、storm-reset|
|A7 通过|午夜从山口连续操控角色，经桥头上山入寺并下山。原有完整剧情回归另测正常时段、钟鼓、交互与两轮回门。山口灯火、桥灯、台阶、寺门和返程方向可辨。|02-bridge、06-route、tests/night-route.log、story.log|

首轮零云与满云几乎一致，发现云密度误用了局部雾密度。分离变量后以遮挡实拍和着色器输入断言复核。首轮暴雨云底平坦，改用独立的随风明暗变化，降低晨昏星光再复拍。没有修改地图、山脊、灯位或全局曝光。山口、桥、山阶、寺门、河岸共九组原镇前后记录相机矩阵和曝光完全匹配。原镇 raw 图使用 old、new、hybrid 前缀。ridge 为附加仰拍，使用实测过的兼容分支。旧版基线保留原始 PNG。

### 对照读法

- 四时段为 06:20、12:00、17:30、00:00。样板均为标准档、固定相位 0，晴雨分别为 0 和 1。wind 使用相位 0、12、24 秒。具体相机、时刻、雨势、月相和曝光见 study.json。主镇晴天，午夜曝光 1.04、黄昏约 0.905、正午 0.68，具体记录见 old-town.json、new-town.json 及 tests/bridge。
- 先用纯色辐射图做独立通道实验。probe0 至 3 分别关闭两通道、仅开漫反射、仅开镜面、全开。背景保持相同。再用真实 HDRI 测 light-none 与 diffuse、specular、both。light-off 为原生程序天空反射，不能当成关闭反射。light-background 额外混入 65% 背景，主镇不采用。面向相机从左到右为金属球、粗石板、中性灰球，近处为贴地积水材质试片。
- 固定时刻、相机、主光和相位，单开漫反射时灰球平均 RGB 绝对差 4.26，金属球为 0。单开镜面时金属球为 88.75，积水试片为 40.70。两项开关的背景取样区差均为 0。河流独立机位从 none 到 specular 为 11.23。河流原有屏幕空间追踪和泡沫自发光仍独立工作，只有其受光表面读天空镜面。取样坐标与结果见 differences.txt，数值范围 0～255。
- 统计不是画面评级。阴天在山脊背光处仍会损失少量远景对比。高光限制和时段曝光为样图调校，替换自己的 HDRI 后需复查。

## 天空性能基准

Godot 4.7.2，Compatibility，Mesa llvmpipe LLVM 19.1.7，960×600，同一正午仰角，无场景几何。每档独立启动，预热 10 秒，采样 60 秒。记录 frame_post_draw 间隔，首帧从创建天空到第一次回调。切换列为跳到 17:30、00:00、05:00、12:00 四次首帧最大值，纹理峰值为这些帧末观测值。单位为毫秒及 MiB。

|档位|帧数|中位|P95|首次|切换峰值|纹理 / 峰值|
|---|---:|---:|---:|---:|---:|---:|
|原版 1.0|3588|15.966|22.315|209.54|15.18|13.39 / 13.39|
|轻量|3045|18.769|26.501|207.13|21.19|13.39 / 13.39|
|标准|2973|19.254|27.095|84.11|21.00|13.39 / 13.39|
|标准 + HDRI|2893|19.917|26.967|711.46|53.62|24.05 / 34.72|

详见 bench0～3.json。正午正好命中单图，跨时段一般两张。可选阴天和暴雨图同时参与时最多四个槽，本轮未测四张不同贴图的显存峰值。测量为软件渲染，首次启动受缓存影响，标准档采样期间另运行过一次短时无头检查。晴天基准采集后只调整了雨幕与晨昏星光等表现。未测目标显卡、硬件瞬时显存或整镇帧率，不将其推算为玩家设备性能。编辑器启动探测 Vulkan 时缺 VK_KHR_surface，实际运行 OpenGL 4.5，禁用垂直同步提示由云端显示驱动产生。控制器映射沿用旧操作并扩展，未用实体手柄测试。

## 复测入口

从 prototypes/gui_deng_town 运行。独立插件不需要原镇。工程样板和测试需要原仓库对应依赖。联动样板压缩包直接解到同一工程，保留目录结构。主镇变更用独立补丁供审查。

```sh
set -e
godot --headless --import
for t in day_night day_night_v2 weather_system terraces inner_bell art_validation
do
  godot --headless --fixed-fps 60 --script tests/$t.gd
done
godot --headless --fixed-fps 60 --script tests/valley_route.gd -- night
bash tests/story_suite.sh
out="${TMPDIR:-$PWD}"/sky-review
mkdir -p "$out"
for script in sky_study sky_bridge
do
  godot --resolution 960x600 --audio-driver Dummy --script tools/art_validation/$script.gd -- "$out"
done
godot --resolution 960x600 --audio-driver Dummy --script tools/art_validation/sky_town.gd -- "$out" new
for q in 0 1 2 3
do
  godot --resolution 960x600 --audio-driver Dummy --disable-vsync --script tools/art_validation/sky_bench.gd -- "$out" "$q"
done
```

真实 1.0 复测在独立检出的 旧版第56次提交 放入 sky_bench.gd 与 sky_town.gd，分别传 0 和 old，不覆盖本轮原件。当前 0 对应兼容分支。非目标范围包括真实体积云、天文历法、银河、地面云影和雷声。
