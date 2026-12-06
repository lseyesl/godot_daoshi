# 沈照走路动画修复

旧版在单脚承重经过脚上方时，承重腿的膝关节仅伸展到约 134°。脚从接触到离地均以平脚掌为主，摆脚偏高，整体看上去像屈膝挪步。新版在相同相位将膝关节打开到约 157°，保留落地时的屈膝缓冲，并加入脚跟触地、全脚掌承重、前脚掌蹬离。降低摆脚高度，略微错开肩和手腕摆动。

走路为 30 FPS、1.067 秒原地循环，步幅匹配 1.05 m/s。Godot 工程已接上新版模型和动画库，运行时依旧由角色控制器驱动位移。走路首尾和连续循环已在 Godot 4.7.2 验证。运行以及跳跃的骨骼采样数据与前版一致。键鼠和手柄输入、客栈和桥面通行、道具调查与挂灯的回归检查已通过。

Blender 的可编辑动作是 Walk · IK controls。用于 Godot 时，应同时替换匹配的 GLB 和动画库。可直接导入 zip 内的 project.godot 并按 F5 启动。

人体基于 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。
