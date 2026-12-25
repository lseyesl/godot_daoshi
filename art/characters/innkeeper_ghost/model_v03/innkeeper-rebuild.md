# 守灯掌柜 v03 · 全身网格重制

根据已有 A Pose 正、侧、背面参考重制。五张 A/T Pose 参考都打包在 Blender 文件里。角色采用静态 A Pose，高约 1.78 米，角色 GLB 含 12,997 个三角面。

## 网格来源

从 Blender Studio [Human Base Meshes](https://www.blender.org/download/demo-files/#assets) 的 `Body Male - Realistic` 完整身体集合开始，CC0。原始和拟合网格各 10,582 个顶点。头颈、胸腹、骨盆、双臂、双手、双腿和双脚都沿用此身体，角色低模从这套完整网格减面。这次采用底模原配手部拓扑，并在完整身体上做腕掌拟合。

`.blend` 保留原始参考、未减面的全身工作身体和当前使用的低模。复核了无衣白模、颈肩到胳膊和骨盆到足底的连接，以及各关节横截面。GLB 回读后按重合坐标合并材质接缝，实际身体为 4,022 个顶点、8,040 个三角面、一个连通分量、零边界断口。

## 穿衣与复验

肩袖、贴身内衣、袍腰、踝布和鞋按拟合后身体的实际截面制作。另按重做的袍面重新定位垂带。旧账簿和灯钩保有各自的枢轴。角色和道具 GLB 均通过 Godot 4.7.2 读取。

| 全身剪影 IoU | v02 | v03 |
|---|---:|---:|
| 正面 | 0.863 | 0.857 |
| 侧面 | 0.869 | 0.862 |
| 背面 | 0.871 | 0.874 |

数值来自 `check_regional_differences.py`，衡量固定画幅中的剪影重合。另用 `check_interior_differences.py` 对照轮廓内颜色和边线，以及头发、发带、胡须与交领标签。侧脸、手指姿势及袍摆褶线仍有残差。

源资产和读回证据见 `innkeeper-body-lineage.json`，差异报告与复查图见 `innkeeper-check-reports.zip`，逐项维修记录见 `innkeeper-repair-differences.md`。
