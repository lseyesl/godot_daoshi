# 守灯掌柜 v02 · 检测和返修

以 v01 的 Blender 源文件为基线。A Pose 正、侧、背面分别按中线、头顶和鞋底配准，前后锁定正交相机、画幅、光照和阈值。T Pose 图供构造参考。角色继续采用静态 A Pose。

- `check_regional_differences.py` 检查完整剪影，以及头颈、肩袖、袍摆、鞋区的固定裁框。
- `check_interior_differences.py` 对整幅共有前景扫描颜色和边缘，并用手工标注的参考和 Blender 物体颜色渲染单独复查头发、发带、胡须和交领。
- 外轮廓容差为 5 像素，最小连续块为 30 像素，内部外观色差阈值为 19。内部部件在共有轮廓内检测，细部的边缘像素或遮挡会影响可评估范围。可结合原始画面对照阅读差异图。

| 视角 | 全身剪影 IoU | 超阈值连片色差占可比较前景比例 |
|---|---:|---:|
| 正面 | 0.822 → 0.863 | 15.9% → 12.2% |
| 侧面 | 0.819 → 0.869 | 50.4% → 21.8% |
| 背面 | 0.801 → 0.871 | 62.9% → 13.3% |

侧头区域剪影 IoU 从 0.531 到 0.697。这项数据衡量指定裁框里的剪影重合度。边缘与内部部件继续保留单独的检测结果。

## 文件

- `innkeeper-comparison.png` 和 `innkeeper-head-comparison.png` 是参考、原版和返修版的同尺度对照。
- `innkeeper-silhouette-diff.png` 和 `innkeeper-interior-diff.png` 是前后两版的脚本差异叠图。
- `innkeeper-repair-differences.md` 记录修前差异、合并后的优先级、复测和重开项。
- `innkeeper-check-reports.zip` 收录原版和返修版的检测配置、JSON、差异图和部件标签。

人体底网格来自 Blender Studio [Human Base Meshes](https://studio.blender.org/films/human-base-meshes/)，CC0。手部来自 Snow Rig (CC) Blender Foundation | studio.blender.org，按 CC BY 4.0 使用，包含镜像、缩放和腕部转角调整。[Snow v4](https://studio.blender.org/characters/snow/v4/)
