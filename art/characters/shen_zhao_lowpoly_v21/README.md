# 沈照 V21 · 四肢 IK / FK

V21 从 V20 的可编辑全身 FK 绑定派生，保留 22 根蒙皮变形骨和原有控制器。双臂和双腿各有独立的 IK 目标与极点。

## Blender

1. 打开源文件，进入「姿态模式」，选中 CTRL-Root。在骨骼属性的「自定义属性」里设置所需手臂或腿的开关。Arm_R_IK、Arm_L_IK、Leg_R_IK、Leg_L_IK 各自独立，0 是 FK，1 是 IK，文件默认是 FK。
2. 脚部使用 IK-Foot.R/L 移动或旋转脚掌，IK-Knee.R/L 调整膝盖方向。两条腿都设为 IK 后，可以下移 CTRL-Pelvis 试蹲，脚的目标仍留在原处。
3. 手部使用 IK-Hand.R/L 移动手腕位置或转动手掌，IK-Elbow.R/L 调整肘部方向。骨链处于 FK 时依然使用 V20 的 CTRL-Hand.R/L 单独转腕。
4. 若已有姿势，先把 IK 或 FK 控制对齐当前四肢姿势，再切换开关。静止姿势的切换已测，这版使用手动对齐。

## 验收及 Godot

- 四肢在静止状态切到 IK，全部蒙皮网格的最大位置差约 0.0072 毫米。复位后恢复到测试起点。
- 骨盆下移 10.5 厘米，足底采样点最大漂移约 0.05 毫米。双手目标追踪误差各低于 0.02 毫米。单独旋转右手目标时腕部位置与目标不发生偏移。
- 检查了单腿抬起、两只手分别移动、膝盖和肘部极点、独立 FK、总控移动以及中间姿势。
- GLB 保留 22 根变形骨和三个蒙皮网格，通过 Godot 4.7.2 导入。IK 极点、控制形状和求解器用于 Blender 摆姿，Godot 运行时的贴地求解需要独立配置。

人体源自 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。
