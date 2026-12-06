# 沈照 V20 · 基础 FK 角色绑定

Blender 源文件包含 22 根变形骨、22 个独立 FK 控制骨和可编辑蒙皮。打开文件后进入姿态模式，选择 FK Controls 集合里的彩色控制器。CTRL-Root 控制整身位置与方向，CTRL-Pelvis 控制骨盆。CTRL-Hand.R 和 CTRL-Hand.L 分别转动两只手腕，腕骨带动 V19 的整只手。复位可选中控制器后按 Alt+G 和 Alt+R。

GLB 是供 Godot 使用的蒙皮网格，包含同一套变形骨和角色、铜铃、符袋三个网格。Blender 专用控制形状保留在源文件里。当前交付的范围是全身 FK 和腕部摆姿，逐指、IK、步态及大幅动态服装还没有进入本轮验收。

## 复验

- V19 预算内的静止网格在求值后绑定，18,486 个三角形。静止位置最大误差约 0.000000255 m，GLB 回读的正面轮廓与 Blender 源版在该机位重合。
- 86 个源网格均有归一化权重，每个顶点最多受 4 根变形骨影响。腋下被衣袖覆盖的区域提供暗色衬层，针对已测试的抬臂姿势回看过。
- 检查了左右腕部、上臂与前臂、胸和头、单腿小幅屈膝及根部平移的中间和结束姿势。控制器复位后，求值网格完全回到测试起点。
- Godot 4.7.2 导入得到一个有 22 根骨骼的 Skeleton3D。实测旋转 Hand.R 时，腕骨方向变化，关节中心与前臂骨保持稳定。

人体源自 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。
