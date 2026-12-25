# 沈照 Low Poly V7

按 `lseyesl/skills` 提交 `ef4bfcc` 中的 Blender Skill 重制。沿用既有道士三视图，实际追加 Blender Studio Human Base Meshes 的 `Body Male - Realistic` 集合。按角色比例拟合头、颈、躯干和四肢，把 Snow 双手接到各自的腕环。重建连袖外袍和浅色内襟，试配并复用衣摆、护腿、腰带和挂件。

## 文件

- `shen-zhao-lowpoly-v7-comparison.png` 为参考图、V6 和 V7 的同尺度三视图。
- `shen-zhao-lowpoly-v7-details.png` 为肩颈、领口、五官和手的近景。
- `shen-zhao-lowpoly-v7-turnaround.png` 为正、右、后三视图，`shen-zhao-lowpoly-v7-render.png` 为前斜与第三人称后肩预览。
- `.blend` 保留可编辑的底模衍生网格、减面修改器、服装部件与已校准参考平面。外衣可以在大纲视图单独隐藏。
- `.glb` 已经 Blender 回读和 Godot 4.7.2 导入验证，含角色、铜铃、符袋三组网格，共 13,168 个三角面。当前为静态资产，未做骨架和动画。
- `repair-differences.md` 记录基线差异、修复结果及参考图仍有差距的位置。

## 来源

身体来源为 Blender Studio 与 Blender 社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。修改包括人体比例与姿势拟合、接腕和减面。

手部使用 Snow Rig (CC) Blender Foundation | studio.blender.org。来自 [Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。修改包括姿态、比例、镜像、腕部嫁接和减面。署名随 Blender 源文件和 GLB 交付。
