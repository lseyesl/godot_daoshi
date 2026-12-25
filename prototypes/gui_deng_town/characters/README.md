# 归灯镇人物运行版 v13

[11 份 GLB 和 Godot 复拍](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v13/models) · [v08 可编辑人物和表情九宫格](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v08/models)

四位主线亡魂由各自的 .tres、市井六人由 Resident.model_path 加载[四档运行版](../../../docs/validation/actor-lod.md)。十一人原路径 GLB 保留为高精制作源与对照。沈照使用 actors_runtime/shen-zhao.scn，主线亡魂仅引用 shen-rig.scn 的静止骨架做重定向。模型以米为单位，脚底在局部零点。角色配置统一使用原尺寸和零偏移。市井画廊、掌柜旧版对照和发际线检查在样板内调整取景。正式地图、剧情时序、玩家输入和角色 ID 没有改变。

## 颈肩和领口 v13

以 旧版第329次提交 的 11 份 GLB 为输入，保留原动作、表情和服装。重排外袍上两圈顶点，按角色尺寸和配色制作折领。肩侧用独立 UV 和布纹过渡。沿用沈照的耳周发片做法，守殿人保留光头，掌柜与郎中另调胡须。回退时一起恢复 旧版第329次提交 的模型和 character_matrix.gd。

在改动前后分别运行下方命令，首次省略旧图目录。对照图上排为旧版，下排为新版，依次为正面、左右侧面和低头转向。

```powershell
godot --path $STAGE --audio-driver Dummy --resolution 1200x300 --fixed-fps 60 --script (Resolve-Path scripts/blender/second/skin_preview.gd).Path -- "$SHOTS" "$OLD_SHOTS" --collars
```

## 沈照耳周发际线 v12

[模型与同机位对照](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v12/shen-zhao)。从 v10 重建时，shen_profile.py 会调用 temples.py 生成两侧贴合头骨的发片，覆盖帽沿与耳轮上缘之间的头皮，沿耳背接到后发。复用原有鬓发材质与头骨绑定，每侧增加 1,584 个三角形。仅回退耳周调整时使用 旧版第328次提交 的模型、生成脚本及面数基准。

复拍时先在 v11、再在 v12 工程运行下方命令。首次省略旧图目录。ears-compare.png 左起为两侧正侧面和两侧斜后方，检查帽沿下方头皮、耳廓及耳后衔接。turn-compare.png 检查转头。上排为旧版，下排为新版。

```powershell
godot --path $STAGE --audio-driver Dummy --resolution 1200x300 --fixed-fps 60 --script (Resolve-Path scripts/blender/second/skin_preview.gd).Path -- "$SHOTS" "$OLD_SHOTS" --shen
```

## 沈照侧脸与胡须 v11

[正式 GLB 与转头对照](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v11/shen-zhao)。其余十人的正式版本沿用 v10。GNM V4 提供人体与绑定，TripoSG 原始网格供衣装截面估算，见 [v07 制作记录](../../../scripts/blender/second/likeness.md)。侧脸沿用参考图投影，以对侧皮肤修正颊侧误投的黑发。鬓发按头部表面重新贴合，新增胡须沿用下颌表情位移。回退时用 旧版第327次提交 中的沈照 GLB 和换模测试一起恢复。

在 v10 与当前工程分别调用 skin_preview.gd。参数分隔符后依次传入输出目录、可选的 v10 输出目录和 --shen。turn 为头骨转动，jaw 为最大张口，flat 关闭光照，bare 额外隐藏鬓发。对照图上方是 v10。

## 手臂肤色与耳位

v10 基于 [v09 原版](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v09/models)。以每人的左右面颊为基准，在 Compatibility 下用显示色校准手臂，保留手指明暗和关节色差。Hands 材质同时驱动眼睛，不能整块提亮。耳周按网格表面距离移动，另分一个表面隔离双向投影造成的重复耳纹。仍共用原有的 24 个表情目标。切换渲染器后需复拍色卡。

在 v09、v10 对应的已导入工程分别运行仓库内的 skin_preview.gd。第二次在输出目录后追加第一次的输出目录。对照 PNG 上排为 v09，下排为 v10，依次为正脸、两侧和左手。只回退此次修改时，从 旧版第326次提交 还原这 11 份 GLB 后重新导入。

## 资产与动作

- 制作底模为 GNM V4 加 TripoSG 的 v08 专属服装版。使用 Google GNM V4 派生的骨架、表情和网格，许可见仓库 art/characters/innkeeper_face/GNM-LICENSE.txt。运行版保留细分手指与扭转骨，主关节使用既有动作源的命名、父子关系和静止旋转。源文件的 92 根骨骼在运行版中增加根骨、手指控制和适用的服装关节，最终为 93 至 101 根。
- 沈照沿用旧的腿部绑定枢轴和动作库，鞋尖按脚趾骨权重滚动。青灰道袍的 UV2 写入绑定位置的横坐标和离地高度，由 travel_robe.gdshader 保留织纹。[衣装源](../../../art/characters/shen_zhao_gnm/README.md) 在 v13 之后增加十根辅助骨，运行时由 ShenDrape 在足部和手臂 IK 后驱动。左右手各使用现有 15 个指节握持，取铃时隐藏腰铃。阳火改变发束颜色和发髻亮度。
- 四位亡魂保留原有男女动作库及标准挂点。守殿人显现保留 native/Animation。市井六人的 Trade、Stride、Run、Bow、Reach、Turn、Sit 从旧 GLB 转接，保留手指、袖口、下摆和适用的腰带轨道。长衣额外绑定 SkirtLift，由接地修正器在腿部解算后抬起接近地面的衣缘。
- 24 个通道继续由 innkeeper_expressions.gd 驱动。掌柜使用 InnkeeperFace，其他人使用 SpiritFace。沈照在《住一宿》按 exchange 当前说话人和事件时间叠加口型，暂停、取消和换人时停止。该机制按台词计时，不做音素分析。

