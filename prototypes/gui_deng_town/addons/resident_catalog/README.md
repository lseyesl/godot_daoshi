# 归灯镇 · 住户与物件

Godot 4.7.2 项目专用编辑器工具。打开 prototypes/gui_deng_town/project.godot，点击顶部「住户与物件」。入口未显示时，在项目设置的插件页启用同名插件。游戏内不显示此面板。

## 从物件创建单元故事入口（1.1）

1. 切到「全部」，搜「住宅可用」。当前有 12 类调查物和 14 件城镇小件。选择木桶（parts/barrel），可以在右边查看引用它的场景、节点路径和已配置的住宅。双击节点行打开所在场景，双击住宅行跳到该户。新加入的独立场景需保存并刷新目录后才会显示。
2. 可以为任何条目改标签和所属剧情 ID，点「保存资产」或「保存本户」。标签可用顿号分隔。剧情 ID 最长 48 个字符，可用小写英文、数字、点、下划线和横线，例如 ferry.return。ID 是给剧情代码使用的键，不能填写脚本路径。
3. 在木桶页选择 09 号，点「放入住宅草稿」。每户共用原有一个调查位，新物件替换原调查物，保留原昼夜文案。若住宅的剧情 ID 为空，会复制物件已保存的剧情 ID，之后两者可分开修改。已存在草稿时请先保存或放弃。
4. 调整名称与两段文字，选择「夜间首次」。检查预览后点「保存本户」。14 件小件只复用网格，按调查位限制水平大小，较矮的小件自动加木案。不会复制原场景的收集行为、脚本和碰撞。大件、植被、建筑等仍可在普通 3D 场景中手工放置。
5. 到原镇试玩，按 F2 切到夜里，按 E 或手柄 X 调查。触发时顶部显示剧情 ID、地块、资产和时段。F4 清空本户查阅记录后可重试。示例是测试用草稿，默认游戏不替换药柜。

### 剧情监听

「仅察看」只显示原有观察文字，填剧情 ID 可作分类。「首次察看」昼夜合计一次。「白天首次」和「夜间首次」分别检查该时段的首次查阅。以地块的 seen 位为准，读档不重复发送，归门后可重试。中途换资产、换剧情不会清理已读记录。多个住宅绑定同一剧情时各自触发，如需全局唯一奖励由剧情逻辑去重。

在游戏层取得 town 后接入以下信号。它在查阅状态写入后发出。监听器负责接续对白、过场或任务，不会自动执行任意脚本，也不会自动启动新章节。

```gdscript
town.dwellings.story_entered.connect(func(story_id: String, lot: int, asset_id: String, night: bool):
    if story_id == "ferry.return":
        print("渡口线索 ", lot, asset_id, night)
)
```

### 维护和定位

资产 ID 只读。住宅为 home/09，原调查物为 trace/herbs，共用陈设为 room/desk，独立场景用相对 scenes 目录去掉扩展名的路径。改显示名不改变 ID。移动或重命名场景文件时需同步迁移 residents.tres 中 metadata_by_id 的键及剧情引用。住宅的外观和文案保存在同一资源的 edits。新增住宅小件时先验证单一直接子网格、尺寸和落地情况，再加入 residents.gd 的 PROPS 并在 names.gd 补充名称。

导出 14 列，区分资产 ID、调查物 ID 和使用位置。场景位置格式为文件路径#节点路径，统计显式 ExtResource 实例。直接引用另含脚本引用，位置列不推断动态实例、间接引用或世界坐标。搜索、关联图与导出使用已保存数据，草稿只用于预览。

## 查阅和复用

