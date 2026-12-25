# 沈照 · 技能库动作复用试验

来源为 continuous-action 的 A.blend，依照动作目录读取 A_walk、A_run、A_fast_run。在沈照当前模型上重定向 21 根运动骨，保留原地根骨，按每段源速 60 fps 烘焙。单独导入 Godot 4.7.2，三段都能驱动 22 骨的角色骨架，首尾骨骼位置匹配。

| 动作 | 源速时长 | 实际表现与复用判断 |
| --- | --- | --- |
| 走路 A_walk | 1.90 秒 | 落脚和摆臂节奏可读，可作为慢走底稿。按承重阶段踝部纵向位移估算，匹配速度约 0.77 m/s，低于项目当前 1.05 m/s。要接进现有移动，应先匹配速度并锁脚。 |
| 跑步 A_run | 0.70 秒 | 步态、腾空及躯干前倾可用，时长接近当前跑步。承重段估算约 3.4 m/s，高于当前 2.85 m/s。需要按目标速度重新校准步幅或节奏，同时检查正面膝盖和衣袖。 |
| 快跑 A_fast_run | 1.03 秒 | 正面投影中双踝有约 7.7 cm 的最大反序间距，能看到交叉腿；建议只作为冲刺上身节奏参考。腿部需要重做落脚线与膝盖控制。 |

速度为初次重定向后的承重踝部估算。三段均使用单个全段地面高度修正。根据源踝高度选出的近地采样中，试验走路的鞋底相对平面约为 −0.2 至 1.9 cm，跑步约 −0.6 至 1.7 cm，说明还需按实际接触点做足部 IK 校正。试验通过独立 Godot 场景检查，可用于进一步调校。配套图中每一列的正面与侧面使用相同的动作帧。

## 复现试验

从仓库根目录运行以下命令。试验输出保存到单独的目录，并使用项目安装的动作库。

```sh
blender -b art/characters/shen_zhao_knee_aligned/shen-zhao-knee-aligned.blend \
  --python-exit-code 1 --python scripts/blender/retarget_shen_zhao_action_trial.py -- \
  .agents/skills/continuous-action/assets/A.blend \
  .agents/skills/continuous-action/assets/A.catalog.json \
  "${TMPDIR:-$PWD}"/shen-zhao-retarget-trial.blend

blender -b "${TMPDIR:-$PWD}"/shen-zhao-retarget-trial.blend \
  --python-exit-code 1 --python scripts/blender/export_shen_zhao_action_trial.py -- \
  "${TMPDIR:-$PWD}"/shen-zhao-retarget-trial.glb
```

[原速预览视频](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/shen_zhao_retarget_review/shen-retarget-preview.mp4) · [正面和侧面关键帧](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/shen_zhao_retarget_review/shen-retarget-keyframes.png)
