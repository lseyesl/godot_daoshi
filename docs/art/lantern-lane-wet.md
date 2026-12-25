# 灯影巷 · 雨后昼夜

[昼夜五机位](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v2/overview.jpg) · [白天前后](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v2/before-after-day.jpg) · [夜晚前后](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v2/before-after-night.jpg) · [灯火和流雾连拍](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v2/motion.jpg)

打开独立包 project.godot 后按 F5，或在主工程中 F6 运行 examples/architecture/lantern_lane.tscn。单击后鼠标转向、WASD 行走、Esc 释放鼠标。数字 1～5 切换机位，N 切换昼夜，F 暂停或恢复流雾和灯火，R 重设至 4.2 秒。复拍时先按 F 暂停，再按 R 对照。

- 主路按低洼噪声与石板接缝控制积水，侧路使用手绘材质湿润参数，踏步保留较高粗糙度。石板上的天空与灯火反光采用视角和光源位置近似，不反射整栋建筑，也没有积水物理模拟。
- 院墙按上下两级地坪计算潮线，青苔跨过墙基边缘，阶侧沿坡度变化。由材质表现，不增加苔藓网格。
- 四处 Local Fog 雾区使用深度遮挡与近景淡出。六盏灯各自变化，光源、灯纸、光晕和路面反光共享同一盏灯的强度。未改变全局雾、阳光或曝光。原镇地图和剧情未接入本样板。

## 实拍与回归

Godot 4.7.2 Compatibility，Mesa llvmpipe，1440×900。基线来自 旧版第107次提交 的原始渲染，10 张原图与上一版 HF 回读逐字节一致。baseline.json 和 views.json 中相机变换和视场角逐一相同。十张主图固定时间，另在古槐夜景后移 0.24、0.61、1.34 和 5.90 秒。昼夜图左昼右夜，同一时段对照左旧右新。

|机位|白天绘制调用|夜晚绘制调用|
|---|---:|---:|
|客栈街口|717 → 731|710 → 724|
|古槐转角|680 → 698|572 → 587|
|夹墙石阶|545 → 563|503 → 520|
|祠前小院|428 → 434|405 → 411|
|回望来路|494 → 509|458 → 473|

这些数据包含阴影等整帧开销，未测目标 GPU 帧率。首轮积水高光过碎、祠前雾气遮住门槛，第二轮放大湿区尺度并减薄祠前和坡道雾。两工程均通过灯火联动、暂停与重放、雾区昼夜强度、五机位和石阶往返测试。主工程另通过 local_fog、art_validation、street_kit。

```bash
godot --headless --import
godot --headless --fixed-fps 60 --script tests/architecture/lantern_lane.gd
LANE_OUT="${TMPDIR:-$PWD}"/lantern-lane-wet godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
```
