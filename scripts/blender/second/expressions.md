# 归灯镇人物表情 v08

[模型和预览](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v08/models)

打开 expressions.png 对照 11 人，单人同名 PNG 为九宫格。七种情绪来自 innkeeper_expressions.gd 的 PRESETS，另附闭眼峰值与说话峰值。所有画面从导出的 GLB 回读渲染。说话展示 jaw_drop 0.73 和 pucker 0.3 的组合，不含音频、音素分析或动画轨道。

同名 .blend 保留可编辑底模及衣物遮罩，.glb 用于引擎。掌柜绑定 InnkeeperFace，其余绑定 SpiritFace。沿用 innkeeper_expressions.gd 的 bind、set_expression、blink 和 speech。切换模型后重新绑定。表情网格包括可见皮肤和随动胡须，保留原贴图材质。24 个键默认全零，支持逐侧设置。

以 v07 源文件为基线。通过瞳孔中心对齐官方 GNM Body 和 OpenXR Head 模板，再沿四边面有向边补全 17821 个头部顶点的唯一映射。将每个表情位移应用到角色自己的头型变换后减去中性坐标。调整眼睑和唇线局部 UV，为眼球、齿列、口腔设置独立颜色。纯几何中性坐标与 v07 一致，局部着色会有区别。胡须用下颌或上唇锚点近似跟随。

## 复现

在仓库根目录运行。使用 Blender 5.3.1、NumPy、SciPy、PowerShell 7 和项目 Blender 技能。准备 .local/recast 下 v07/models、body.npz，以及 v4_0 下官方 GNM V4 的 gnm_body.npz 与 gnm_openxr_head.npz。权重不随交付分发，见 GNM-LICENSE.txt。保留项目 art/characters/innkeeper_face/recipes.json。

```powershell
$r = '.local/recast'
$d = 'scripts/blender/second'
New-Item -ItemType Directory -Force "$r/v08/models"
python .agents/skills/blender-python-modeling/scripts/gnm_batch.py "$r/v4_0/gnm_openxr_head.npz" "$r/v08/keys.npz" --recipes art/characters/innkeeper_face/recipes.json
python "$d/head_map.py" $r
$ids = (Get-ChildItem "$r/v07/models/*.blend").BaseName
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P "$d/expressions.py" -- @ids
python "$d/face_regression.py" $r
& "$d/face_sheets.ps1"
New-Item -ItemType Directory -Force "$r/lab/scripts/characters"
Set-Content "$r/lab/project.godot" "config_version=5"
Copy-Item prototypes/gui_deng_town/scripts/characters/innkeeper_expressions.gd "$r/lab/scripts/characters/"
godot --headless --path "$r/lab" --quit-after 3 --script (Resolve-Path "$d/verify_faces.gd").Path -- (Resolve-Path "$r/v08/models").Path
```

以日志末尾 Validated 11 faces and 264 channels 为准。Godot 4.8 独立工程实际加载 11 个模型，检查骨架、各键非零形变、预设、眨眼、口型和复位。face_regression.py 比较新旧模型的中性位置集合及衣物、配件网格流。此版本未替换正式游戏资源，未验证 Godot 4.7.2 全剧情演出。