## 重建与回退

从仓库根目录准备提交 旧版第325次提交 的独立只读副本作为 OLD，V08 为第八版 models 目录，V09 和 V10 分别是独立的空工作目录，STAGE 为独立的当前工程副本。使用制作环境已有的 Python、NumPy、Pillow 和 SciPy。不要将原版 GLB 和输出指向同一目录。旧版 export_town_characters.py 和 art/characters/townsfolk/build.py 仅用于复现旧资产。

```powershell
python scripts/blender/second/runtime.py "$OLD/prototypes/gui_deng_town/assets" "$V08" "$V09/assets"
python scripts/blender/second/skin.py "$V09/assets" "$V10/assets"
python scripts/blender/second/shen_profile.py "$V10/assets/shen-zhao.glb" "$V09/shen-v12.glb"
Copy-Item "$V09/shen-v12.glb" "$V10/assets/shen-zhao.glb"
python scripts/blender/second/collars.py "$V10/assets" "$STAGE/assets"
godot --headless --path $STAGE --import
godot --headless --path $STAGE --script (Resolve-Path scripts/blender/second/verify_faces.gd).Path
```

保留运行工程的 .glb.import 和资源 UID。正式文件嵌入纹理，关闭自动减面和网格压缩，确保表情、权重、UV2 和接触距离稳定。旧图集留给历史样板。回退时将本次提交中的角色配置、动作适配、GLB 和导入设置一起还原至 旧版第325次提交 的状态，再重新导入。勿单独用第八版 GLB 覆盖正式文件。

## PCVR 手部

每次重建沈照运行模型后，从 Godot 工程目录执行以下命令。源为 `shen-zhao.scn` 的绑定骨架与 `shen-zhao-0.res` 的 SpiritFace 肤色表面和 Wardrobe 蓝灰道袍表面。若调整合批顺序，先核对表面索引和材质。左右手各自打包为 `assets/actors_runtime/shen-left.scn` 与 `shen-right.scn`，共享道袍贴图，保留各 15 个指节，另有腕、袖口、上袖三个关节。高精源和第三人称骨架保持原样。

修改手指角度、握持轴线或法器位置后，也要重新烘焙。离线脚本 `palm_reduce.gd` 在实际握姿下保护距杆轴 14 毫米内的顶点。只简化皮肤，原样保留袖管三角面和 UV。合批时写入顶点色 alpha，0 为皮肤，1 为道袍，材质由 `xr_palm.gdshader` 处理。每手只允许一次绘制，三角面上限 2,100。

```bash
godot --headless --script tools/art_validation/characters/bake_xr_hands.gd
godot --headless --script tests/story/xr_palms.gd
godot --headless --fixed-fps 60 --script tests/story/xr_ritual.gd -- --xr-sim
```

在相同分辨率和渲染后端运行带画面的 `tests/story/xr_palms.gd`，传入 `-- --baseline` 对照独立手套。记录双手绘制调用、图元和 65 帧的中位数及 P95。绑定测试检查九个铃姿和九个执笔倾角下的蒙皮、杆身、袖管及笔尖落纸余量。正式主镇使用 `xr_ritual.gd` 测试脚本的截图参数复拍。真机另测双眼舒适性与帧预算。

## 复核

从工程目录运行下列检查。verify_faces.gd 无参数时检查工程实际导入的 11 个角色，传目录时继续支持第八版独立 GLB。复拍使用图形模式，布光与正式主镇不同。

```bash
godot --headless --fixed-fps 60 --script tests/character_system.gd
godot --headless --fixed-fps 60 --script tests/character_matrix.gd
godot --headless --fixed-fps 60 --script tests/character_variation.gd
godot --headless --fixed-fps 60 --script tests/character_standalone.gd
godot --headless --fixed-fps 60 --script tests/shen_zhao_gait.gd
godot --headless --fixed-fps 60 --script tests/ground_contact.gd
godot --headless --fixed-fps 60 --script tests/ground_contact.gd -- residents
godot --headless --fixed-fps 60 --script tests/sleeve_clearance.gd -- quick
godot --headless --fixed-fps 60 --script tests/story/ritual_gesture.gd
godot --headless --fixed-fps 60 --script tests/story/fire_appearance.gd
godot --headless --fixed-fps 60 --script tests/story/innkeeper_face.gd
godot --headless --fixed-fps 60 --script tests/story/spirit_faces.gd
godot --headless --fixed-fps 60 --script examples/townsfolk/check_motion.gd
godot --headless --fixed-fps 60 --script examples/townsfolk/check_town.gd
godot --headless --fixed-fps 60 --script tests/story_walk.gd -- campaign
bash tests/story_suite.sh
godot --audio-driver Dummy --resolution 1680x540 --fixed-fps 60 --script tools/art_validation/characters/gnm.gd -- "$SHOTS"
```

### v13 领肩顶点色复核

在 Godot 4.7.2 Compatibility 下，Folded collar 和 Shoulder weave 有 COLOR_0，但导入的标准材质可能关闭了顶点色，导致领肩发白。主要五人的配置开启 CharacterProfile.vertex_pigments，市井六人沿用 resident.gd 的哑光处理。两处都在角色实例内按原材质和颜色布局复用副本。亡魂显形和主角道袍的自定义着色器仍直接读取 COLOR。用 tests/character_matrix.gd 检查更换角色与动作后的领肩表面，用[同屏复拍](../tools/art_validation/README.md#人物同屏成本)核对染色。
