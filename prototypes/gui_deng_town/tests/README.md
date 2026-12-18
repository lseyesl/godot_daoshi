# 回归测试索引
- [场景目录与离线重建边界](../scenes/README.md) · `godot --headless --script tests/validation/scene_layout.gd`

在 [Godot 工程根目录](../README.md) 运行。新检出先安装 [Terrain3D](../terrain/README.md)，再执行 `godot --headless --import`。用 Godot 4.7.2 按固定 60 FPS 运行，检查退出码及日志中的脚本错误。

## 常用入口
- 归门记忆、住户木牌、账簿夹签和存档兼容使用 `godot --headless --fixed-fps 60 --script tests/story/return_memory.gd`。图形复拍用 `godot --resolution 1024x640 --script tests/story/return_memory.gd -- /tmp/return-views`。
- 探索声源与剧情让位用 `godot --headless --fixed-fps 60 --script tests/story/discovery_audio.gd`。
- 夜间异常与中断用 `godot --headless --fixed-fps 60 --script tests/story/house_anomalies.gd`，图形模式复拍用 `godot --resolution 768x480 --script tests/story/house_anomalies.gd -- /tmp/house-views`。
- 灯影巷五机位昼夜一致性、阴天光照、灯笼摆动与雾区复现、石阶上行与下行使用 `godot --headless --fixed-fps 60 --script tests/architecture/lantern_lane.gd`。
- 中模生成器与手绘院落用 `godot --headless --script tests/architecture/mid_poly.gd` 和 `godot --headless --script tests/architecture/mid_court.gd`。单包验证可在独立工程复制前一个测试脚本，在 -- 后指定 buildings、roofs、paths、rocks、scatter 或 paint。
- 木构立面、碰撞、自定义窗与存取回归用 `godot --headless --script tests/architecture/timber_facade.gd`。可单独复制建筑插件和该测试运行。
- 屋脊、重檐、重复构建与存取用 `godot --headless --script tests/architecture/crown.gd`，仅需 procedural_roofs。

```bash
# 剧情回归，包含两条实走分支。可在命令尾追加日志目录
bash tests/story_suite.sh
# 按分类直接运行，或沿用旧命令
godot --headless --fixed-fps 60 --script tests/story/red_walk.gd -- reverse
godot --headless --fixed-fps 60 --script tests/red_walk.gd -- reverse
```

[剧情套件](story_suite.sh) 依赖 Bash 和 GNU timeout，遇错停止。它只覆盖指定组合，改《红线》还要单独运行 red_walk。下表参数放在 `--` 后，不带参数运行默认检查。截图用图形环境并去掉 `--headless`，先建独立输出目录。基线模式仅作比较，不能代替正式检查。

## 建筑与室内

- [inn_kit](architecture/inn_kit.gd) — 客栈进门与上下楼
- [interiors](architecture/interiors.gd) — 室内外通行
- [procedural_kit](architecture/procedural_kit.gd) — 建筑、屋顶、曲线与散布，图形模式可传 PNG 文件路径
- [street_fit](architecture/street_fit.gd) — 街屋道路贴合
- [street_kit](architecture/street_kit.gd) — 路口、平台与台阶

## 角色与动作

- [character_matrix](characters/character_matrix.gd) — 模型与动作组合
- [character_standalone](characters/character_standalone.gd) — 独立骨架映射与重开
- [character_system](characters/character_system.gd) — 角色系统接口
- [character_variation](characters/character_variation.gd) — 角色步态差异
- [ground_contact](characters/ground_contact.gd) — 足底与衣摆接地，可传 baseline
- [shen_zhao_gait](characters/shen_zhao_gait.gd) — 沈照步态
- [sleeve_clearance](characters/sleeve_clearance.gd) — 袖口穿模，可传 quick、blend 或 baseline

## 天气、水体与声音

- [ambient_audio](environment/ambient_audio.gd) — 区域环境声
- [day_night](environment/day_night.gd) — 昼夜时钟
- [day_night_v2](environment/day_night_v2.gd) — 云层、月相与 HDRI
- [environment_influence](environment/environment_influence.gd) — 影响图与遮蔽
- [local_fog](environment/local_fog.gd) — 局部雾
- [river_water](environment/river_water.gd) — 河道与涟漪
- [town_atmosphere](environment/town_atmosphere.gd) — 镇内氛围
- [waterfall](environment/waterfall.gd) — 瀑布与撞岩
- [weather_close](environment/weather_close.gd) — 关窗时停止音频。用实时命令 `godot --headless --script tests/weather_close.gd`，固定帧率加速可能让混音器来不及释放资源
- [weather_system](environment/weather_system.gd) — 降雨、湿润和恢复

## 材质

- [material_library](materials/material_library.gd) — 预设、网格与预览
- [material_library_integration](materials/material_library_integration.gd) — 双院联动与重复构建

## 剧情运行时
- [三盏阳火](story/survival.gd) — 正式镇禁忌、声画与存档。连续实走见[存续验收](../../../docs/design/player-survival-v1.md)。

