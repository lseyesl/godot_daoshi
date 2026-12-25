# Local Fog System 1.0 · 局部流雾

适用 Godot 4.7.2 和 Compatibility。复制整个 `addons/local_fog/` 到工程，等导入结束，在项目设置的插件页启用 Local Fog System。添加 LocalFogBank，拖动或旋转节点，使用 Size 指定椭球的完整长宽高。无需自动加载、外部贴图或其他插件。使用透视相机。白天和雨量均为 0 时预览夜雾。

## 独立样板

F6 运行 `addons/local_fog/demo/local_fog.tscn`。空格开关雾区，F 冻结，R 回到设定相位，Q 在轻量和标准间切换，N 切换日夜雾色和浓度。样板用近处柱子和远处灯笼检查遮挡，只切换雾气时保留场景灯光。

## 调节

- 雾区中心放在预计雾层中部。地雾可用 12 × 1.6 × 10 米，密度 0.11。竹林可用 22 × 3.7 × 13 米，密度 0.065。远山拉宽雾区，降低密度。取较大的 Softness 让边缘柔和。
- Wind 表示世界 XZ 平面的移动速度，单位为米每秒。Scale M 控制云团间距，Breakup 控制浓淡起伏。固定 Noise Seed 和 Phase，冻结后点「重放相位」即可复拍。停风保持当前漂移。
- Clear Radius 清除相机近处雾气，随后用 2.4 米过渡。第三人称建议从 2.75 米开始。Fade Distance 控制远端淡出。轻量每像素取两次样本，标准取五次并增加第二层细节。大面积重叠会增加透明像素开销。
- 每个节点自带一个内部椭球包围网格和独立材质。射线与椭球求交，再用场景深度截断。不改变 WorldEnvironment，不新建光源，也不需要引擎体积雾。透明水面、粒子和其他不写深度的物体不能保证正确的前后遮挡。雾区不会自动贴合地形，坡面请用多段或旋转放置。没有真实体积散射或投影。

## 宿主调用

```gdscript
var bank = preload("res://addons/local_fog/bank.gd").new()
bank.size = Vector3(16, 2, 9)
bank.position = Vector3(0, 0.8, -6)
add_child(bank)
bank.apply_weather(0.2, 0.6)
```

apply_weather 的两个输入依次为日光比例和实际雨势，均为 0 到 1。检查器会自动预览。脚本修改密度、尺寸、启用状态或颜色后调用 refresh()，改风向直接生效。使用 reset_phase() 重放相位。每个节点独立销毁，无全局共享参数。

包围网格按单位球外接，半径为 1.05，以减少角落的无效绘制。雾区边缘仍通过解析求交确定。修改包围网格的分段数或半径后，运行 `tests/environment/local_fog.gd` 检查包围网格是否完整覆盖雾区。
