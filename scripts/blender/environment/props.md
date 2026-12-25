# 归灯镇 · 正式器物替换清单 01 · [室内清单 02](#室内器物替换清单-02)

[决策记录](../../../docs/decisions/README.md) · [v01 原始模型](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/environment/rebuild-v01/models) · [对比与计数](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/props-v01) · [机器清单](props.json)

以 `旧版第322次提交` 为替换前基线。只升级以下七个场景的 Visual，文件名与 module_id 保持一致。点击物件名可查看场景，同目录同名 .res 是带纹理和两级简化索引的 ArrayMesh。原件通过基线提交取回。数量为主镇初始化后按模块计数，含参与合批的原节点，不代表同时可见数量。面数均为单件三角形。

|物件|来源 GLB|原镇|候选|近 / 中 / 远|数量|定位与保留项|
|---|---|---:|---:|---:|---:|---|
|[陶罐](../../../prototypes/gui_deng_town/scenes/parts/props/prop_ceramic_jar.tscn)|east-bank-kit|484|1878|560 / 280 / 160|12|井巷与北市交界、入镇摊位。保留碰撞。药铺带签药罐由 yard_work.gd 单独生成|
|[木桶](../../../prototypes/gui_deng_town/scenes/parts/props/barrel.tscn)|town-kit|180|1726|720 / 168 / 80|11|陶器摊、客栈后巷。保留碰撞。远景用画好的箍带|
|[木盆](../../../prototypes/gui_deng_town/scenes/parts/props/prop_wash_basin.tscn)|east-bank-kit|348|1198|520 / 168 / 80|2|东岸晾布架下。沿用无独立碰撞的设置|
|[粮袋](../../../prototypes/gui_deng_town/scenes/parts/props/prop_grain_sack.tscn)|east-bank-kit|132|1486|480 / 224 / 120|5|客栈后巷、货棚。沿用无独立碰撞的设置|
|[竹篮](../../../prototypes/gui_deng_town/scenes/parts/props/prop_woven_basket.tscn)|east-bank-kit|432|672|670 / 382 / 302|9|入镇摊位、候船棚。保留提梁与无独立碰撞的设置|
|[灯笼](../../../prototypes/gui_deng_town/scenes/parts/props/lantern.tscn)|town-kit|320|2078|640 / 288 / 168|51|含门面三组 20 盏、普通模块 31 盏。保留 Cord、灯纸槽 0、灯框槽 1、摇摆和路线熄灯|
|[手推车](../../../prototypes/gui_deng_town/scenes/parts/props/prop_handcart.tscn)|east-bank-kit|760|1232|1154 / 639 / 446|1|原组件在正式主镇中为 0 辆。新增在陶器摊后方，按两侧车轮处地形确定倾角，车床碰撞随整车转动|

## 后续制作

1. 先从运行场景统计 module_id，区分未加载的场景、程序生成的同类物和合批隐藏的原节点。保存基准图、包围盒、插槽、挂点、碰撞体及材质覆盖。手推车位置见 [park_cart](../../../prototypes/gui_deng_town/scripts/world/old_streets.gd)，道路索引变化时复查井巷第 5 段。
2. 旋转器物读取 [craft.py](craft.py) 的 v01 截面和候选 GLB 的材质、尺寸，重排轮廓采样。竹篮、推车从候选 GLB 分材质焊接减面。调整 [props.py](props.py) 的 levels、reduced 和 paint。纹理含 256×128 色层与 mipmap。三档共享材质及一个包围盒。引擎按投影误差选择索引，阈值 .022 和 .054 不是固定米数。多实例合批按整批范围选级。
3. 使用 Python 3.12、NumPy、meshoptimizer 0.2.30a0 与 Godot 4.7.2。将两个 GLB 放在同一目录。从仓库根目录执行下列命令，MODELS 和 OUT 为绝对路径。当前脚本处理整套七件。新增物件先扩充来源映射、材质与测试 ID，检查原始文件结构，勿对其他场景直接套用文本替换。

```bash
python3 scripts/blender/environment/props.py "$MODELS" "$OUT"
cp "$OUT/props.json" scripts/blender/environment/props.json
cd prototypes/gui_deng_town
godot --headless --script ../../scripts/blender/environment/install_props.gd -- "$OUT"
godot --headless --fixed-fps 60 --script tests/architecture/painted_props.gd
```

4. 检查差异，确保原有节点 ID、形状和元数据没有变化。新增摆放要检查坡度和真实通行。按[复拍索引](../../../prototypes/gui_deng_town/tools/art_validation/README.md)记录每档图元、轮廓、主镇日夜与步行开销，复查 town_atmosphere、street_fit、north_market、lantern_lane、town_review 和 story_suite。保留原版对照，新增一行说明接入范围。只在实测后更新采用状态。

## 首轮复测

Godot 4.7.2，Compatibility，Mesa llvmpipe，固定步长。下列结果用于比较渲染提交量。真实设备帧时和双眼渲染需另测。