- 默认列出街屋。左上分类切到「全部」，可以按地块、中文名、观察文字、标识或路径搜索。例如搜「安神散」，点选住宅，双击右侧线索切到关联住宅。左键拖动旋转，滚轮缩放，复位恢复视角。白天和夜间可切换，普通住宅可选择近看或全屋。
- 在「调查物」选中药柜等类型，可查哪些住户正在使用。在独立 3D 场景中点「加入静态陈设」可放一份网格副本。它没有调查逻辑或碰撞，也不会跟随造型脚本更新。需要可调查物时请在街屋页改该户的造型。
- 在城镇组件、寺院组件、建筑分类选择独立场景，双击直接引用查看使用处，点「打开源文件」修改共享资源。点「加入当前场景」会在当前 Node3D 根节点的局部原点创建实例并选中，可移动、撤销、重做。放置后检查尺度、碰撞和通道，再保存场景。浏览不会自动向原镇写入实例。
- 新增组件后点「刷新目录」。点「导出筛选结果」在项目用户目录生成 UTF-8 CSV 并尝试定位文件，导出的是已保存数据，包含昼夜文字和关联位置。清空搜索、选「全部」可导出全表。表格仅供查阅，不支持回写。

## 修改和试玩

1. 选街屋，修改造型、名称（最多 16 字）和昼夜观察（各最多 40 字，单行）。更换造型会更新名称，保留原观察文字，请同步核对剧情。
2. 切换住户保留草稿。「放弃」撤回本户草稿。「恢复初始」载入默认值，再点「保存本户」才删除覆盖。关闭编辑器前请逐户保存，刷新会提示放弃全部草稿。遇到外部修改冲突时先复制未保存内容，再刷新核对。
3. 「保存本户」写入 scenes/interiors/residents.tres 的 edits 和 metadata_by_id，优先于 residents.gd 的默认值。关联线索由 LINKS 定义，同类关系按已保存的造型计算。若修改剧情关联，需同步维护 LINKS。
4. 「到原镇试玩」独立启动 visit.tscn，使用已保存配置，默认定位所选住户。游戏窗口中 F2 切换 14 点和 22 点，F3 回到本户，F4 清除本次试玩该户的昼夜查阅状态。按 E 或手柄 X 调查。试玩用 user://resident-preview.cfg 传递地块和时段，不调用正式读档、存档。停止试玩后再切换住户启动。
5. 房间预览复用地块尺寸和陈设生成逻辑，墙面、镜头和光照为预览设置。实际走位、遮挡、剧情演出和光照请在原镇试玩检查。

## 目录边界

| 分类 | 当前条数 | 来源 |
| --- | ---: | --- |
| 街屋 | 50 | terrain/plan.gd，47 户可编辑，1 号客栈、30 号纸扎铺保留手工场景，3 号封门铺保留专属交互 |
| 调查物 | 12 | scenes/interiors/keepsakes.gd |
| 室内陈设 | 9 | room.gd 与 deep_house.gd 的预览分组，共用网格请从源脚本修改 |
| 城镇组件 | 84 | scenes/parts |
| 寺院组件 | 43 | scenes/temple_parts |
| 建筑 | 9 | scenes/buildings |

后三类递归扫描 .tscn。直接引用仅统计 scenes 和 scripts 中 .gd、.tscn 的双引号完整场景路径，不含动态拼接、间接加载和运行时实例计数。204 项含住宅、分组及可复用场景，不能作为全镇独立物品数量。运行时剧情特效、临时道具、角色和植被不在本目录中。

## 验证

在 Godot 项目目录运行以下命令。第一个脚本使用临时资源测试保存与回读，可在命令末尾加 -- "${TMPDIR:-$PWD}"/catalog.csv 导出正式目录。

```sh
godot --headless --script tests/resident_catalog.gd
godot --headless --fixed-fps 60 --script tests/resident_visit.gd
godot --headless --fixed-fps 60 --script tests/interiors.gd
godot --script tools/art_validation/resident_catalog.gd -- "${TMPDIR:-$PWD}"/resident-screens
```

## 住宅空间 2.0

选街屋后切到「首层俯视」查看首层家具、楼梯与隔断。滚轮缩放，切回「近看」或「全屋」恢复透视旋转。工具栏下方显示实际选中的布局名称，楼上的细节可通过「试玩」查看。预览沿用地块尺寸、门偏移和家具生成逻辑，墙面与照明以实景为准。

「户型设置」在检查器打开 `scenes/interiors/layout_settings.tres`。在 Styles 中用整数门牌作键，值填户型中文名或“原版”。移除条目即恢复自动选型。Locks 以整数门牌为键，子字典使用家具键和 Vector2 中心位置（米）。例如在 4 号指定“单间混居”之后，可为 main 填 Vector2(-1.35, 0.78)。外层键是整数，子键是字符串。确认保存资源，再按「复位」查看结果。设置面板和调查文案分别保存。

