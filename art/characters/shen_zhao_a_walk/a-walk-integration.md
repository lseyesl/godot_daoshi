# 沈照的 A_walk 走路动作

归灯镇玩家的 `Walk` 来自 `continuous-action/assets/A.blend` 的 `A_walk`。使用沈照当前骨架重定向，保留源上身摆动、摆腿顺序和鞋子的旋转。源动作为 60 fps 的第 1 至 115 帧，首尾姿势闭合。

走路移速为 1.05 m/s，按鞋底承重段的位移校准后每圈约 1.483 秒。按源踝趾轨迹和沈照的鞋底高度复核接触，左脚支撑取第 34 至 92 帧，右脚取第 90 帧跨循环至第 38 帧。双脚同时承重时平滑转移骨盆校正，用短程腿部 IK 保持鞋底接触。骨盆平移修正最多约 1.60 cm，单腿接触补偿最多约 2.25 cm，脚尖和鞋的旋转沿用源动作。

实测 Blender 烘焙后的鞋底接触与循环，Godot 逐帧核对导入后的姿势。主场景运行确认玩家使用 `A_walk`，按走路速度移动并连续循环，跑步键切换到已接入的 `A_run`，松开后切回 `A_walk`。跳跃继续使用原动画。

走路和跑步都以沈照胸廓上的绑定肩点为基准，重新对齐左右锁骨的摆动中心。上臂、前臂与手随肩点一起平移，保留肩点到肘腕的相对轨迹。本动作循环中，肩点相对胸廓基准的最大距离由 3.4 cm 降至 1.6 cm。

## 复现

从仓库根目录运行，使用独立输出目录。将 `lseyesl/skills` 检出到本仓库的同级目录。首次运行前，先在 Godot 中导入 `prototypes/gui_deng_town` 项目。

```sh
output=$(mktemp -d)
skill=../skills/skills/continuous-action/assets
blender -b art/characters/shen_zhao_bare_arm_aligned/shen-zhao-arms.blend \
  --python-exit-code 1 --python scripts/blender/retarget_shen_zhao_action_trial.py -- \
  "$skill/A.blend" "$skill/A.catalog.json" "$output/retargeted.blend" --clip walk --fit-shoulders
blender -b "$output/retargeted.blend" \
  --python-exit-code 1 --python scripts/blender/calibrate_shen_zhao_locomotion.py -- \
  "$output/calibrated.blend" --clip walk --speed 1.05
blender -b "$output/calibrated.blend" \
  --python-exit-code 1 --python scripts/blender/export_shen_zhao_action_trial.py -- \
  "$output/calibrated.glb"
godot --headless --path prototypes/gui_deng_town \
  --script "$PWD/scripts/godot/install_shen_zhao_locomotion.gd" -- \
  "$output/calibrated.glb" "$output/calibrated.json" "$output/shen-zhao-locomotion-library.res"
```

复验通过后，将新动画库复制到 `prototypes/gui_deng_town/assets/shen-zhao-locomotion-library.res`。