- 每件一个，候选共 10,270 面，正式近中远分别为 4,744、2,149、1,356 面。原镇近景共 2,656 面，原镇没有这七件的引擎网格分级。
- 384×384 单件测量中，1、3、5 米保持近景，8 米为中景，18 米为远景。中景与强制近景轮廓交并比最低 95.8%，远景最低 90.3%。不同分辨率、视场角、VR 偏置及合批会改变切换距离。
- 固定顺序拍摄井巷陶摊、客栈后巷、染坊、入镇摊位、灯笼和戏台南望。768×432 的 12 张昼夜图平均调用 644.08 → 629.58，图元 439,119 → 436,831。陶摊有新增推车，昼夜各多 3 次调用。染坊昼夜各多 378 个图元。
- 客栈后巷 384×216 相机步行采样 25 个位置，平均调用 489.84 → 490.08，图元 274,945 → 273,754。对比时保持路径和机位顺序一致，勿与其他分辨率的历史戏台数据直接相减。

## 室内器物替换清单 02

[逐件来源与三档三角形](room_props.json) · [实拍、交互对比、逐户 CSV 和计数](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/room-props-v01) · [制作脚本](room_props.py)

本批基线 `旧版第323次提交`。同一行按顺序列出模型。文件路径相对于 Godot 工程。

|来源 GLB|ID|正式内容|接入与保留项|
|---|---|---|---|
|town-kit|table、stool、shelf|方桌、木凳、层架|scenes/parts/props 同名场景。只换 Visual，保留原碰撞与引用|
|east-bank-kit|prop_oil_lamp|油灯|同目录。发光焰尖单独保留，三档同形|
|furniture|table_0 至 2|穿枨板桌、双屉书案、束腰漆案|按 1.15 × 0.78 × 0.72 米的原型适配实际长高深。客栈楼上与餐区复用|
|furniture|stand_3 至 5|格柜、条板架、箱座|保持陈设支撑高度，半开衣柜等有状态的家具仍由布局脚本生成|
|furniture|seat_6 至 8|叉脚凳、编席凳、鼓凳|沿用座位范围，鼓凳按短边等比缩放|
|furniture|lamp_9 至 11|陶油盏、青瓷灯、铜座灯|只合并灯座与灯芯，保留原可切换火焰和灯光|
|keepsakes|lot_编号_类别|46 组住户陈设，含药屉、织机、碗筷等|剥离样板桌和地垫，保留跨桌面的支架。50 号茶铺复用 26 号餐具，文本、调查状态仍归 50 号。未匹配的住户类别走原配方|

### 制作与定位

沿用第一批工具版本。四个 GLB 放在 MODELS 下，OUT 使用独立的绝对路径目录。先在仓库根目录执行。

```bash
python3 scripts/blender/environment/room_props.py "$MODELS" "$OUT"
cp "$OUT/props.json" scripts/blender/environment/room_props.json
cd prototypes/gui_deng_town
godot --headless --script ../../scripts/blender/environment/install_props.gd -- "$OUT"
godot --headless --fixed-fps 60 --script tests/architecture/room_parts.gd -- "$OUT/current.json"
godot --headless --fixed-fps 60 --script tests/architecture/household_groups.gd
```

- 独立场景保留原节点，安装时检测包围盒端点偏差不超过 2 mm。住宅 58 个可插入件写入 scenes/interiors/painted_parts.res，由 painted_room.gd 按局部坐标合到原房间表面。沿用顶点底色，提亮磨边、压暗脚部，独立物件用带 mipmap 的旧木纹，住宅沿用整屋饰面。不得再整件叠加样板支架或复制火焰。
- 在基线工程复制同一 room_parts.gd，末尾参数改为 `-- "$OUT/baseline.json" baseline`。逐户比较两份 JSON 的 anchors。复测 interiors、resident_catalog、resident_visit、room_streaming、household_layouts、household_storage、furniture_kit、第四间客房与剧情套件。按[复拍索引](../../../prototypes/gui_deng_town/tools/art_validation/README.md)检查灯芯、桌面、脚部和实际提交量。

### 第二批测量

- 每件一份，原包 56,036 三角形，剥离样板支架与地垫后 32,308，近中远为 26,190 / 17,728 / 11,377。分别对应清单 source、working、lod。384 × 384 单件实测与 62 项清单逐档相符。整屋按合批范围选档，墙地与未替换部分共用原索引。
- 47 户静态房间累计三角形由 676,536 变为 690,154 / 671,840 / 657,624。住宅按需加载，不会同时绘制这 47 户。桌灯、调查点、文本和碰撞比对一致。
- Godot 4.7.2 Compatibility，Mesa llvmpipe，720 × 405。客栈、16、20、11、18、50 号各拍 14 时和 23 时。同机位 12 组平均调用 414.5 → 414.5，图元 322,044 → 322,693（+0.20%）。最大增量为 20 号药柜的 1,294 个图元。未测真机 GPU 或 VR 帧时。
- 48 个入口实走复测通过，覆盖 94 条调查文本、12 类物件，峰值 9 间。首次并行运行时 50 号未及时加载，重跑完整路线通过。剧情套件共 23 项分段通过，首次 terraces 出现与[H01](../../../docs/validation/audit.md)相同的 propagate_notification 报错和信号 11，从 terraces 重跑至 chapter_walk 通过。两项间歇问题仍需观察。
