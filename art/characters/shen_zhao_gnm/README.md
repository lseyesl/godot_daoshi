# 沈照 · GNM 动态衣装

[可编辑源](shen-zhao.blend) · [Godot 复拍和统计](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/shen-drape-v01) · [四级 LOD](../../../docs/validation/actor-lod.md)

基线取 旧版第337次提交 的正式高精 GLB。由 Blender 4.3.2 导入后保存为本目录的可编辑版本，包含原始动作、24 个表情和内嵌贴图。早期的低模 Blender 文件继续用作历史资料。GNM V4 派生模型的许可见 [GNM-LICENSE](../innkeeper_face/GNM-LICENSE.txt)。

## 绑定和运行

- 在原 93 根骨上调用 lseyesl/skills 438ef63 的 gnm_drape.py。左右 Forearm 各带 Sleeve 和 Cuff，左右 DEF 腿骨各带 HemFront 和 HemBack，Pelvis 带两根 Sash。只在指定衣装转移权重，每顶点最多四个影响。腰铃、符袋、纸符和系绳按侧绑定。裤腿上缘向内收并混入骨盆权重。
- ShenDrape 在脚底与仪式 IK 后计算袖口下垂、前后摆避膝及腰饰转向惯性。基于骨架姿态和阻尼，未使用实时布料碰撞求解。材质继续用 UV2 绘制布纹，避免重复顶点位移。动作重定向与握持仍使用原骨名。
- 同帧重复回调仅重放缓存。四档按每帧、30、18、10 Hz 上限计算，实际频率受帧率和动画求值影响。隐藏身体时停用修改器，恢复时从当前姿态重算。第一人称手模保持独立。

## 从 Blender 重新导出

在仓库根目录执行。需要 Blender、Python、NumPy、SciPy，GNM 为同级 skills 仓库。导出器只合并本次衣装的骨骼、权重和顶点位置，使用原始 v13 模板保留其他分件、稀疏表情、纹理和动作轨道。保持 v13_position 属性、分件名称、静姿坐标和拓扑，改脸或材质时应先更新上游模板并复核映射。避免直接把 Blender 默认 glTF 导出覆盖游戏资产。

```bash
work=$(mktemp -d)
B="$PWD/scripts/blender/second"
G="$PWD/prototypes/gui_deng_town"
K="$PWD/../skills/skills/blender-python-modeling/scripts"
src="$PWD/art/characters/shen_zhao_gnm/shen-zhao.blend"
cp "$(dirname "$src")/v13-template.glb" "$work/v13.glb"
# 仅重建初始绑定时执行下行，以独立副本检查，避免覆盖手工修改
blender -b --factory-startup --python-exit-code 1 -P "$B/shen_drape.py" -- "$K" "$work/v13.glb" "$work/new.blend" "$work/new.json"
# 日常导出读取已经编辑保存的源文件
blender -b "$src" --python-exit-code 1 -P "$B/shen_drape.py" -- "$K" - unused "$work/weights.json"
python3 "$B/shen_skin.py" "$work/v13.glb" "$work/weights.json" "$work/shen-zhao.glb"
cp "$work/shen-zhao.glb" "$G/assets/"
cd "$G"
godot --headless --import
python3 "$B/actor_lod.py" "$work" shen-zhao
godot --headless --script "$B/pack_actor.gd" -- "$work" shen-zhao
godot --headless --fixed-fps 60 --script tests/characters/actor_lod.gd -- catalog
godot --headless --fixed-fps 90 --script tests/characters/shen_drape.gd -- "$work/cpu.json"
godot --rendering-method gl_compatibility --resolution 512x512 --fixed-fps 60 --script tools/art_validation/characters/shen_drape.gd -- "$K/gnm_crossings.gd" "$work/live"
godot --headless --fixed-fps 60 --script tests/story/ritual_gesture.gd
godot --headless --fixed-fps 60 --script tests/story/xr_boot.gd -- --xr-sim
```

基线在已导入的 旧版第337次提交 工程中以相同参数执行新版两个 shen_drape.gd 的绝对路径。CPU 脚本的输出路径后追加 baseline。重新打开保存的 Blender 源后，本次导出的 GLB 与提交版逐字节一致。

## Godot 实测

Godot 4.7.2，Compatibility 单目软件渲染。固定正面镜头，四档分别采样待机 1 帧，步行、跑步、跳跃各 16 个相位，摇铃和画符起手各 8 帧，共 260 个姿势样本。通过 bake_mesh_from_current_skeleton_pose 读取变形后三角形，按静姿空间分区，用 GNM crossings 检查衣袖对躯干、衣摆对裤腿、符袋区域对外袍，边缘留 1 毫米容差。原版衣摆的着色器位移按同一公式和固定步幅近似。数据为有相交的采样数，不衡量穿透深度，未覆盖所有镜头、手指和布料自交。

|档位|袖口与躯干 原版 → 新版|衣摆与裤腿 原版 → 新版|符袋与外袍 原版 → 新版|
|---|---:|---:|---:|
|LOD0|1 → 0|43 → 0|65 → 0|
|LOD1|1 → 0|41 → 0|65 → 0|
|LOD2|2 → 0|34 → 0|65 → 0|
|LOD3|8 → 0|35 → 0|65 → 1|

最远档跑步第 9 个相位的符袋区域还有 2 个三角形相交，其他 259 个样本的受测分区未检出相交。近景保持符袋贴腰，未继续整体外移。

握铃与画符各抽查 11 次接触，最差握持穿透为零，笔尖最大误差约 0.003 毫米。194 帧行走往返共六次相邻切档，无跳档或误剔除。

在 Godot 无头模式交替启动五轮，固定时间步长 90 Hz。每档预热 30 帧后采样 360 帧，表内为单角色运行循环的帧间隔，单位为微秒，取各轮分位数的中位数。停用控制器物理移动、脚底 IK 和距离自动选档，保持跑步动画。隐藏阶段复现 VR 身体隐藏策略。该测量包括调度和引擎开销，不包含头显、双眼渲染或 GPU 上传。

|状态|360 帧内重算次数|P50 原版 → 新版|P95 原版 → 新版|P99 原版 → 新版|
|---|---:|---:|---:|---:|
|LOD0|360|36 → 53|87 → 142|1393 → 997|
|LOD1|120|36 → 45|73 → 146|632 → 882|
|LOD2|72|36 → 43|112 → 114|806 → 947|
|LOD3|40|36 → 43|122 → 120|1047 → 584|
|隐藏|0|36 → 37|115 → 92|637 → 600|

可见时新增动态计算有成本，尾帧波动较大。模拟 XR 主镇启动及手柄交互期间，隐藏主角的服装计算计数持续为零。未在真实头显上测量帧率和重投影。
