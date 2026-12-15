# Procedural Trees 2.0.0 验收报告

[HF 成果目录](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/gui_deng_town/procedural_trees_v2)　·　[仓库使用说明](../../../prototypes/gui_deng_town/addons/procedural_trees/README.md)

先看 compare.jpg。左右对照双方均用近景 2.0，保持 460 / 212、光照、机位和树位固定。每组在 shots 下有 off、on、debug、roots、detail、wind1、wind2、step1、step2 共九张 1152×816 实拍。TreeStudies.zip 是可导入的样板工程，默认打开枯槐。procedural_trees-2.0.0.zip 只含独立树插件。用 Godot 4.7.2 导入，其他样板通过 examples 目录 F6 启动。空格切换，Tab 循环变体，D 看骨架，W 试风，R 重建。

## 实施与边界

1. 先检查并保留 1.0。valley、landscape_builder、temple_hillside、ridge_dressing 及 grove 仍直接使用旧生成器。生成器、批量布置和注册脚本原样保留。四种旧网格的顶点与颜色原始字节 SHA-256 在 tests/tree_v1.json，同引擎复算全部一致。
2. 近景通过显式 Growth 进入独立骨架、局部空间引导、场地检测、根系和合并网格构建。旧入口、Distant、材质覆盖与人工子节点均有回归。原镇场景、地形、任务、剧情及既有未提交工作未由本轮改写。
3. 逐组测试实际三角面，以独立分离轴检测复核。初版修正了构图裁切、柳根遮挡、浅色过曝及人工目标把主干推向道路的问题。改用两端都在墙外的样本复验。
4. 新增或更新的工程文件包括 addons/procedural_trees 下的 plugin.cfg、README.md、tree.gd、growth_profile.gd、growth_space.gd 和 growth.gd，examples 下 tree_growth.gd 及四个 tree_*.tscn，tests 下 tree_growth.gd、tree_standalone.gd、tree_v1.json，tools/art_validation/tree_growth.gd，相关 UID、仓库 AGENTS.md 和本报告。

## 四组验收

| 样板 | 实测与复核 |
|---|---|
| tree_courtyard | 墙厚 0.06 m，檐厚 0.055 m。无避障时相交三角面分别为 29、16。只有墙时保留越墙枝，加檐后两处均为 0。整体平移旋转后再测仍为 0，移走后骨架与顶点哈希恢复。 |
| tree_bank | 实际 Environment Influence 泉水标记左右切换，主叶团中心平均局部 X 由 +0.964 m 变为 −1.451 m，反向强引导后为 +1.416 m，根位固定。验证湿染、图边界、缺图、暴露度偏好和降雨不触发重建。 |
| tree_cliff | 树干偏谷侧。六条根各四次地面采样，末端埋入。整组旋转平移后贴地与相对方向保持。移去下坡地面后仅保留有支撑的根，无地面时所有外露根省略。 |
| tree_avenue | 无碰撞道路盒，静态相交三角面 321 → 0。保留 249 组扇叶。主动引向道路也不侵入，撤盒后恢复。 |

## 性能与预算

Linux 云端 AMD EPYC 9V74，4 核配额。Godot 4.7.2 stable，无窗口固定物理步长。首次为单树第一次构建，重复为同一棵树再生成 10 次的均值，包括生成与 ArrayMesh 提交，不含引擎启动、排队、调试绘制和屏幕渲染。极限列为 460～479 连续 20 次高负载重建中的最大值。静置逐树观察 60 个物理帧，四者均为零次重建且物理回调关闭。耗时会随运行环境波动。

| 树种 | 旧版面数 | 默认面数 / 上限 | 极限实测 / 上限 | 首次 ms | 重复 ms |
|---|---:|---:|---:|---:|---:|
| 山松 | 1102 | 1430 / 2000 | 3598 / 3600 | 2.513 | 2.204 |
| 枯槐 | 554 | 1176 / 1600 | 2464 / 2600 | 2.210 | 1.726 |
| 垂柳 | 3548 | 5640 / 6400 | 8200 / 8200 | 9.533 | 8.637 |
| 银杏 | 1466 | 2686 / 3200 | 4200 / 4200 | 4.654 | 4.311 |

旧远景松 114 面，低于 150 面。四个开启适应的样板按院墙、河岸、山崖、道路顺序分别为 1096、5048、1230、2400 面。物理查询为 166、0、24、0。影响图读取和禁入盒本地运算不计物理查询。高密度柳条最昂贵，建议限用于近景。

## 测试与已知限制

- 主工程导入通过。tree_generator、tree_planting、tree_growth、environment_influence、art_validation、tree_standalone 全部通过。tree_growth 共 806 项断言，含 6 种网格复用上限、查询截断、自身碰撞排除、首次失败和保留有效结果。日志中两次 T1 冲突警告来自主动封闭测试。
- 另建空工程只复制树插件，验证编辑器启用、禁用、再启用与禁用，脚本创建节点、改参、保存重开、调试清理通过。附带的样板工程另跑 806 项断言通过。未人工逐项点击检查器。
- 实拍使用 Compatibility、Mesa llvmpipe 软件渲染。目视对比风材质两个时刻及局部细节。墙、檐、道路另按 0.109 m 扩张检查通过，覆盖样板松风着色器默认强度的水平位移上界。垂柳风幅更大，未对任意着色器或整段动画做连续碰撞保证。未测目标显卡帧率。
- 仅支持直立单位缩放。保守包围体可能提前修剪。外部场地变化手动重建。按需求保留森林和树列 1.0，不包含逐树适应、自动 LOD 或根系包石。需求内自动测试无未通过项。
