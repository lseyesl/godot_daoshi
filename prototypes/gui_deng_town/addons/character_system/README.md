# Character System 2.0.0

适用 Godot 4.7.2。只复制 `addons/character_system` 即可在项目设置里启用插件。它只管理角色外观，不读取归灯镇路径或剧情。使用者提供自己的模型、动画和动作含义。

## 开始使用

1. 在移动控制器下面添加 CharacterVisual。保留父节点的位移、碰撞、相机、输入和任务状态。局部 +Y 向上，默认模型正面 +Z，世界高度以米计。
2. 在 Profile 中新建 CharacterProfile 或选择已有 .tres。填写 Model Scene、Model Scale、Offset、Yaw。坐标基准是脚底。Mesh 之外的控制脚本、碰撞体和相机不应打包进外观。多个骨架或动画播放器需要填写从模型根出发的节点路径。
3. Bone Map 使用 Godot SkeletonProfileHumanoid 的标准槽位。未指定时自动识别标准名、Pelvis、UpperArm.L、upper_arm.L、forearm.L、thigh.L 等。其他命名用 BoneMap 明确映射。Sockets 的键是剧情使用的挂点名，值是标准槽位。Socket Offsets 在目标骨局部空间调整挂点。
4. Actions 将小写动作名映射到 AnimationPlayer 中的片段。可直接使用内置动画。外部 Library 为默认库，原始默认库在 native/ 下保留。跨骨架使用时同时指定 Source Scene 和必要的 Source Map。源骨架应唯一，两套骨架使用一致的坐标轴。不同角色的旋转键通过两套骨架的静置姿势换算，位置按头脚距离缩放。跨骨架只转换单骨位置和旋转轨道，不转移事件、缩放、表情、道具或根节点移动。被舍弃的轨道出现在 warnings。
5. 将必需动作、挂点填进 Required Actions 和 Required Sockets。点击 Validate and rebuild 检查并重建。配置资源可共享，调整单个实例前使用“设为唯一”或 duplicate(true)。候选不合格时保留原对象，先检查 report.errors 和 report.warnings。首次失败不创建外观。
6. 新配置默认关闭 Plant Feet，主镇五位原有角色和市井六人均已开启。将 Floor Mask 设为地面碰撞层，默认第 1 层。双段 IK 要求上臂、前臂、手或大腿、小腿、脚保持祖先关系，中间可以有辅助骨。运行时可在 visual.metrics 的 left_sole 和 right_sole 查看脚跟、脚尖、踝高、腿长和样本数。缺少可用鞋底权重时用 Ankle Height 估算。
   - 物理帧探测脚下静态地面，过滤法线 Y 小于 0.7 或距角色基准高度超过 28 厘米的命中。每脚沿足长探测四处，按坡面和台阶调整踝部、膝盖和骨盆。脚底预留约 4 毫米。走跑时按动作资源 contacts 和 stance 短暂锁定支撑脚，替换动作时需同步校准这两个字段。
   - 骨骼修正在混合后临时生效，可在 modification_processed 信号内采样。仅用于待机、走、跑，保留跳跃和出场动作。角色根节点和碰撞体仍由控制器驱动。无命中时按角色基准平面回退。移动平台、横向窄棱和独立布料需要另行验证。
   - 在项目目录执行 `godot --headless --fixed-fps 60 --script tests/ground_contact.gd` 检查鞋底及低位衣摆。追加 `-- baseline` 可测关闭接地修正的平地基线，追加 `-- residents` 测六位市井亡魂。
   - 远处调用 `set_grounding(false)` 同时暂停射线和骨架修正，清掉旧锁脚位置。恢复时调用 `set_grounding(true)`。仅对启用 Plant Feet 的配置生效。
   - `compact_sole` 默认关闭。开启后只在绑定时沿 26 个方向选鞋底外缘点，保留原蒙皮权重，降低逐帧计算量。不同鞋型、脚趾动画可能需要完整采样，启用后用独立的全网格接地测试复查坡道、台阶和动作混合。
   - 低垂裤脚可设置 `cuff_margin`，在脚跟后额外探测一段距离，并允许台阶上衣摆残留穿插的骨盆修正上限从 22 毫米增加到最多 40 毫米。默认 0 保留原有行为。