- [story_edges](runtime/story_edges.gd) — 流程边界
- [story_quests](runtime/story_quests.gd) — 任务依赖
- [story_regions](runtime/story_regions.gd) — 区域和检查点
- [story_runtime](runtime/story_runtime.gd) — 事件运行时
- [story_save](runtime/story_save.gd) — 存档与恢复
- [story_sequence](runtime/story_sequence.gd) — 演出顺序、暂停与取消
- [story_standalone](runtime/story_standalone.gd) — 独立锚点和重载
- [story_validation](runtime/story_validation.gd) — 剧情引用与静默模式
- [story_walk](runtime/story_walk.gd) — 实走序章，传 chapter 走《住一宿》两轮，分别从账簿与桥钩开始

## 单元剧与交互
- 第四间客房 — [阶段约束](story/fourth_memory.gd)、[进出与存档](story/fourth_room.gd)和[正式路线](../tools/art_validation/town/fourth_room_walk.gd)。

- [bridge_ritual](story/bridge_ritual.gd) — 桥头仪式与重试
- [court_echo](story/court_echo.gd) — 庭院回声
- [episodes](story/episodes.gd) — 单元故事，可传截图目录
- [exploration_director](story/exploration_director.gd) — 探索导演与触发顺序
- [inner_bell](story/inner_bell.gd) — 内院钟声与印记
- [one_night](story/one_night.gd) — 《住一宿》流程
- [red_walk](story/red_walk.gd) — 《红线》，可传 reverse 反序、early 提前到访或 movie 跑步。截图目录须放首位并用绝对路径
- [resident_catalog](story/resident_catalog.gd) — 住户目录，可传导出 CSV 文件路径
- [resident_visit](story/resident_visit.gd) — 入户调查
- [temple_walk](story/temple_walk.gd) — 寺院钟鼓实走

## 地形与路线

- [terraces](terrain/terraces.gd) — 高台
- [terrain_study](terrain/terrain_study.gd) — 山体与崖石
- [valley_route](terrain/valley_route.gd) — 山谷路线，传 night 检查夜路

## 美术检查

- [art_review](validation/art_review.gd) — 验收插件、机位与报告
- [art_validation](validation/art_validation.gd) — 主镇几何、材质与建筑部件

## 植被

- [tree_detail](vegetation/tree_detail.gd) — 细节与配色
- [tree_generator](vegetation/tree_generator.gd) — 树种生成与可重复性
- [tree_growth](vegetation/tree_growth.gd) — 生长约束与旧版基准
- [tree_planting](vegetation/tree_planting.gd) — 批量种植与手工节点保护
- [tree_standalone](vegetation/tree_standalone.gd) — 独立树木插件

## 兼容与维护

根目录同名 .gd 仅继承分类脚本，保留既有命令、参数和退出码。维护时改链接指向的实现。复制单个测试到独立插件工程时取分类目录里的实现和对应 UID。旧版生长基准 [tree_v1.json](tree_v1.json) 继续保留原路径。新增测试直接放入对应分类并补充索引，只有既有命令才需要兼容入口。批量运行时不要同时枚举顶层入口和分类实现。

### 《借伞》

- `godot --headless --fixed-fps 60 --script tests/story/umbrella_walk.gd` 从山口实走，不传送。不取客栈证物，验证读纸、借还、试敲、老槐候暮、停步回响、多敲与送别。
- `godot --headless --fixed-fps 60 --script tests/story/umbrella.gd` 定点验证抢敲、天明、读档、跨轮记忆、掌柜演出互斥、两种完成顺序与渡牌保留。
- `godot --headless --fixed-fps 60 --script tests/story/umbrella_revisit.gd` 验证四次停步的变化、先借伞再读纸、跳过练字纸直接送别及跨轮补读。

### 手绘样板
- `godot --headless --script tests/materials/art_style.gd` 检查单独换肤和材质共享。
- `godot --headless --fixed-fps 60 --script tests/materials/painted_samples.gd` 顺序检查入口、客栈、老槐、返回入口与空格还原。

### 正式小镇技术美术回归

- `godot --headless --fixed-fps 60 --script tests/validation/town_review.gd` 校验地标匾座、四个支路标识、观瀑台投影、双肩巷口视线和静态批次距离。
- `godot --headless --fixed-fps 60 --script tests/runtime/yard_camera.gd` 继承两轮剧情实走，记录后院转身最小镜头距离。需配合 [巡查复拍](../tools/art_validation/README.md) 复查实际遮挡。

### 环境生物

在工程目录执行。第一项需要图形设备，其余各项支持无窗口运行。

```bash
godot --audio-driver Dummy --script addons/ambient_wildlife/check.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/forage_check.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/field_trial.gd
godot --headless --fixed-fps 60 --script addons/ambient_wildlife/navigation_check.gd
godot --headless --fixed-fps 60 --script tests/environment/wildlife_events.gd
godot --headless --fixed-fps 60 --script tests/environment/town_wildlife.gd
```

导演系统的姿态叠加、声音边界、显隐和存取用 `godot --headless --fixed-fps 60 --script tests/story/director_studio.gd`。复拍后可追加 `-- /tmp/town-shots/slot-001.take /tmp/town-shots/slot-002.take` 比对两机位的动作轨。独立工程用 `godot --headless --script addons/director_system/check.gd`。

### 恐怖事件 · 多一步

空工程复制插件后运行 `godot --headless --script addons/horror_event_system/check.gd`。主镇执行 `godot --headless --fixed-fps 60 --script tests/story/one_more_step.gd`，核对夜间两次停步、回望换位、白天、逆行、跑过、读档、回门和打断。复拍参数见[复拍说明](../tools/art_validation/README.md)。
