# 桥头掌柜 · 程序表情样板

在 Godot 4.7.2 打开 `res://examples/innkeeper_face/stage.tscn`，按 F6。独立演示包直接按 F5。正式主镇与样板共用 `assets/spirits/innkeeper/keeper.glb`，由 `characters/innkeeper.tres` 指定。按 1–7 切换平静、迎客、狐疑、惊惧、悲戚、愠怒和诡笑，空格开关模拟说话。拖动转身、滚轮缩放、按住 Tab 对照旧脸。视角固定在头肩附近。说话为周期口型演示，无音频或音素分析。

## 正式主镇

夜间到桥头靠近掌柜，按住 F 回应《第四间客房》。留意两侧眉毛的高低、张嘴停顿和应答结束后的复位。《住一宿》在 `story/one_night.tres` 的掌柜台词上标注 `keeper_pose`，沈照的台词不加标注。追赶时转为愠怒，朝山路摇铃送别时转为悲戚。按剧情计时叠加口型，不分析语音。演出不调整玩家镜头。

在工程目录执行 `godot --headless --fixed-fps 60 --script tests/story/innkeeper_face.gd`。图形复拍用 `godot --audio-driver Dummy --fixed-fps 60 --resolution 960x600 --script tests/story/innkeeper_face.gd -- "$SHOTS"`。该测试定位到正式战役桥头，用回应动作借火，再在同一机位重放三组迎客台词以隔离追赶条件。连续实走用 `godot --headless --fixed-fps 60 --script tools/art_validation/town/fourth_room_walk.gd`。

## 程序调用

控制器放在 `scripts/characters/innkeeper_expressions.gd`。每个角色使用独立实例，绑定成功后再播放。换模时用新网格重新 bind。正式主镇的 `scripts/characters/innkeeper_performance.gd` 监听 visual.replaced 重新绑定，隐藏时清空权重。亡魂材质沿用 apparition 的显现流程。

```gdscript
var face = preload("res://scripts/characters/innkeeper_expressions.gd").new()
add_child(face)
if face.bind(keeper.find_child("InnkeeperFace", true, false)):
    face.set_expression("doubt", 0.85, 0.45)
    face.blink()
```

用 `face.set_channels({"jaw_drop": 0.38, "lip_corner_puller_l": 0.6}, 0.25)` 指定绝对目标，未列出的项回零。通道见 recipes.json。speech 在 0–1 之间叠加张嘴和收唇，auto_blink 可关闭。诡笑暂停自动眨眼。调用 reset() 回中性。示例依赖顶点色，加载时按实例打开材质顶点色并保持非金属。

## 资产来源与边界

