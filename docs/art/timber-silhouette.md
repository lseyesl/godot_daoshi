# 建筑 2.5 与屋顶 2.2 实拍记录

[房型对比](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/timber-facade-v2/overview.jpg) · [近景](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/timber-facade-v2/details.jpg) · [破败梯度](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/timber-facade-v2/decay.jpg)

在 Godot 4.7.2 Compatibility、Mesa llvmpipe 下以 1440×900 拍摄，左为关闭本轮新增选项的 2.4 外观，右为 2.5 样板。七组视角逐项核对相机、视角、太阳方向、强度、颜色、环境能量与曝光。未修改原镇。房型对应的 Crown、材质、摆件均可独立开关。种子 41 的民居以 0、0.52、1 演示破败，木材风化另按 0.53 + 0.45 × 破败程度变化。

|样板|主体三角形|屋顶三角形|整帧绘制调用|
|---|---:|---:|---:|
|民居|3048 → 3972|17964 → 18564|64 → 73|
|客栈|9372 → 9732|32400 → 32592|64 → 73|
|商铺|4176 → 4740|11724 → 11916|65 → 76|
|祠堂|5712 → 6000|44436 → 45132|54 → 63|
|殿堂|7176 → 7584|71662 → 78182|64 → 110|

三角形按网格与实例数展开，整帧含阴影、地面等绘制。殿堂首版重檐屋顶 102674 面。降低上檐分段、略去藏在上层围护内的瓦件后降到 78182 面。重檐仍多 46 次绘制，限近景地标使用。无全镇硬件帧率数据。民居与殿堂轮廓变化最明显，客栈、商铺差别主要集中在檐下。晾晒架、供案等均为静态装饰。

示例工程打开后按 1～5 切换房型，6、7 看窗和门，V 对比本轮，W 调破败。复拍在工程根执行

```sh
TIMBER_V24=1 TIMBER_OUT="${TMPDIR:-$PWD}"/before godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/timber_study.tscn
TIMBER_OUT="${TMPDIR:-$PWD}"/after godot --resolution 1440x900 --fixed-fps 60 --audio-driver Dummy examples/architecture/timber_study.tscn
```

两插件分别装入空工程通过保存、重开与重复生成测试。主工程通过 architecture/crown、architecture/timber_facade、procedural_kit、inn_kit、street_kit、architecture/mid_poly、architecture/mid_court 和 art_validation。完整工程见同目录 study.zip。
