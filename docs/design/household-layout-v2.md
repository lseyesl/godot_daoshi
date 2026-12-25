# 归灯镇 · 住宅空间 2.0

## P0 现状与范围

在 旧版第213次提交 主场景测得 44 户标准室内，宽 3.74～6.97 米，深 3.10～5.95 米，其中 12 户有楼梯。室内 +Z 指向后墙。原先大多在门侧固定一组家具，中央铺毯，后墙两角设灯桌和调查物。19、21、25 号保留手工样板，1、30 号独立内景和 3 号封门铺不参与。

外壳 house.gd 持有灯桌、调查台、门扇碰撞。loft.gd 持有楼梯、楼上床和箱柜。楼梯、床箱与门扇原位保留。2.1 中灯桌、调查台的实体跟随房间求出的坐标。9、10、12、22 号额外保护《红线》的窗、灯、线和调查路线。保留寺祠戏台等固定后墙陈设。

## P1～P5 生成与约束

先读取户型尺寸、入口、楼层与住户资料，再选择房间关系、隔断和家具。每组候选先检查占地及通道，失败时尝试简化方案，最后保留旧版。新家具的可见网格与实体在同一位置生成。隔断可遮视线，保留通路和门洞。禁止剧情进度驱动常态布局。

## P6 八个样板

|门牌|户型|验收重点|
|---|---|---|
|43|单间混居|最小纸户的工作、休息和收纳|
|36|前堂后寝|进门看不到完整卧榻，留出灯桌通道|
|18|左右分间|织架、寝具分别布在两侧|
|4|前店后宅|前区工作与交付，后区自用|
|23|偏厅|渔户灶边折转，避开侧窗|
|35|环绕|能从两侧绕过独立屏风|
|29|下店上宅|楼下灯架，楼上寝室，楼梯口留空|
|41|下居上储|楼下生活与染作，楼上储物|

## P7～P8 推广与验收

样板通过后推广到其余街屋。支持手动指定及保护原位置。以实际角色进出、开窗、调查、往返楼梯和剧情实走为准。复验存读档和重入稳定性。用正式镇固定镜头和俯视切面比对，剖切只用于截图。

在 Godot 工程目录中创建输出目录，执行以下命令。俯视图中入口朝下，镜头从屋顶俯视，画面左右与入户时的观察方向相反。

```sh
mkdir -p "${TMPDIR:-$PWD}"/plans
godot --disable-render-loop --audio-driver Dummy --resolution 720x720 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/plans plans plan04 plan18 plan23 plan29 plan35 plan36 plan41 plan43
```

## 实现索引

- `scenes/interiors/household_layout.gd` 选型和检查矩形。以真实房宽、纵深、门偏移和楼上已有床箱为硬约束。将调查物类型作为职业信息，育儿、家庭餐桌等作为家庭线索，结合既有家境档位和日常习惯。没有增加人口模拟。习惯影响案边坐具、收纳箱和茶案位置，收入影响家具宽度与材质。
- `layout_furniture.gd` 生成机位遮挡、坐具、矮柜、工作台、铺面及榻。隔断与帘幕形成敞口内门，不添加新开门交互。多数家具继续使用 room_plan.gd 的网格与碰撞函数。物件随房间释放，人物、镜头控制、任务数据、日夜与存档格式不变。
- 主通道以半径 0.333 米的保守扩张盒做分段检查。检查入口、楼梯口、穿堂、侧窗与灯桌、调查点间路线。正式验收另用沈照实走，避免只凭矩形测试判定。10 号不布置后床，防止占用《红线》熄灯位置。17、37、41 号茶案靠墙，35 号检查屏风两侧绕行。
- 编辑器顶部「住户与物件」提供「首层俯视」和「户型设置」。配置示例见 addons/resident_catalog/README.md。家具中心使用房屋局部坐标，门墙中央为原点，+Z 向后，正 X 在入口朝内看时位于画面左侧。首层俯视图也按入口朝下显示。
- `layout_settings.tres` 的 styles 和 locks 仅覆盖生成规则。主家具键为 main；床为 bed，前堂帘为 veil，柜台为 counter，柜台侧屏为 return 或 side，偏厅矮柜为 wing，环绕屏为 island，左右分隔为 left 和 right。其他按需出现的键为 bin、seat、table、store。覆盖后若找不到指定家具，或与边界、保留区域、通道和其他家具冲突，则不强制放置。自动模式先尝试兼容的紧凑方案，指定户型失败则直接回到旧布置。
- 住宅内部尺寸与调查物可在住户预览查看。各门牌的实际选型以进入房屋时 `room.layout_style` 和 `room.layout_items` 为准。原镇之外的项目需要额外适配场景坐标与住户资源。

### 2.1 家具组合与交互位置

基础户型通过后，`group_furniture` 按房宽、进深、楼层、职业和收纳习惯分配第二组家具。同一住户重入时保持一致。默认配置下，44 户中有 24 户调整灯桌，其中 13 户也前移调查台。另 20 户保留两处原位，包含三户手工样板、指定剧情房、特殊后墙、后寝床铺和过浅的房间。锁定任一基础家具时跳过组合。新增的 back、bench、perch、companion 为整组生成的内部键，不支持单独锁定。

- 两侧分间的宽宅留出中间过道，灯桌旁可配坐凳、边柜和茶桌。织户搭布叠衣，备货户放罐子与包裹，日常炊食户设矮食案。分配时检查桌面占地、组合间隙、窗前通道和中线，冲突即撤销本次组合。
- 靠墙灯桌与窗中心沿进深至少相隔 1.12 米。站在窗心或门侧可操作窗扇，往后墙走再操作灯。调查台只在有余量的平层沿原侧墙前移 0.48～0.69 米，楼梯和环绕屏风旁保持原位。
- 房内网格、壳体碰撞、光源、住户试玩落点及操作距离使用实际桌位。墙卷及其剧情标记独立使用 scroll_x，剧情触发、物品 ID、存档字段不变。调整后需在灯桌与窗之间实走复验。
- 同机位截图可运行 `godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tools/art_validation/architecture/household_views.gd -- "${TMPDIR:-$PWD}"/plans living rear16 rear18 rear23`。先创建输出目录。对比图在 HF Bucket 的 `godot_daoshi/household-layout-v2-1/`。

### 回归命令

在工程目录运行以下命令。测试中修改的手动户型配置仅存在于测试进程内。

```sh
for name in architecture/household_groups architecture/household_layouts interiors architecture/lofts resident_catalog resident_visit episodes story/house_anomalies story_save story/return_memory one_night story/umbrella story/umbrella_walk art_validation; do
    godot --headless --fixed-fps 60 --script tests/$name.gd || exit 1
done
godot --headless --fixed-fps 60 --script tests/red_walk.gd
godot --headless --fixed-fps 60 --script tests/red_walk.gd -- reverse
godot --headless --fixed-fps 60 --script tests/red_walk.gd -- early
```
