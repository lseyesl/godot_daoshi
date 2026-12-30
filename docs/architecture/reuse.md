# AI 与维护者的复用指南

[入口](../README.md) · [选组件](plugin-catalog.md) · [决策](../decisions/README.md) · [执行规范](../standards/README.md)

## 动手前

1. 明确对象与运行入口。区分修改正式战役、单章、独立样板、生成脚本或仅回答问题。查看 git status，保留用户已有修改。
2. 在目录按需求找组件，读其说明。进入工程用 `rg -n 'res://addons/npc_behavior/|behavior.advance' scripts scenes` 这类查询找消费者，再查存档、测试与旧实现。也查 class_name、资源引用、继承和动态加载。路径搜索无结果不能证明模块无用。
3. 列出已有功能、缺口、最小改动和复测入口。能改配置时先改配置。缺通用能力时扩展原插件并保留默认行为。跨系统的游戏规则放适配层。确认已有能力无法满足后才新增组件，并说明原因。简单任务无需另写计划书。
4. 只在本次范围内迁移。确定唯一的时间、输入、状态和动作驱动者，先迁移消费者并验证，再删除确认无引用的旧实现。保留兼容入口、资源 UID 和来源。不要因为做了样板就替换主镇。

## 项目技能

游戏仓库与 [lseyesl/skills](https://github.com/lseyesl/skills) 并列检出。先按 `../skills/index.md` 和任务选用技能，再读对应的 `.agents/skills/<名称>/SKILL.md`。技能用于制作和复核，正式采用范围由游戏的决策记录与运行入口确定。

|任务|技能|项目内核对|
|---|---|---|
|街区布局、路线节奏、自然遮挡与探索空间|`level-design`|先读[街屋尺寸规范](../standards/streets.md)，复走双向路线并用正常视角检查遮挡|
|人物、服装、表情和美术风格|`blender-python-modeling` 内的 GNM、`blender-styles`、`concept-multiview-sheet`|核对 Blender 源、运行模型和[正式美术规范](../standards/README.md)|
|角色动作编排与审查|`continuous-action`、`animation-principles`|先确认项目动作源，复测接地、握持、转身与游戏机位|
|镜头、画风参考、同帧对照|`film-directing`|镜头证据和 13 种画风参考分别见该技能的 `references/shot-evidence.md` 与 `references/visual-style-atlas.md`|
|二维分层拆件和皮影|`2d-cutout-animation`、`shadow-puppet-image`、`shadow-puppet-animation`|区分分件、图像和镜头制作，保留已有清单和动作数据|
|缺陷定位、资料转换和知识整理|`issue-resolution`、`epub-xhtml-to-markdown`、`pdf-epub-to-markdown`、`query-obsidian`、`distill-to-obsidian`|按输入格式和已授权的知识库选择工具|

### 同步与迁移

本次核对上游 `49af387` 的 15 个技能。项目使用浮动检出，提交的是相对链接。上游固定版本安装工具会写入副本，不要混用同一安装目录。

1. 从游戏仓库根运行 `git -C ../skills status -sb` 核对分支与本地改动。确认跟踪上游 main 后，用 `git -C ../skills pull --ff-only origin main` 更新。首次检出可用 `git clone https://github.com/lseyesl/skills.git ../skills`，仅在目标目录不存在时执行。
2. 按 `../skills/skills.json` 的 skills 键与 directory 字段核对。例子为 `.agents/skills/level-design` 指向 `../../../skills/skills/level-design`。上游改名时同步检查调用路径，只移除已核实退役或改名的项目链接。保留普通文件和本地自建内容。
3. 运行 `python3 scripts/check_project_docs.py --skills` 检查缺项、多余链接、目标路径和技能入口。未检出技能库的环境可沿用不带参数的文档检查。Windows 需要启用 Git 软链接支持并允许创建符号链接。
4. 旧 `shadow-puppet-part-splitter` 改用 `2d-cutout-animation`。`ancient-tales-pipeline` 与 `ancient-tales-production` 已退役，仅镜头证据和画风图谱迁入上述导演技能。历史制作记录按原版本解释。
5. 技能入口可用不代表旧素材随库提供。旧脚本引用的 `continuous-action/assets/A.blend` 和 `blender-python-modeling/assets/characters/Human-Base-Bodies.blend` 在此版缺失。重建前先核实动作库、人体底模及使用授权，保留已验证的制作源。

## 常见需求

|需求|首选改动|容易重复的工作|验收|
|---|---|---|---|
|增加职业、调整出门时间|residents.gd 的职业与证据、resident_routes.gd 的路点与时段|另开时钟、每角色写寻路、把送别条件塞进插件|跨午夜、堵门、读档、晨钟及 check_town|
|改脸、衣摆或步态|先查正式资源、Blender 源和现有 GNM 工具。用 CharacterProfile 和动作配置适配|只改导出物、重新造表情驱动、复制 IK|核对通道、动作库、挂点、接地和穿插|
|加住户线索与支线|住户目录查资产 ID，单元编辑器配故事，Story Runtime 校验条件|复制交互 HUD、给线索另建存档|调查、取消、重试、跨轮与 story_suite|
|增加恐怖提示|局部声用 Audio Horror，常驻环境用 Ambient Audio，事件用 Horror Event System|剧情导演接管正常输入、双重混音|检查遮挡、字幕优先、打断与复位|
|修 VR 操作|XR System 适配手势，沿用同一调查入口|改上游 XR Tools 或另写任务判定|模拟输入加真机复核|
|调树冠、房屋或材质|查正式节点的生成、烘焙与覆盖路径，先用独立样板|只改预览、不更新派生件或全镇切换试验风格|同机位昼夜、步行穿越分级点、碰撞和性能|

## 交付时

按[测试索引](../../prototypes/gui_deng_town/tests/README.md)选择对应测试。改插件需独立载入、改参、重复生成、保存重开和真实消费者验证。交互与剧情按 AGENTS.md 跑整套。画面先留基准，再复拍。区分本次实测、旧证据、推断与未验。变更影响复用边界才更新目录或规范，结论改变时更新决策和[问题清单](../validation/audit.md)。仅回答问题无需改工程。
