# 工程示例目录 v1 · 验收记录

从 旧版第72次提交 迁移。在 [工程示例索引](../../../prototypes/gui_deng_town/examples/README.md) 找到每个入口和操作。原始需求位于 HF Bucket 的 `godot_daoshi/docs/examples-structure-v1.md`。日志与复拍图分开存放在 `godot_daoshi/examples-structure-v1/before/` 和 `after/`，没有覆盖既有基准。

## 范围和方法

- AC-01 / AC-02。迁移前保留 42 个文件的 SHA-256 清单、脚本 UID、导入日志和示例副本。迁移后七个分类、14 个场景、10 个脚本与 10 个 UID 一一对应。旧路径归一化后场景和脚本内容相同。三张 HDR 的 UID 与导入参数保留，源路径和导入缓存标识更新，三张均通过原 SHA256SUMS 校验。
- 从 Git 索引检出独立工程，复制工程已安装的 Terrain3D 1.1.0，首次导入前无 .godot 缓存。Godot 4.7.2 完成 headless 导入，无丢失资源、解析失败或 UID 冲突。首次注册脚本出现一次重载取消挂起的 _notification 警告。树木冲突测试的警告在迁移前也存在。正式场景、插件内图鉴及主镇天空设置保持原样。
- AC-03。解析索引链接，在 Godot 中逐个实例化并调用输入处理函数。另用无界面编辑器打开两个建筑样板。下表为实测范围，未人工拖动编辑器控件或用耳机评价听感。

| 场景 | 实测结果 |
|---|---|
| procedural_courtyard | 房体、屋顶、道路、散布重建，参数修改与保存重开通过 |
| abandoned_inn | 检出街口、水渠、影响图，屋顶和台阶回归通过 |
| inn_walk | 实走进门、上下楼，换肩及大雨切换通过 |
| tree_courtyard | 约束开关、院墙屋檐避让和变体复拍通过 |
| tree_bank | 湿源、引导方向和树冠复拍通过 |
| tree_cliff | 坡面贴根、变体与根部近景通过 |
| tree_avenue | 道路净空、调试与风动复拍通过 |
| material_gallery | 实例化插件内图鉴并核对八个样本 |
| material_courtyard | 老化、雨区、影响图和夜景切换通过 |
| day_night | 午夜、雨势、HDRI 加载和河面联动复拍通过 |
| waterfall | 大雨、撞岩镜头切换及接触测试通过 |
| ambient_audio | 自动与手动切换、三处遮蔽值 0/1/0，录得 24.6 秒非静音音轨 |
| character_swap | 五人遍历、动作、动作库、旋转和暂停恢复通过 |
| art_review | 用临时进程覆盖拍摄目标，正侧机位各拍四时段。两次报告均通过，包含两项接地检查和一项占地检查 |

## AC-04 · 回归与复拍

以下 16 项在迁移前后分别运行，退出码全部为 0。复测在工程目录执行。

```bash
for test in art_validation procedural_kit inn_kit street_kit environment_influence \
  weather_system tree_growth material_library material_library_integration \
  day_night day_night_v2 waterfall ambient_audio character_system character_matrix art_review
do
  godot --headless --fixed-fps 60 --script "tests/${test}.gd" || exit 1
done
```

Compatibility 使用 llvmpipe 软件渲染。逐像素比较同机位 RGB，树木 36 组、客栈 10 组、材质 13 组、天空 45 组。100 组完全相同。4 组树木调试图仅耗时数字不同，每张变化面积低于 0.02%。额外运行 sky_bench 模式 3、sky_bridge 和 sky_town，共输出 19 张图，均走通 HDRI 分支。结果只说明本次复拍一致性，不能用于估计目标硬件帧率。

## AC-05 · 正式入口

以默认项目启动主镇，另指定 scenes/one_night.tscn 启动《住一宿》。两个进程各运行 50 帧，退出码均为 0，详细加载日志均无工程示例资源。该检查覆盖入口加载，未重跑完整剧情。

## 其他目录审查

1. 建议下一步为 tests 的 53 个 GDScript 测试和 tools/art_validation 的 36 个 GDScript 工具各建一份按用途查找的索引。前者由 story_suite.sh 按名称拼接，后者有 project.godot 指定的拍摄入口。先补运行参数、分辨率和输出规则，保留已有命令。
2. scripts 顶层 37 个脚本混合城镇组装、交互和单元故事。后续增加篇章时可按篇章归放新脚本，并让通用运行时继续留在 story 或插件内。现有脚本连着正式场景和剧情测试，本次未搬动。
3. scenes 已有建筑、室内、部件等分区。保留顶层稳定入口。assets 的 GLB、生成配方、贴图和导入元数据需要成组维护。插件内示例继续随插件分发。暂不建议为统一目录层数移动这些文件。
