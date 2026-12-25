# 灯影巷 · 街巷昼夜样板

[昼夜总览](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v1/overview.jpg) · [独立工程](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/lantern-lane-v1/lantern-lane.zip)

用 Godot 4.7.2 打开独立工程 project.godot 后按 F5。主仓库中打开 examples/architecture/lantern_lane.tscn 后按 F6。单击捕获鼠标，移动鼠标转向，WASD 行走，Esc 释放，N 切换昼夜。按 1～5 复位到指定视角。

从街口向北，沿客栈与商铺之间的主路走到古槐下。影壁挡住部分视线，循右侧灯笼绕过墙角，上 1.28 米高的石阶到祠前，回头观察来路。七栋房屋均为封闭外立面，使用第一人称漫游验证通路。灯火和窗纸可切换，未接入原镇剧情、游戏时钟或交互。样板不修改正式地图。

## 画面与复验

Godot 4.7.2 Compatibility，Mesa llvmpipe 软件渲染，1440×900。每对画面使用同一相机位置、方向和 60 度垂直视角。切换天空、雾色、环境光、方向光、窗纸和灯笼，未逐图调色。views.json 记录各帧相机与绘制调用。下表为全帧绘制调用次数，包含阴影和附加灯光，不能推算目标硬件帧率。

|按键|位置|白天|夜晚|
|---|---|---:|---:|
|1|客栈街口|717|710|
|2|古槐转角|680|572|
|3|夹墙石阶|545|503|
|4|祠前小院|428|405|
|5|回望来路|494|458|

首拍发现树根穿影壁、檐灯重叠、树冠挡住屋脊。复拍调整树位、灯位和远景分层。夜间古槐转角对前路的遮挡最明显，祠前双灯和亮窗使终点易读。入口仍是绘制开销最高的机位。正式地图可先对远端屋面和装饰分级。

主工程和独立包均使用碰撞体按路点连续往返。白天从街口上阶到祠前，夜晚原路下阶，全程不传送。另通过 art_validation、street_kit、architecture/timber_facade、architecture/crown 回归。

```bash
godot --headless --import
godot --headless --fixed-fps 60 --script tests/architecture/lantern_lane.gd
LANE_OUT="${TMPDIR:-$PWD}"/lantern-lane godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/lantern_lane.tscn
```