原始掌柜来自本项目 spirits_folklore/rigs/bridge-innkeeper.blend。保留 24 骨、衣服、原版发髻、束带和带贴图的头发，在副本中切除旧脸，保留交领和领口以下的原版贴图。头部改编自 Google GNM V4.0，Copyright 2026 Google LLC，Apache 2.0，见 GNM-LICENSE.txt。[权重](https://huggingface.co/google/gnm-v4/tree/main/v4_0)与[代码和地标](https://github.com/google/GNM/tree/90ba15b)分别下载。此处修改了身份、眼球外层、头颈裁切与权重、发色及五官着色，额外生成随动的眉和髭。保留眼球内层、口腔、牙齿和舌头。未附官方权重。

original.png 是旧掌柜正交正面截图，600 × 375。fit.py 使用人工估计的 26 个位置，其中 7 个留出，部分下颌目标按对称约束。平均头、半量拟合、完整拟合的留出点 RMS 分别为 5.23、5.17、5.54 像素。本样板使用完整拟合测试表情，不主张改善身份相似度。额角、鬓角和胡须依据旧造型推定，近景仍需美术复核。新版沿用拟合结果，收窄眼裂，按原版逐层收窄两颊并保留下颌角，按原版在眼窝、鼻翼、颧骨与胡须处叠加程序化手绘风顶点色。眉须取自原版正交对照图的轮廓，眉尾渐淡，髭在鼻下相连。以中性表面重心坐标传递位移。下巴胡须用顶点色留出两块露肤区。以 1,962 个保护点保留发际线、下巴胡须边缘、眉须、眼睑、唇缘与虹膜。面部件由 31,724 三角面减至 7,040 三角面，3,642 个 Blender 顶点，身体和原版头发共 5,551 三角面，适合单角色近景验证。未验证多角色预算、各类极端叠加、全部动作的穿插情况。

## 复现

日常改动直接打开 keeper.blend。需要从原始参数重建时，使用 Python 3.12、NumPy、Blender 4.3.2 与同级 skills 仓库的 GNM 批量和风格化扩展（d6402c3）。先确认 .agents/skills/blender-python-modeling/scripts 下有 gnm_batch.py、gnm_keys.py 和 gnm_facets.py。仅重建需要 meshoptimizer v0.25。在 [v0.25 源码](https://github.com/zeux/meshoptimizer/releases/tag/v0.25) 根目录执行 `g++ -O2 -fPIC -shared src/simplifier.cpp src/allocator.cpp -o libmeshopt.so`，MESHOPT_LIB 指向该文件的绝对路径。WEIGHTS 指向含两份官方 NPZ 的目录，LANDMARKS 指向 gnm/shape/data/landmarks/head_sparse_68.txt。RUN 为新的输出目录。从仓库根目录执行。

```sh
A=art/characters/innkeeper_face
python -B "$A/fit.py" "$WEIGHTS" "$LANDMARKS" "$RUN"
blender -b --factory-startup --python-exit-code 1 -P "$A/build.py" -- "$RUN" "$MESHOPT_LIB"
```

输出 sample.blend 和 sample.glb。原生 UV 及表情在裁切前按同一顶点序建立，裁切时一起重排。减面使用全键运动与顶点色确定代价，按相同索引抽取基形与全部位移，UV 按邻接面近似转移。渲染依赖顶点色。运行游戏无需 GNM 或减面库。对比发型调整前的版本时，在 旧版第260次提交 上使用相同检查脚本和分辨率分别截图。用正式工程的 keeper.glb 复测时，在 Godot 工程目录执行以下命令。第二条需要图形显示并将 64 张截图（含原版、侧面、背面、反向斜侧面、18 张颈部姿势和 24 张独立通道）写入指定目录。

```sh
godot --headless --script examples/innkeeper_face/check.gd
godot --resolution 960x600 --script examples/innkeeper_face/check.gd -- "$SHOTS"
```

## 脸宽与眉须颜色复核

使用同一轮检查生成的 original.png 和 neutral.png，分辨率 960 × 600。取 y = 325、334、343、351 各行前景最右与最左像素的横坐标差（背景深青，红通道大于 35 判为前景），避开耳朵和衣领。以 x = 480 为中线，左右对称取样，比较两侧合并后的 RGB 均值。下表用半开区间，像素从零开始。此方法只用于该机位和光照下的校色，另需检查转头与表情帧。

| 部位 | 中线右侧 x | y |
|---|---|---|
| 眉毛 | 500–534 | 204–210 |
| 上唇胡须 | 488–507 | 309–318 |
| 下巴胡须 | 480–513 | 368–384 |

## 保留原版发型

build.py 在原始网格上按前后位置改变切割高度，保留原贴图、发髻和束带。沿裁切边缘向内折入一圈，沿用边缘 UV。头顶与后脑的表情网格向内收，耳前鬓角与额际用顶点色衔接。修改头围后用 check.gd 比较正面、左右斜侧、正侧、后斜和背面，检查额角接缝、耳缘和后颈。

## 颈部与交领

四份正式源文件都由 weld.py 将头身焊接为连续网格。掌柜使用 InnkeeperFace，其余使用 SpiritFace。先合并身体贴图边界的重合点，切除旧脸和后颈，移除船工独立的 Ear.L 与 Ear.R。沿交领上升方向裁掉表情头多余的颈根，两圈边界共用原顶点补面。保留衣领权重，把上圈权重过渡到 head。原发髻、发饰、眉眼和口腔可保留独立部件。按源顶点索引恢复全部 24 键，新增接缝和身体的表情位移为零。

编辑时保留整数顶点属性 Neck seam（1 为身体边界，2 为头部边界）。统一导出时验证接缝边双面邻接、绕向和头身连通性。GLB 按材质拆分绘制表面，交界处的位置、骨骼和权重必须一致。检查左右转头时分别观察耳后与后领，抬头时检查下颌，低头时检查后颈。

重建脚本在焊接后依次执行以下处理。正式源文件已包含结果，日常导出无需再次调用。

- `neck_motion.py` 让头骨影响随高度连续过渡，调整下颌活动空间。静止接缝上的位置修正同时写入基形和所有键。
- `hairline.py` 把船工与女匠的发壳内缘收进头皮，修正露肤的贴图采样，收拢掌柜后发际。
- `face_detail.py` 局部平滑鼻翼和唇角，给守殿人补上下睑、颧下和法令纹笔触。
- `neck_color.py` 最后将 Pigment 转成逐面角颜色。脸部保存肤色，身体侧按交界处的贴图样本调色，使导出的 COLOR_0 乘以贴图后接近脸部颜色。保留两侧共用的几何和骨骼权重。

在仓库根目录复测四份源文件。按中性、左右转头、低头、抬头分别叠加 0、75%、100% 张嘴。检测颈部连续皮肤中不共顶点的三角面内部相交，头发与衣料不在此测试范围内。

```sh
A=art/characters/innkeeper_face
blender -b --factory-startup --python-exit-code 1 -P "$A/check_motion.py" -- "$A"
```

在 Godot 工程目录中用正式角色配置逐键测试和复位。第一条命令拍摄四人各七组动作，每组四个视角，包括转头、俯仰、眨眼和口型。第二条在固定分辨率下检查船工和女匠平视及抬头时的中央发际，保留正面和左右斜侧图以检查眉角及发梢。

```sh
godot --audio-driver Dummy --resolution 640x400 --script examples/innkeeper_face/check_weld.gd -- "$SHOTS/weld"
godot --audio-driver Dummy --resolution 800x500 --script examples/innkeeper_face/check_hairline.gd -- "$SHOTS/hair"
```

## 其余三位亡魂

船工、纸扎女匠与守殿人共享掌柜的 GNM 形态键库。三人按旧版正面、侧面分别调整眼高、鼻梁、脸宽、下颌、眉形和脸部用色。脸、太阳穴、耳朵、额头和后脑采用同一片连续的 GNM 皮肤，按角色重塑。守殿人只保留原身和衣领，船工与女匠另保留原版发型和发饰。不要沿额头或耳前裁出脸片。重建时把后颈接入衣领，面部笔触按前后方向遮罩，避免眼窝阴影投到后脑。统一导出时检查从头顶连通到前脸与后脑，并检查守殿人身上没有残留旧头壳。三人的 GNM 衍生部分适用上面的来源说明及同目录 Apache 2.0 许可。

日常修改直接打开此目录同名 .blend，通过仓库的 [统一导出脚本](../../../scripts/blender/export_town_characters.py) 重新导出。原始绑定只用于重建。需要重建时先按上文生成 bank.npz，再为每人使用独立空目录。下例在仓库根目录执行。

```sh
for actor in ferry-worker paper-artisan temple-keeper; do
    mkdir "$RUN/$actor"
    cp "$RUN/bank.npz" "$RUN/$actor/"
    blender -b --factory-startup --python-exit-code 1 -P "$A/build.py" -- "$RUN/$actor" "$MESHOPT_LIB" "$actor"
done
```

夜间显现由 town_apparitions.tscn 配置。船工从狐疑转为悲戚，女匠从悲戚转为诡笑，守殿人从愠怒转为狐疑。无台词时不叠加说话权重。守殿人保留 KeeperWalk，导入后动作名为 native/Animation。

在 Godot 工程目录复拍。第一条固定正交机位比较原版、表情、眨眼、左右转头及俯仰时的侧颈、后颈。第二条加载正式战役，在三处出生点使用测试镜头触发夜间显现。复拍时用测试脚本控制时钟和视角。

```sh
godot --audio-driver Dummy --resolution 640x400 --script examples/innkeeper_face/check_spirits.gd -- "$SHOTS/stage"
godot --audio-driver Dummy --fixed-fps 60 --resolution 800x500 --script tests/story/spirit_faces.gd -- "$SHOTS/town"
```

### 三位亡魂的手绘面部

以 `spirits_folklore/rigs` 的同名原版为参照。重建时，`build.py` 在头颈焊接、发际调整和颈部校色后，对三位亡魂依次执行一次 `painted_planes.refine` 和 `portrait_detail.refine`。已保存的 Blender 源文件包含这一步，直接导出即可。掌柜沿用独立流程。

截面数据以角色局部毫米为单位，按鼻梁、内颊、颧骨和太阳穴控制深度。脸型和耳廓在 Basis 与全部表情键上应用相同的位移。眼睑开度单独处理，每个键都按当前高度重新计算上下眼睑的位置，眼球的纵向缩放更小。复测时按 0、0.25、0.5、0.75、1 五档驱动两侧 eyes_closed，确认闭眼不露瞳，再检查眨眼与说话叠加。手绘明暗写入 Pigment，避免用浮在表面的新几何画五官。复核时先在同一镜头和光照下与原版正面、斜侧面和侧面对照，检查船工的嘴角、女匠的下颌与发际、守殿人的头顶和长耳，再检查转头、张嘴与眨眼。

压低鼻翼与脸颊起伏时，嘴唇内折、牙齿和口腔需要一起移动。只看中性脸或通道数无法发现口腔穿出，需复拍 `check_weld.gd` 的 welcome（眨眼叠加说话）、uncanny 和 fear，检查嘴角、下巴和闭眼边缘。

`portrait_detail.py` 根据 `hairline.py` 留下的折边 UV 位置识别发根，从各自图集取暖棕色，调整折边、额头与发缝。改动 UV 时需同时更新两处。眼线跟随上眼睑，鼻梁和鼻底使用自定义面角法线。导出时保留顶点色、法线和形态键法线。检查静态外观后，再检查眨眼、抬眼和转头时的明暗过渡。
