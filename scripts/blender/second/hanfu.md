# 归灯镇人物第三版 · 专属汉服与连续肩袖

[模型和实模渲染](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v03/models) · [人物参考图](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v03/refs) · [TripoSG 输入和原始网格](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v03/raw)

商贩改穿交领右衽的赭色暗花长袍，配布巾、宽带和算盘。绣娘改穿浅色绣花交领襦，配红褶裙、绣绷与线轴。两人的正背面和独立衣装图已重绘，衣装由 TripoSG 重新推理。其余九人复用第二版参考图和原始推理。原始网格仅用于估计衣装截面，最终网格按图和 GNM Body V4 关节重新制作。

每人一个 Tailored_ 开头的主衣装。衣身和两袖共享顶点，肩峰高度、袖窿深度、袖山弧度、松量、褶数与手臂尺寸按人物设定。衣领内衬、裤鞋和饰物保留独立几何。手臂从脊柱到上臂、肘部渐变蒙皮。正背图投影在侧面仍可能拉伸，部分纹样和挂饰依赖贴图。

## 复建

沿用第二版的 GNM 快照及脚本环境，仓库根目录设置 RECAST_DIR 为 .local/recast/v03。将 refs、raw、models 分别放在该目录下。只有重跑推理才需要 parts.txt，复制本目录 hanfu-parts.txt 作为该清单，已有 GLB 会跳过。infer.py 的 RECAST_COUNT 默认为 11，单独推理两人时可使用只有两行的清单并设为 2。Blender 后台依次执行 second/model.py 和 second/check.py，在双短横线后传入清单第一列的人物名。recast/gallery.py 传入 --second 读取同一目录。verify.gd 在独立 Godot 工程中运行，双短横线后传入 models 的绝对路径。

## 验证范围

同名 PNG、-pose.png 和 gallery.png 均为重新导入 GLB 的渲染，合影按版面调整身高。沈照另附背面。源网格检查连通性和边界边数量。每人的 -qa.json 记录静姿、半抬臂及抬臂屈肘转头三种姿势。max_split_gap_m 表示导入后原位重合顶点的最大分离距离。arm_contacts 统计与静姿横向离中线至少 24 厘米的外侧可见人体网格相交的衣装面数。whole_outfit_contacts 还包括领口等处的接触，不能直接推断可见穿插。测试未覆盖服装自交、隐藏人体、道具或跑动极值。

本批为造型与绑定候选，保留 92 骨 GNM 骨架。独立 Godot 4.8 导入日志见 godot.txt。长衣跟随骨盆，未做布料模拟。正式工程 4.7.2 仍保留原角色，动作重定向、表情与道具挂点待接入验证。
