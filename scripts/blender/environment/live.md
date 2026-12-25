# 归灯镇非人物模型第二轮

[模型、Blender 源文件及图版](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/environment/rebuild-v02/models) · [正式街巷和室内日夜对照](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/environment/rebuild-v02/views) · [战役人物](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/environment/rebuild-v02/people)

范围沿用第一轮 14 包。根据原件尺寸二次加工，保留可用的结构、布局和交互。外部图版是按类归档的模型，进入游戏的版本按各自用途分件、分级或实时生成。游戏文件和 SHA-256 见模型目录 game-sha256.json。回退基线为 旧版第330次提交，回退环境时保留这次提交之前的人物文件。

| 资产包 | 游戏中的实现 |
|---|---|
| town-kit、east-bank-kit、ruined-temple-kit | 125 个原组件中 114 个改用同名压缩 ArrayMesh。保留场景节点、碰撞、原材质名和天气合批。桥面保留脚印采样面，桥下重切石面。其余 11 个器物另走三档烘焙。 |
| furniture、keepsakes | 12 件家具样式与 46 件地块陈设用 painted_parts.res 分户合批。保留油灯火芯和独立交互。 |
| buildings | 9 栋沿用各自可编辑的组件层级，候船棚、市门和望亭补梁托，暮鼓更新鼓缘、鼓钉与支架，保留 FrontHide 挂点。 |
| streets、joinery | 通过门窗、屋面和檐廊生成器改动。保留门轴、分扇、檐墙交线、破损样式与远景分级。 |
| trees、temple-hillside | 两套原生树库共 24 档，保留索引、枝梢、UV2 与风动通道。实景山坡由脚本生成，改竹节与叶形，保留原路线、地形和水道。 |
| lake、wildlife | 乌篷船重做船板、龙骨、篷架、系绳和橹，保留驾驶节点。生物调整共享体块截面与明暗，保留分件、动画及寻路。 |
| paper-effigy-apparition、river-light-apparition | 依照原有分件重新细分纸折与水纹，沿正式 GLB 路径加载。 |

## 复建与核验

在 旧版第330次提交 的隔离工程上使用第一轮相同的 14 份 input，再按 [建模流程](README.md) 运行当前 build.py、boards.py 和 verify.gd。请勿用合并展示包覆盖建筑场景或导入静态生物替代可动部件。原始采集和正式运行资源分开，避免把已加工结果再加工。使用 Blender 5.3.1、Python 3.13、NumPy 和项目原有 meshoptimizer 0.2.30a0。

1. 从仓库根目录在独立工程导入后执行下列步骤。STAGE 为基线工程副本目录，WORK 为制作目录，均使用绝对路径。脚本生成的外部资源与场景一起保留。
2. 同步本轮提交的动态脚本及两份异象 GLB，重新导入。正式地形、地图位置、碰撞、声音、剧情与居民配置沿用原版。
3. 复拍用 tools/art_validation/architecture 下的 prop_walk.gd 与 room_props.gd。对比目录中 before 为基线，after 为正式版。metrics.json 逐组列出前后的绘制调用次数和图元数。

```powershell
$env:RECAST_DIR=$WORK
$E=(Resolve-Path scripts/blender/environment).Path
godot --headless --path $STAGE --script "$E/install_live.gd" -- "$WORK"
python "$E/props.py" "$WORK/models" "$WORK/street"
godot --headless --path $STAGE --script "$E/install_props.gd" -- "$WORK/street"
python "$E/room_props.py" "$WORK/models" "$WORK/bake"
godot --headless --path $STAGE --script "$E/install_props.gd" -- "$WORK/bake"
godot --headless --path $STAGE --script "$E/braces.gd"
```

验收环境为 Godot 4.8 Steam、Compatibility、GTX 1070、960 × 540，Terrain3D 不可用时走原山谷网格。418 个节点通过读回，4 个碰撞网格保持一致。47 处室内的交互锚点与基线一致。街景 12 组平均调用 461.7 → 470.2，平均图元 362202 → 381215。室内 12 组平均调用 287.8 → 287.9，平均图元 225155 → 233141。没有据此推算帧率。

基线复测也会出现药铺后巷坡度 21.20° 超过 18°、5 号住宅入门停在门外，以及 scene_layout 的旧样板分类和 Terrain3D 类型异常。此轮没有修改地形、调整入口或放宽这些测试。
