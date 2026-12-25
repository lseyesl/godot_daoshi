# 沈照的 A_run 跑步动作

归灯镇玩家的 `Run` 来自 `continuous-action/assets/A.blend` 中的 `A_run`。以沈照最新的肩肘绑定重定向 21 根变形骨，保留源动作的关节旋转、动作相位和相对肢体轨迹。源动作为 60 fps 的第 1 至 43 帧，首尾为同一姿势。

游戏移速为 2.85 m/s。以鞋底承重片段的后移距离校准周期，得到约 0.868 秒。左脚的承重范围为源第 15 至 26 帧，右脚为第 35 帧跨循环到第 5 帧。用同一批接触顶点校正支撑位移和高度，骨盆平移调整最大约 1.75 cm。通过 Blender 求值检查鞋底接触和循环接缝，并对照导入后的 Godot 骨架采样。根骨保持原地。主场景测试核对了跑步输入、2.85 m/s 的移动、连续回环和松开后的走路过渡。跳跃继续使用原动画。

走路和跑步都以沈照胸廓上的绑定肩点为基准，重新对齐左右锁骨的摆动中心。上臂、前臂与手随肩点一起平移，保留肩点到肘腕的相对轨迹。本动作循环中，肩点相对胸廓基准的最大距离由 5.1 cm 降至 1.9 cm。

## 复现

从仓库根目录运行，使用独立输出目录。将 `lseyesl/skills` 检出到本仓库的同级目录。首次运行前，先在 Godot 中导入 `prototypes/gui_deng_town` 项目。

```sh
output=$(mktemp -d)
skill=../skills/skills/continuous-action/assets
blender -b art/characters/shen_zhao_bare_arm_aligned/shen-zhao-arms.blend \
  --python-exit-code 1 --python scripts/blender/retarget_shen_zhao_action_trial.py -- \
  "$skill/A.blend" "$skill/A.catalog.json" "$output/retargeted.blend" --clip run --fit-shoulders
blender -b "$output/retargeted.blend" \
  --python-exit-code 1 --python scripts/blender/calibrate_shen_zhao_locomotion.py -- \
  "$output/calibrated.blend" --speed 2.85
blender -b "$output/calibrated.blend" \
  --python-exit-code 1 --python scripts/blender/export_shen_zhao_action_trial.py -- \
  "$output/calibrated.glb"
godot --headless --path prototypes/gui_deng_town \
  --script "$PWD/scripts/godot/install_shen_zhao_locomotion.gd" -- \
  "$output/calibrated.glb" "$output/calibrated.json" "$output/shen-zhao-locomotion-library.res"
```

验证输出后，将新动画库用于 `prototypes/gui_deng_town/assets/shen-zhao-locomotion-library.res`。Godot 的玩家控制脚本从该资源加载三段移动动画。