选择有冲突的方案、输入不存在的家具键、将柜子锁入门口或窗边时会回退。19、21、25 号专属陈设及独立内景不接受覆盖。候选表、家具键和验收见仓库 docs/design/household-layout-v2.md。

### 住宅家具库

在「住户与物件」选择普通街屋，查看尺寸栏中的户型、灯桌、灯盏、调查台和坐具。列表只显示这户实际生成的款式。切换「全屋」或「首层俯视」可看家具组合。独立内景、特殊后墙、剧情与手工样板、锁定过基础家具的房屋保留原陈设。家具随住户确定，不在重入时随机刷新。

家具通过 `scenes/interiors/furniture_kit.gd` 与住宅批量合并。复用已有 Timber 和顶点色材质，不另外加载网格或生成物理体。库内款式不单独占用调查物 ID，也不改写存档。原调查台的内容仍由 keepsakes 或自选物件生成。自选物件自带展示架时，沿用其原支撑。

| 类别 | 选型依据 | 款式 |
|---|---|---|
| 灯桌 | 家境 | 穿枨板桌、双屉书案、束腰漆案 |
| 灯盏 | 家境 | 陶油盏、青瓷灯、铜座灯 |
| 调查台 | 职业与用途 | 格柜、条板架、箱座，另复用三种桌案 |
| 坐具 | 家境与已有座位 | 叉脚凳、编席凳、鼓凳 |

在已有的房间网格中复用时，调用 `Kit.new(mesh,kind,means)`，家境取 0～2。坐标原点在家具底面中心，正面朝 -Z。调用 `writing(p)` 放置灯桌，火苗由房间单独控制。调用 `support(p,w,d,h,model)` 按调查台原有高度生成桌架，调用 `stool(p,w,d)` 放置坐具。只按原有占地使用，新增位置需在布局层另行检查碰撞和净空。

工程目录下复验与复拍示例

```sh
godot --headless --script tests/architecture/furniture_kit.gd
godot --headless --fixed-fps 60 --script tests/architecture/household_groups.gd
mkdir -p "${TMPDIR:-$PWD}"/furniture
godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/furniture furniture light06 light13 light08 object16 object18 object38
```

### 寝具与储藏

`scenes/interiors/household_storage.gd` 在已有床、矮柜、箱篓和架子的占地中生成模型，沿用房间合批、顶点色材质和原有碰撞。门板、屉面、箱扣均为静态陈设。住户预览中的名称跟随实物，不新增可调查线索。

| 陈设 | 选择规则 |
|---|---|
| 首层床 | 家境依次使用草席板床、格扇架子床、围子漆床。育儿户多一只小枕，织染户被面有织纹。横放的床保留脚端开口。 |
| 二楼寝具 | 保留外壳床架，增加折边棉被，富户配侧帐。 |
| 矮柜与行李箱 | 按家境选板条木箱、包铁衣箱、铜扣漆箱。 |
| 小件收纳 | 磨户用带盖粮缸，其余已有小篓位置用编竹篓。 |
| 层架 | 织染、育儿、戏班配格门衣柜，纸户用纸匣柜，其他储藏架用粮架。右侧仍展示住户物件。 |

首层有后墙高床时，取消与床架重叠的程序化装饰层架。独立房间、手工样板、剧情保护户、锁定家具与原版回退不套用。使用同一份住户配置重进房间保持款式稳定。

```sh
godot --headless --script tests/architecture/household_storage.gd
godot --headless --fixed-fps 60 --script tests/architecture/household_groups.gd
godot --headless --fixed-fps 60 --script tests/architecture/household_layouts.gd
mkdir -p "${TMPDIR:-$PWD}"/bedding
godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/bedding bedding bay27 bay04 bay40 bay14 bay38 bay41
```

### 厨房和职业用品

