# Procedural Trees 3.0 · 东方手绘树木需求

## 目标与约束

为《归灯镇》D 方案提供可关闭的树冠体积光色和树皮细节。沿用 Godot 4.7.2 Compatibility、单表面及独立安装方式。参考 [TreeGen Studio](https://github.com/SamG-Coder/ProcThreeTree/tree/255c8568de9326f328588ce5be78ea827061c4a4/src/shader) 的密度和分层调色思想，自行实现 GDScript 和 Godot Shader，不引入 Three.js 或外部素材。

首轮只处理近景 Detailed Style 和独立复拍的镇口老槐。经典、Growth、远景、批量种植、现有风材质、游戏入口和人工位置保持原样。允许增加顶点属性，禁止改变位置、三角形顺序、碰撞及随机数序列。插件不引用镇子脚本或 Art Style。默认关闭，在单树检查器可选，支持通过外部材质覆盖切换。

## 交付顺序

|阶段|内容|验收|
|---|---|---|
|P0|保留当前版基准|固定光照及正交镜头，山松和垂柳种子 460/212。老槐使用 LanternWalk 的 1707 随机序列和原始根、枝、红绳。三树均拍全貌和树皮近景|
|P1|生成时按来源标记主干与根、枝条、叶片|不从颜色猜测。对比顶点位置、颜色与三角形，红绳和树围不染色|
|P2|局部三维密度、叶簇朝向与天空遮蔽|生成期而非每帧计算，限制网格规模，输出平滑可调光照数据。检查内部遮蔽、空树冠和确定性|
|P3|东方手绘色板、分层及笔触|区分松、柳、老槐，保留树种识别和原颜色变化。检查顶层、内部、下垂叶束。可调整颜色与层数并切回原版|
|P4|程序树皮与苔藓|以树种控制裂纹、疤痕和苔痕，限制到木质表面。对照树根、分叉及叶缘，发现问题后复拍|

交付三个同机位原版与新版实拍对照、原图、参数、测试和限制，上传 HF 后回读核验。目标为风格方向验证，不代表全镇性能。执行树木、环境影响和技术美术回归，另验独立工程。
后续 P5 叶片图集与轮廓补片、P6 分层风动、P7 曲线造型、P8 LOD 和全镇集成不在本轮。新增几何前先评审本轮轮廓。

## 首轮复拍与限制

在 prototypes/gui_deng_town 导入后运行以下命令。基准和候选分别输出全貌与近景。同一相机、无风、无后期，景物只含树、老槐附属物和中性地面。用原镇生成顺序取出老槐，未替换地图。

```bash
mkdir -p /tmp/trees-v3/{base,paint}
for mode in base paint; do
  godot --audio-driver Dummy --resolution 1120x1120 --fixed-fps 30 --script tools/art_validation/vegetation/painted_trees.gd -- /tmp/trees-v3/$mode $mode
done
godot --headless --script tests/vegetation/painted_trees.gd
```

样板为 3.0.0-alpha.1。树冠的模型空间密度采用 32³ 单元上限，按三角形面积加权，利用横向密度梯度调节法线。只从上方估算静态遮蔽，不代表多方向光线追踪。程序树皮在物体空间内生成。斜枝上的纹路不会完全顺枝生长。山松仍有平直叶盘，柳叶末端仍呈三角形，老槐仍保留原有粗分叉。当前阶段不承诺移动风效、全镇覆盖或目标硬件帧率。

复拍结果和测试日志见 HF 的 godot_daoshi/procedural-trees-v3-p0-p4 目录。overview.jpg 左原版右手绘，pine、willow、locust 为分树对比，带 -detail 为近景。
