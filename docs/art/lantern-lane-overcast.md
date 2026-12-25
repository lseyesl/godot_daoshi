# 灯影巷 · 阴天与深夜

[五机位昼夜](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v3/overview.jpg) · [阴天前后](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v3/before-after-day.jpg) · [深夜前后](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v3/before-after-night.jpg) · [灯影实拍](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v3/lanterns.mp4)

用 Godot 4.7.2 打开独立工程后按 F5。主工程打开 examples/architecture/lantern_lane.tscn 后按 F6。单击切入鼠标视角，WASD 行走，Esc 释放鼠标。按 1～5 切换街口、古槐、石阶、祠前、回望。N 切换阴天和深夜，F 暂停或恢复风和灯火，R 重设相位。推荐在古槐处观察灯笼摆动和墙面的光斑。

## 调光依据

第一轮云斑过重，山脊在暗云下发亮。复拍降低了云层对比度，提亮地平线附近的云底，控制远雾浓度。全程保留相机曝光。仅修改独立样板，不影响主镇与剧情时钟。

|参数|上版白天 → 阴天|上版夜晚 → 深夜|
|---|---|---|
|方向光能量|1.03 → 0.24|0.33 → 0.14|
|环境光能量|0.67 → 0.57|0.35 → 0.19|
|方向光阴影不透明度|1 → 0.22|1 → 0.69|

阴天采用灰色层云和低对比度阴影，路面积水同步降低反光。深夜压低雾色、窗纸和湿路的亮度，缩短灯光照射范围。六盏灯的吊绳、灯罩、灯骨与流苏共用各自的挂点。摆角、火光偏移、色温和亮度随时间变化，湿地反光跟随灯位。灯笼运动为程序化近似，水面没有实时镜面反射。灯具从静态合批拆出，部分机位绘制调用增加。

## 复拍

同机位对照以 旧版第108次提交 版本为基线。Godot Compatibility，Mesa llvmpipe，主图分辨率 1440×900，垂直视角 60 度，固定在 4.2 秒。视频单独以 864×540、18 帧每秒采样 4 秒，采样速率不代表设备性能。

```bash
godot --headless --import
godot --headless --fixed-fps 60 --script tests/architecture/lantern_lane.gd
LANE_OUT="${TMPDIR:-$PWD}"/lane-stills godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
LANE_FILM=1 LANE_OUT="${TMPDIR:-$PWD}"/lane-film godot --resolution 864x540 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
ffmpeg -framerate 18 -i "${TMPDIR:-$PWD}"/lane-film/%03d.png -frames:v 72 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "${TMPDIR:-$PWD}"/lanterns.mp4
```

## 验证记录

10 张新图与基线逐张核对了相机位置、方向和视角。按截图编码值计算 0.2126R + 0.7152G + 0.0722B 的全画面均值，再对五机位等权平均。白天由 113.18 降至 94.16，夜晚由 55.94 降至 28.06。此值用于同机位比较，不代表物理照度或主观亮度。夜间回望是较暗的视角，主要依靠石板上的反光辨别转弯方向。

主工程与独立包通过五机位、昼夜、灯光位置与强度、雾区、冻结重置和石阶往返测试。主工程另通过 local_fog、art_validation 和 street_kit。HF 下的 measurements.json 含每个机位的截图均值和整帧绘制调用数，数组按上版、本版排序。夜间额外绘制调用为 14～50 次，未测目标硬件帧率。
