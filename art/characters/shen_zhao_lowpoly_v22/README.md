# 沈照 V22 行走、跑步和跳跃

| 动画 | 时长 | 播放 | 对接参数 |
| --- | --- | --- | --- |
| `Walk` | 1.067 秒 | 循环 | 步幅按 1.05 m/s 制作 |
| `Run` | 0.733 秒 | 循环 | 步幅按 2.85 m/s 制作 |
| `Jump` | 1.467 秒 | 单次 | 0.367 秒起跳，1.033 秒进入落地姿势 |

## Godot 4

将 GLB 放进项目并实例化。文件自带三段 30 fps 的烘焙动画和 22 根变形骨骼。可在 GLB 的高级导入设置里将 Walk 和 Run 的 Loop Mode 设为 Linear，将 Jump 设为 None。也可以在实例上使用附带的 `shen-zhao-locomotion-library.res` 替换 AnimationPlayer 的默认动画库。该库使用同一个 GLB 的骨骼节点路径，并已设置循环模式。

三段动画均为原地动画。使用 `CharacterBody3D` 驱动位置和速度。走跑以表中速度为默认匹配速度。跳跃的实际离地、重力与落地由游戏物理处理，预览视频用 9.8 m/s² 重力和约 3.27 m/s 的起跳速度演示同高度垂直跳跃。后续接入地形时，落地切换以实际地面碰撞为准。

## Blender

在 Action Editor 中选择 `Walk · IK controls`、`Run · IK controls` 或 `Jump · IK controls`。动作以 Blender 第 1 帧为起始，结束帧依次为 33、23、45。腿使用 IK 控制，手臂使用 FK 控制。可编辑源文件保留 V21 的骨架控制器和 IK 开关。

## 来源

人体基于 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。
