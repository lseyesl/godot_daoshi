# 守灯掌柜 · FK 骨架

从 v06 的角色 A Pose 网格制作。Blender 里选中 `Innkeeper_FK` 进入姿态模式。骨骼集合包括 `Body FK`、`Hand FK` 和 `Prop sockets`。初始姿态是 A Pose，移动 `Root` 可移动整个人物。左右手有独立指骨，脚掌与脚趾可分别转动。

- `innkeeper-ghost-rigged.blend` 是可编辑骨架和蒙皮。
- `innkeeper-ghost-rigged.glb` 含 55 根骨骼及 39 个蒙皮网格。其中 52 根为变形骨，另有 1 根根骨及 2 个道具挂点。
- `SocketLedger` 挂在左前臂，`SocketLampHook` 挂在右手。道具本身沿用 v06 的独立 GLB。
- `innkeeper-rig-poses.png` 展示测试摆姿。验收范围为直接 FK，包括转头、双臂屈伸、左手屈指、小幅屈膝和踝关节转动。

每个顶点最多有四根变形骨影响。Blender 中中立姿态最大坐标误差约 0.00000014 米。GLB 在 Blender 重载后转动左上臂，左臂顶点响应，右臂顶点保持原位。Godot 4.7.2 回读确认单一 `Skeleton3D`、55 根骨骼、39 个有效蒙皮及两处道具挂点。交付为 FK 基础绑定，动画和 IK 属于后续范围。

人体底模来自 Blender Studio [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。
