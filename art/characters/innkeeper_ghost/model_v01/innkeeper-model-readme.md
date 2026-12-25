# 守灯掌柜 · Low Poly 角色模型

《归灯镇》的首个亡魂角色。深茶褐交领袍、参差的双层袍摆、灰尖须和单眼冷光构成主要识别特征。旧账簿由左臂夹持，空铜灯钩由右手提拿。

- `innkeeper-pose-sheet.png` 汇总五张建模参考。A Pose 有正、侧、背面，T Pose 有正、背面。五张原图也随附。
- `innkeeper-model-preview.png` 包含 Blender 实际渲染的正、侧、背面、四分之三视图和两件道具。
- `innkeeper-ghost-lowpoly.blend` 是可编辑的 Blender 源文件，已打包参考图，并保留拟合后的人体底网格。角色采用静态 A Pose，T Pose 图供后续绑定参考。
- `innkeeper-ghost-lowpoly.glb` 是角色，约 1.78 米高，共 11,033 个三角面，包含可独立控制的脚边雾片。
- `innkeeper-ghost-props.glb` 包含有独立枢轴的旧账簿和空铜灯钩，共 512 个三角面。两个 GLB 均已在 Godot 4.7.2 加载检查。

模型采用直立的中立姿态，概念图的驼背姿态留作表演参考。脸部棱面和袍摆褶皱做了低多边形简化。

人体底网格来自 Blender Studio [Human Base Meshes](https://studio.blender.org/films/human-base-meshes/)，CC0。手部来自 Snow Rig (CC) Blender Foundation | studio.blender.org，按 CC BY 4.0 使用。双手从原始右手网格镜像、缩放并调整腕部位置。[Snow v4](https://studio.blender.org/characters/snow/v4/)