在「住户与物件」里选街屋，切到「全屋」或「首层俯视」。尺寸栏会列出实际生成的器具。已有调查物仍由原来的资产 ID 和文案驱动。灶台、梭子、染缸等均为静态陈设，不会触发任务。

`scenes/interiors/trade_furnishings.gd` 接收房间已有的木作、陶器和织物绘制工具。只替换生成户中原有的灶台或工作台陈设，继续由 RoomPlan 生成原尺寸碰撞。剧情保护户、手工样板、带手动锁的布局和回退布局继续使用旧款。默认有 15 户灶台、9 户作坊接入，其他户保持原样。

- 家境决定夯土、青砖或釉砖灶，以及橱门、漆色、器物釉色和纸灯色。做饭的人家装碗橱，渔户配竹鱼篓和挂网，药户配药碾和药草，磨户沿用量粮斗，更夫放更梆。
- 日常收拢时盖上锅盖，备货时放蒸笼并添柴，正在使用时留汤勺。织户有梭子、经线和卷布轴，染户有靛染缸、搅杆和晾布。纸户可见裁纸、竹条、浆糊和纸灯，制作中的灯笼会露出部分骨架。
- 选型只读住户的职业、家境和生活习惯。同一住户重进时不会刷新。核验时要保留柜台、隔扇和楼梯遮挡。

工程目录下运行

```sh
godot --headless --script tests/architecture/trade_furnishings.gd
godot --headless --fixed-fps 60 --script tests/architecture/household_groups.gd
mkdir -p "${TMPDIR:-$PWD}"/trades
godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/trades trades trade39 trade16 trade26 trade18 trade41 trade17
```

仅保留输出目录和 trades 参数可复拍全部 24 户。图像为固定机位的日间实景，暂时隐藏主角与 HUD。

### 个人生活用品

在「住户与物件」中按地块查看用品。自动布置的 31 户使用同一套住户资料，重复进屋保持原样。剧情指定的 13 户沿用原陈设。修改 scenes/interiors/personal_effects.gd 可扩展组合。

- 职业决定灯下做什么。戏班有胭脂盒，渔户有补网梭，守夜人把旧钥匙放在家书旁。
- 家境影响用料和工艺，例如木箍盆与铜盆、素木与描金漆匣。生活习惯影响物品的数量与收放方式，例如捆好的信件、摊开的信纸和备存药瓶。
- 柜面按可用宽度、深度和原有用途放置洗漱用具、衣物或玩具。布鞋收在桌下。用品随家具合批生成，不增加碰撞体和调查点。铜镜使用静态着色，家书仅为装饰。

从工程目录运行测试及选拍。删除 personal 后面的机位名可拍摄全套。

```sh
godot --headless --script tests/architecture/personal_effects.gd
godot --headless --fixed-fps 60 --script tests/architecture/household_groups.gd
mkdir -p "${TMPDIR:-$PWD}"/personal
godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/personal personal desk04 desk14 desk32 life08 life41 shoe08
```

### 离家时的生活痕迹

微小的生活状态随原住宅网格生成，再次进屋保持一致。住户调查、灯火开关和存档仍由游戏原有系统负责。仅在启用自动家具且有对应支撑面时绘制。

- 小桌按行业配剩菜、鱼骨或枣糕，家境决定陶碗和釉色。忙碌人家的碗筷错开，桌面有洒落的饭粒。
- 靠墙矮桌下留包袱、渔绳和空罐。衣架台面宽度达到 1.52 米才扩杆晾晒。
- 收拾整齐的住户保留平整被面与闭合柜门。其他人家按习惯改变被角、叠衣层数和移门开度。衣柜在原柜深内错轨，不向过道开门。

以下命令复测支撑面、旧碰撞范围和交互，再按正式游戏日间光照拍摄。省略 traces 后面的机位名可输出 19 张，包括整齐住户的对照图。

```sh
godot --headless --script tests/architecture/personal_effects.gd
godot --headless --script tests/architecture/household_storage.gd
godot --headless --fixed-fps 60 --script tests/architecture/household_groups.gd
mkdir -p "${TMPDIR:-$PWD}"/household-traces
godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/household-traces traces use_tea35 use_linen41 use_rack32 use_bed36 use_supper08
```
