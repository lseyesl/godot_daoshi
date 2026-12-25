# 归灯镇人物第二版 · 参考图驱动的 GNM 与 TripoSG 试装

[模型和实模渲染](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v02/models) · [新参考图](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v02/refs) · [原始分件](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v02/raw)

本版没有导入游戏旧角色网格。11 张新角色设计图每张从左到右为正面、背面、独立衣装。沈照图名 shen，其余图名对应模型。背面属于新设计，正背之间的侧面、发饰连接、饰物深度及衣服内层依靠建模推定。这里的单人 PNG 和 gallery.png 均从候选 GLB 重新导入并渲染。合影按画面重新排列身高。每人另有试姿 PNG，沈照附背面。

## 模型用途

- 每人一份 .blend 和一份 .glb。Blender 保留 GNM 完整可编辑底模、遮罩、原生骨架、服装分件和内嵌贴图。默认衣物覆盖区已遮罩，GLB 应用了遮罩。模型为米制，Blender 中 Z 向上、-Y 向前。
- 使用 Google GNM Body V4 的头身手、权重、手指关节和骨架生成器。沿关节拟合身体与静置骨骼，按参考图设置肩宽、体态和脸部比例。新造型按图独立制作帽子、发髻和部分道具。纹样、五官颜色和部分细小挂件仍依赖贴图。服装和面部正背分区投影，侧脸、耳侧和背光面可能有拉伸及烘入的明暗。
- TripoSG 分别推理 11 件独立衣装。原始结果有碎片、开口和封闭堵塞，未直接用作游戏网格。用衣身和袖子多层横截面约束带权重的衣片，按图调整宽度、褶量、衣长和袖口厚度。每人同名 JSON 记录原始连通性和截面采样，不能推断还原百分比。
- 候选模型供造型和绑定审阅。GLB 使用 92 骨 GNM 层级，没有旧游戏动作、形态键或角色配置，接入正式游戏前需重定向动作及挂点、重建表情、补验手持物、裙摆和行走极值。长衣下摆跟随骨盆，未做布料解算。原镇仍使用原模型。
- check.py 回读实际 GLB，检查权重和有限坐标，分别在静姿、半抬臂、抬臂屈肘转头时计算两侧袖管与露出身体的相交面数。结果在 -qa.json。只计这对网格，不涵盖隐藏身体、服装自交及道具。verify.gd 使用独立 Godot 4.8 工程检查 GLB 骨架、蒙皮和表面，详情见 godot.txt。未在 4.7.2 正式游戏里复测。

## 复建顺序

1. 在仓库根目录使用 .local/recast/v02，预建 refs、raw、models 三个子目录。把新参考图放进 refs，把本目录 parts.txt 复制到 v02。使用 lseyesl/skills 69d333d 的 blender-python-modeling 与上一级 recast 说明的 Google GNM 69a73d4、gnm_body.npz。通过技能 gnm_body.py 生成 .local/recast/body.npz。GNM 使用 Apache 2.0，衍生修改包括比例、静姿、手部姿态、贴图和遮罩。
2. 直接下载 raw 的原始 GLB 复现试装，或在 ComfyUI 本机环境执行 python scripts/blender/second/infer.py ComfyUI根目录。该脚本只为没有原始 GLB 的图推理，使用本机 ComfyUI-TripoSG a75193d3 的低显存修改与 VAST-AI/TripoSG 权重（MIT），FP16、seed 0、20 步、CFG 7、解码层 6/7。输入区间见 parts.txt。透明通道直接进入预处理。原始分件是中间结果。
3. 在 Blender 5.3.1 中依次运行下列命令。可将角色 ID 换成 parts.txt 第一列的任意多个名称。制作目录同名文件会重建，手工修改请另存。

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/blender/second/model.py -- shen-zhao keeper
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/blender/second/check.py -- shen-zhao keeper
```

4. 全员输出后使用同样的 Blender 参数执行 scripts/blender/recast/gallery.py -- --second。中文字体用 RECAST_FONT 指定。Godot 使用空工程，执行 godot --headless --path 空工程 --script verify.gd绝对路径 -- models绝对路径。核对 11 人计数。

沈照和主镇十名 NPC 的[四档运行版制作、回归与复拍](../../../docs/validation/actor-lod.md)。