## 每个模型的步态

用 CharacterProfile 的 Library 明确选择角色适用的动作库。运行时指定 Motion 时仍优先使用该动作组合。插件不会根据模型名字推断性别。

Gait Seed 默认为 0，保留原始动作。为不同模型填写不同的非零整数，可以固定起步脚、步态起点、上身摆动幅度和肩臂相对腿部的时间差。相同配置重新加载可复现。变化只写入本地循环走跑片段的上身旋转轨道，保留脚部关键帧和原有步频。走跑切换参考 Contacts 对齐支撑脚。显式传入 restart=true 仍从片段开头播放。

## 运行时

```gdscript
var next_profile = load("res://characters/ferry_worker.tres")
var visual = $CharacterVisual
var report = visual.validate(next_profile)
if report.errors.is_empty() and visual.switch_profile(next_profile):
    visual.play_action("walk")
    visual.attach_item("left_hand", prop)
```

- switch_profile 会自行检查，无需先调用 validate。替换保留已有动作的归一化进度、速度与暂停状态。丢失可选挂点时道具隐藏，后续适配到可用槽位后恢复。detach_item 返回道具并将其移回外观节点。持有道具使用不带独立刚体的 Node3D。
- reach_hand("left", world_point, weight) 与 look_at_target(world_point, weight) 是即时姿势控制。移动目标由调用方更新，权重 0 释放。请在静态或暂停姿势中使用，动画写入同一骨骼会覆盖手动姿势。socket_transform("left_hand") 返回世界变换，先用 socket_index 检查挂点是否可用。
- 缺少 run 时尝试 walk，其他移动动作缺失时尝试 idle。非移动动作未映射时返回 false。接口不生成不存在的动作。换模后通过 replaced 信号重绑定特效，场景脚本不要缓存旧骨骼索引。
- 归灯镇使用 player.switch_profile(profile) 与 ghost.visual.switch_profile(profile)。起跳和落地相位由动作库指定，实际着地以物理碰撞为准。镜头、调查高度和碰撞尺寸可通过配置调节，切换更大碰撞体前由游戏层确认空间。四名鬼魂的 Matte Textures 只修改实例材质。纸人和河灯沿用原有非人形逻辑。默认沈照和原始 GLB 均未替换。

## 试装和回归

独立试装工程 CharacterStudio2.zip 可直接解压导入。主工程可 F6 打开 examples/characters/character_swap.tscn。左右选角色，上下选动作，M 或手柄 Y 切换动作库，空格暂停或继续，拖拽转身。试装台的跳跃只播放骨骼动作，不模拟玩家离地轨迹。四名鬼魂的行走、跑动和跳跃用于检验重定向，原镇显形仍用原有演出。

在主工程目录执行以下命令。

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/character_standalone.gd
godot --headless --fixed-fps 60 --script tests/character_matrix.gd
godot --headless --fixed-fps 60 --script tests/character_system.gd
godot --headless --fixed-fps 60 --script tests/bridge_ritual.gd
godot --resolution 1280x800 --fixed-fps 15 --audio-driver Dummy --script tools/art_validation/character_matrix.gd -- "${TMPDIR:-$PWD}"/matrix
godot --resolution 1280x800 --fixed-fps 15 --audio-driver Dummy --script tools/art_validation/character_stage.gd -- "${TMPDIR:-$PWD}"/stage
godot --resolution 700x820 --fixed-fps 15 --audio-driver Dummy --script tools/art_validation/character.gd -- "${TMPDIR:-$PWD}"/actors
```

## 2.0 独立模型与动作

保留 1.0 的单参数接口。默认关闭 auto_fit，旧配置继续使用手工尺寸。试装工程包含 5 个外观与 2 套动作，矩阵测试固定使用沈照和纸扎女匠。以下调用在主工程玩家节点上执行。

```gdscript
var p = preload("res://characters/paper_artisan.tres").duplicate()
p.auto_fit = true
p.plant_feet = true
p.motion = preload("res://characters/short_steps.tres")
if player.switch_profile(p):
    print(player.model.metrics, player.model.settings.capsule_height)
    player.switch_motion(preload("res://characters/classic.tres"))
else:
    print(player.model.report.errors)
