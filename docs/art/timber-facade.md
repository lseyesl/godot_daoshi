# 木构立面 2.4 视觉复核

[五种建筑](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/timber-facade-v1/overview.jpg) · [门窗近景](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/timber-facade-v1/details.jpg) · [同种子破败梯度](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/timber-facade-v1/decay.jpg)

在 Godot 4.7.2 Compatibility、Mesa llvmpipe 下以 1440×900 实拍。修改生成器前留存 2.3 基线。左右同为中模手绘，七组相机变换、视场角、太阳变换与颜色、能量、环境光强度和曝光记录逐项相等。使用隔离样板，未改镇内场景。五类建筑的屋面由现有屋顶插件生成。

|样板|主体三角形 2.3 → 2.4|整帧绘制调用 2.3 → 2.4|
|---|---:|---:|
|民居|1032 → 3048|55 → 64|
|客栈|2712 → 9372|55 → 64|
|商铺|1392 → 4176|55 → 65|
|祠堂|1644 → 5712|45 → 54|
|殿堂|1740 → 7176|55 → 64|

主体按实例数展开计算，不计屋顶和地面。整帧计数含屋顶、地面与阴影等开销。未测全镇 GPU 帧时。近景优先客栈、商铺和可调查入口，远景继续用旧立面。

首轮近看封板趋于平行，砖块像散落补丁。复拍采用反向交叉封板、局部成片露青砖和木纹门板。种子 41 在 0%、52%、100% 下保留主框架和门洞。挑廊和双扇为静态表现，不提供上廊或开门动画。

## 复现

在项目根目录运行以下命令。第二条关闭木构增强用于重拍基线。

```sh
TIMBER_OUT="${TMPDIR:-$PWD}"/new godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/timber_study.tscn
TIMBER_BASE=1 TIMBER_OUT="${TMPDIR:-$PWD}"/old godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/timber_study.tscn
godot --headless --script tests/architecture/timber_facade.gd
```

主工程、单建筑插件工程、含屋顶与手绘材质的独立示例均通过立面测试。另通过 procedural_kit、inn_kit、street_kit、architecture/mid_poly、architecture/mid_court 及 story_suite.sh 的 23 项回归。HF 同目录提供 before.json、after.json、单图 PNG、插件与样板工程压缩包。
