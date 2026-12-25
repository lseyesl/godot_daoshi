# 归灯镇人物精修 v07

本版为候选，未用于正式主镇。正式对照见[验收记录](../../../docs/validation/audit.md)。

[模型与预览](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v07/models) · [沿用的正背面参考图](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v03/refs)

先看 gallery.png 和 faces.png。每人的 -compare.png 上排正面、下排背面，左起为参考图、v05 实模、v07 实模。单人 PNG、-pose.png 和 -step.png 供检查斜视、屈臂和迈步。每人提供可编辑的 Blender 文件、绑定的 GLB 及测量记录。沿用 GNM V4 骨架和前轮 TripoSG 原始网格，服装按人制作，商贩和绣娘保留汉服，沈照无补丁。

按角色分别调整颊部、下颌、额角、头饰与须发，校准肩线、袖口、手腕方向和手部色调，依据参考图收放裤腿与下摆。面部细节仍依赖正背投影，侧脸、发丝、衣缘和腰间小物的立体程度有限。沈照正背面、屠夫背面的局部头部轮廓重合度低于 v05。

## 复核

两版 GLB 使用同一正交相机和脚底基线。measure.py 以透明度超过 127 的像素为前景，按参考图中心左右各取 245 像素，计算交集面积除以并集面积。silhouette.json 中 11 人正背面共 22 个视角的全身平均值由 85.46% 升至 90.39%。该指标只度量剪影，不评价五官、颜色或材质。

五组姿势共 55 次采样，手臂与衣服相交面数和同位置拆分顶点间距均为零。8 人仍有全身与衣物接触记录，见各 -qa.json 中 whole_outfit_contacts。测试不覆盖全部动作。Godot 4.8 独立载入 11 份 GLB，每份 92 骨。尚未接入正式游戏，也未验收 4.7.2 动作库与亡魂表情。

## 复做

在仓库根目录准备同级 v05/models 与 v07，后者含 parts.txt、refs、raw 和空的 models、before、after 目录。RECAST_DIR 设为 v07 的路径。沿用本目录的角色 ID 和建模技能依赖。以下以沈照为例，其余角色同样执行，最后一次性生成统计和对照页。

```powershell
$d = 'scripts/blender/second'
blender -b --factory-startup -P "$d/model.py" -- shen-zhao
blender -b --factory-startup -P "$d/check.py" -- shen-zhao
blender -b --factory-startup -P "$d/compare.py" -- before shen-zhao
blender -b --factory-startup -P "$d/compare.py" -- after shen-zhao
python "$d/measure.py"
& "$d/sheets.ps1"
blender -b --factory-startup -P "$d/../recast/gallery.py" -- --second
```