```

- CharacterProfile 保存模型、目标 BoneMap、挂点、姿势微调及默认 motion。switch_motion 只覆盖本次实例，内部重建视觉子树。换下一个模型时传入同一份 motion 可继续使用。挂件通过 attach_item 绑定。使用 replaced 刷新旧引用。
- auto_fit 合并静置网格包围盒，按模型缩放估算高度、脚底偏移与三角面数，按骨骼测肩宽、臂长、腿长、脚踝与头部基准。settings 保存应用后的胶囊、镜头、调查与脚踝高度。头饰或大型配件会影响包围盒，头骨高度只是视线估计。极端体型请关闭自动适配。三角面数用于统计，插件不会减面。
- 同轴人形支持不同骨名、额外辅助骨、标准手指槽位。缺失的 Chest 或 UpperChest 旋转合入可用上级。align_arms 对静置上臂夹角超过 20° 的跨骨架旋转轨道做方向校准。pose_adjustments 用标准骨名配置局部 XYZ 欧拉角（度）。未映射手指与扭转骨不会自动生成动作。重定向不修复衣物权重，女匠大步跑的裙摆仍有拉伸。
- CharacterMotionProfile 的 library、source_scene、source_map 指定动作来源，clips 覆盖逻辑动作名映射。rates 是倍率，blends 是过渡秒数，loops 控制循环，fallback 配置可选动作回退。required_actions 仍须直接存在。walk/run 的 speed 为米每秒，stride 为米每周期，后者优先。scale_by_legs 按腿长与 reference_leg 的比值调整。contacts 为左右脚接触相位，stance 为支撑期长度。脚步信号由玩家发出。takeoff、landing 是跳跃归一化时刻，impulse 为起跳速度。
- root_motion 提取步态 Root 骨从首帧到末帧的水平前进曲线，优先于 stride。要求首末都有位置键且净水平位移非零。只在副本上去除水平位移。玩家按输入方向用 pace 和 move_and_slide 消费距离。面向由控制器负责，不支持带转身的二维路径、节点根轨或垂直根位移驱动跳跃。独立使用插件时需自行实现移动与碰撞。
- A 库是沈照原有原地动作，B 库通过 `godot --headless --script tools/build_short_steps.gd` 从女匠静置姿势离线烘焙。试装工程展示视觉切换。带物理、音效及桥边交互的测试在主工程执行。

## 袖口避让

宽袖或腰间有挂件的模型可以在 CharacterProfile 的 Sleeve Clearance 分别设置 Walk Clearance 和 Run Clearance，单位为度。X 控制大臂向身体两侧展开。Y 控制前臂，走路时向外展开，跑步时向外转。先小幅调整大臂，再用前臂给袖口留出空间。两项默认为零。

修正在动作重定向和个体步态变化之后，加载时写入当前模型的走跑片段副本。共享源动画、腿部轨道和步点保持原样。替换整套 Motion 时不套用默认库的修正。该方式依赖预先校准，不能自动避开运行时新增的物品。

## 长衣接地

模型可提供名为 `SkirtLift` 的独立下摆骨，蒙皮权重在下缘超过 0.45。启用 Plant Feet 后，[garment.gd](garment.gd) 按角度记录下缘的蒙皮采样点，在物理帧探测前后地面，双腿定位后再修正衣缘。没有该骨的模型跳过这项修正。这里按米制、脚底为局部原点的模型设计。非接地画廊无需采样。复验使用 `tests/ground_contact.gd`，并追加 `-- residents` 覆盖市井角色。

### 顶点色与共享材质

`CharacterProfile.vertex_pigments` 默认为关闭。导入器给不同顶点布局复用同一材质，而模型以 COLOR_0 保存染色时启用。仅对含颜色的 StandardMaterial3D 表面补开顶点色，按当前角色、原材质和颜色布局复用覆盖资源。调大范围前确认顶点色没有被用作其他遮罩。自定义着色器仍自行读取 COLOR。

分档模型可在 MeshInstance3D 的 `character_rest_bounds` 元数据提供同一局部坐标系下的高精静姿 AABB。Metrics.measure 优先用它测量身高和脚底，三角面仍按挂载网格统计。手持物应在自动测量结束后显示。
