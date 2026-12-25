# Procedural Trees 3.0.0

在 Godot 4.7.2 验证。把整个 `addons/procedural_trees` 复制到项目根目录下，在「项目设置 → 插件」启用 Procedural Trees。在添加节点窗口搜索以下名称，修改检查器参数即可预览。无需水体插件或归灯镇资源。

## ProceduralTree

单棵山松、枯槐、垂柳或银杏。Tree Seed 决定树形和初始颜色，Colour Seed 只改变叶片和树皮颜色。Distant 使用简化几何，适合远景。脚本中可用 `preload("res://addons/procedural_trees/tree_generator.gd").new().build(0,460,212)` 生成山松网格。

### Detailed Style · 细节树形

勾选单树的 **Detailed Style**，或使用 `preload("res://addons/procedural_trees/detailed_tree.gd").new().build(0,460,212)`。近景使用独立的树形骨架，同一种子保留根坐标，主干、枝条和树冠会改变。山松沿 S 弯主干展开横枝，枯槐低处分叉并带暗色树洞，垂柳带成束长叶，银杏沿中轴逐层收窄。仍使用一个顶点色表面。Distant 山松为 142 个三角形。未勾选时沿用经典样式；近景已配置 Growth 时优先生长模型。批量种植节点保留原样。

### 归灯镇的中模树木

正式场景使用 [四级预烘焙树木](../../scripts/world/masters/README.md)，继承细节树生成器。松、银杏、柳分别使用曲干长枝、上扬分叉、偏岸垂枝三种骨架。老槐沿旧街调整冠幅，保留树穴与碰撞，朱绳并入网格。小院按最远树冠顶点和风摆余量控制宽度，树高最多为横向缩放比例的 1.55 倍。远山松使用独立的 128 三角形网格，保留实例合批。

四种新树使用 `scripts/world/masters/ink.gdshader`，枯树保留种子生成和天空可见度烘焙。UV2.x 为 4 时，UV 是折叠叶簇的图集坐标。为 5 时，UV 记录树冠内层的明暗梯度和纹理偏移。这两类都保留原 UV，烘焙时只更新 UV2.y 的天空可见度。独立插件仍使用自带叶缘图集。

在游戏工程目录执行 `godot --headless --script tools/art_validation/vegetation/bake_town_brush.gd` 可重建 `scripts/world/town_brush.png`，随后执行 `godot --headless --import`。四行依次为松针、槐叶、柳叶和银杏扇叶。每行四种笔触，红色通道存覆盖率，绿色通道存预乘明度。保留线性采样及多级纹理。

[中文造型提示词](tree-prompts.zh.md) 包含通用美术方向、五种树的独立描述与排除项。[Low Poly 参考图](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/trees-reference-v2/reference.png) 的轮廓与配色已人工转写为生成规则。运行时不下载图片。在 `detailed_tree.gd` 中，`grow` 调整主干控制点与分枝，`buttress` 控制弯折的板根，`bent_wood` 沿折线连接枝干截面，`_pad` 区分扇叶、松针与宽叶，`_curtain` 控制柳条。修改提示词文件不会自动改变网格，形态由这些生成规则决定。老槐骨架在 `scripts/world/masters/specimen.gd` 中，旧版 scholar_tree 仅用于复拍。

在归灯镇项目目录创建输出目录后复拍。第一条 Godot 命令会额外输出 front0 至 front4，依次为山松、枯槐、垂柳、银杏和老槐。第二条命令加载当前主场景，最后一个参数仅指定文件名前缀。对比旧版时需在旧代码下使用同一份复拍脚本。

```bash
mkdir -p "${TMPDIR:-$PWD}"/trees
godot --audio-driver Dummy --resolution 800x900 --script tools/art_validation/tree_portraits.gd -- "${TMPDIR:-$PWD}"/trees
godot --audio-driver Dummy --resolution 960x600 --fixed-fps 30 --script tools/art_validation/town_trees.gd -- "${TMPDIR:-$PWD}"/trees final
```

## ProceduralForest

Area Size 控制局部 XZ 矩形，Density 为每 100 平方米的采样次数，最多尝试 10000 次。Min Spacing 按平面距离过滤树位。启用 Snap To Ground 后，插件沿世界竖直方向在上下各 64 米内检测 Ground Mask 指定的碰撞层，跳过没有地面或坡度超过 Max Slope 的位置。建议地形使用独立碰撞层，保持森林节点直立且缩放为 1。修改外部地形后点击 Replant 重算。

## TreeLine

按 Path3D 曲线的高度排列树木。Spacing 为间距，Setback 为侧向偏移，Jitter 为沿路径扰动的间距比例。Side 可选双侧、左侧、右侧或中线，左右按曲线前进方向区分。Setback 为零时只种一排。按实际地面编辑曲线高度。每侧最多生成 5000 棵。

## 批量布置

森林和树列的 Weights 四项按 X 山松、Y 枯槐、Z 垂柳、W 银杏设置相对权重，全零清空。两个节点均使用 MultiMesh，每个树种最多复用 6 种网格。重新生成只替换自身的内部绘制节点。插件不自动创建碰撞体，可在重新生成后读取 tree_positions 取得树根局部坐标。树列和森林的调色种子独立于位置和几何。

## 2.0 近景树 · 从空场景做一棵贴墙老槐

1. 用 Godot 4.7.2 创建 3D 场景，根为 Node3D。把整个 `addons/procedural_trees` 放入项目同名目录，启用插件。创作时直接用编辑器的三维视口，运行预览另添 Camera3D 和 DirectionalLight3D。
2. 在原点加 ProceduralTree。选择 Species 为枯槐，Tree Seed 保持 460、Colour Seed 保持 212。点 **Create / Restore species preset** 创建当前树种的 Growth。改树种之后再点一次可恢复对应的四套预设之一，会替换这棵树的生长参数。指定已有资源时自动复制，之后编辑树上的副本。将 Growth 清空即可回到 1.0。
3. 用一个 StaticBody3D 加 BoxShape3D 碰撞和同尺寸 BoxMesh 做墙，中心放在树的局部坐标 (−0.81, 1.59, 0)，尺寸 (0.06, 3.18, 5.2) 米，Collision Layer 仅勾第 2 层。把地面放在第 1 层。保持树及父级单位缩放、Y 轴朝上，支持平移和绕 Y 旋转。
4. 打开 Avoid，Obstacle Mask 勾第 2 层，Clearance 设 0.16 米。点 **Rebuild**。可在 (−1.475, 4.0375, 0) 再加同层的薄檐，尺寸 (1.77, 0.055, 5.4) 米。移动障碍物、树或地形后需重新生成。启用 Snap Roots 时以 Ground Mask 独立采样地面，地面请勿同时列为树干障碍物。树自己的子碰撞体与直接父碰撞体会被排除，墙放在平级节点。
5. 没有碰撞体的门洞或道路可加到 Exclusions。每项为局部 AABB 的最小角和尺寸，独立于 Avoid 生效，不创建游戏碰撞。开 Debug Growth 查看分级骨架、绿色根线、蓝色目标椭球、粉色引导箭头与禁入盒，以及枝段、三角面、避让、剪除、查询、耗时和截断提示。关闭后自动移除内部调试节点。
6. 可在 Material Override 指定读取顶点色的风材质。风只改变渲染，静态净距不包含未知着色器的位移。应预留最大风摆，尤其是柳条。样板默认静风，W 切换工程风材质。

### 调整生长

- Trunk 控制高度、半径和起枝高度比例。Branching 控制深度 1～4、每枝子枝上限、概率以及长度和半径衰减。第 0 层为主干，每根分枝由两段构成。概率为零仍保留一级枝。路径分流让后续细枝不改变早先分叉。
- Crown 的 Radii 为局部 XYZ 半径，Y 为竖向，单轴 0.35～8 米。Offset 用米移动冠心。目标椭球约束主叶团中心，外围叶片可探出。Fullness 控制装饰和残叶，不改骨架。偏移过大或椭球过窄时，无法与枝条相接的叶团会省略。
- Direction 使用局部向量，Strength 为零时忽略。随高度偏生，强度 1 覆盖环境偏好。树根固定，硬约束优先。主干先减小引导侧倾，仍无法容纳时输出段号和坐标，保留本次会话的上一次有效网格。首次失败显示警告并留空。
- 可将 Environment Influence 场节点拖入 Influence，按其 extent 和 sample_world 读取根点及四周 1.5 米处。垂柳取 R 湿度差，其他树种取 A 室外暴露度差，G 适生度和 B 接触留给其他系统。Environment Strength 和 Wet Tint 分别控制形态与根部染色。图外、缺图或无梯度不增加方向偏好。湿度与暴露度只提供偏好，不能推断水面、太阳或檐高。场重烘焙后手动 Rebuild，天气变化不自动重建。
- 主干和分枝用包住整段的胶囊，叶团、柳条和扇叶用实际生成顶点的保守包围盒。局部禁入盒按枝径和净距扩张。固定顺序转向、缩短、剪除，可能比逐三角面检测更早避让。根系以四点采样顺坡埋入，缺失地面或相邻采样高差超过 0.42 米时略去整根。柳条默认按根部局部水平面限高，贴地开启后也检查地面碰撞。
- Limits 限制骨架总段数、单枝尝试和物理查询次数。查询耗尽不会放行未检测几何。检查器变更合并到下次物理帧。脚本批改数组元素后调用 `refresh()`，等待两个 physics_frame 再读取 mesh、result.segments 和 stats。stats.limit 可为 segments、queries、triangles。调试耗时单位为毫秒，stats.us 单位为微秒。
- 只对 Growth 非空、Distant 关闭的单树生效。开启 Distant 暂停配置、调试、环境适应和贴根，取消恢复。旧远景轮廓与近景可能不同。旧 build、reduce_detail、树种顺序、批量种植、碰撞和材质覆盖保持原入口。无自动距离切换。

### 几何预算

| 树种 | 1.0 实测 | 默认配置上限 | 高细节上限 |
|---|---:|---:|---:|
| 山松 | 1102 | 2000 | 3600 |
| 枯槐 | 554 | 1600 | 2600 |
| 垂柳 | 3548 | 6400 | 8200 |
| 银杏 | 1466 | 3200 | 4200 |

基准为 460 / 212。为贴地根、分叉和外缘叶团增加预算。枯槐默认深度 3，其余为 2。默认每枝至多两个子枝，超过预设深度或使用三个子枝时进入高细节档。垂柳每束包含五段柳条和十五片垂叶，独立计费。先按层分配骨架，留出根、主干和主冠余量，最后才加外围装饰。远景山松仍走 1.0，要求不超过 150 面。

### 工程样板与复拍

F6 运行 [树木庭院](../../examples/vegetation/tree_courtyard.tscn)、[树木水岸](../../examples/vegetation/tree_bank.tscn)、[树木崖壁](../../examples/vegetation/tree_cliff.tscn)、[树木街道](../../examples/vegetation/tree_avenue.tscn)。样板运行时搭建。空格比较开关，D 调试，R 重建，Tab 循环附加状态。院墙切换单墙和移除，河岸切换左侧湿源与反向人工引导，山崖旋转全组再移去下坡地面，银杏朝道路偏生再解除净空。样板使用工程已有的环境图和风材质，单独安装插件无需这两个模块。

```sh
godot --headless --import
for name in tree_generator tree_planting tree_growth environment_influence art_validation tree_standalone
do
  godot --headless --fixed-fps 60 --script tests/$name.gd || exit 1
done
godot --resolution 1152x816 --audio-driver Dummy --fixed-fps 10 --script tools/art_validation/tree_growth.gd -- "${TMPDIR:-$PWD}"/tree-shots
```

## 3.0 手绘预览 · P0 至 P4

在 ProceduralTree 勾选 Detailed Style，关闭 Distant，留空 Growth。给 Paint 新建 paint_profile.gd 资源，清空即可退回原版。多个节点可共用色板。已有 Material Override 会优先显示，插件不会强行覆盖它。程序调用示例如下。

```gdscript
var builder = preload("res://addons/procedural_trees/detailed_tree.gd").new()
builder.tag_parts = true
var profile = preload("res://addons/procedural_trees/paint_profile.gd").new()
profile.bands = 5
mesh = profile.finish(builder.build(0,460,212),0)
```

Cluster Radius 控制密度网格的最小单元边长，数值越大越容易连成大块。最大为 32³ 个单元。天空可见度是从上方累积的静态近似，不会随太阳转动。方向光仍参与着色。Shade、Middle、Light 控制暗、中、亮，Bands 控制 3 至 8 阶。Bark Strength 控制树皮混合，Moss Amount 控制根部苔色。调整资源会重新生成近景树，请勿逐帧修改。

只对带标记的单表面、非索引 Detailed Tree 使用 finish。UV 保存横向密度梯度，UV2.x 的 0、1、2 分别代表干根、枝、叶，UV2.y 保存天空可见度。保留原顶点色。不要将风动覆盖材质直接叠在手绘材质上。保持红绳、碰撞与树围独立。单独的剧情老槐骨架由项目提供。分级风动、曲线和自动 LOD 的使用方法见下文。

## P5 · 叶缘图集

在近景 Detailed Style 的 Paint 中调 Edge Density，0 完整保留 P4，建议从 0.65 开始。Edge Scale 为叶片尺寸倍率。样板使用 1 和 1。代码调用在 finish 前设置 profile.edge_density = 1.0。树种 0 是松针、1 是老槐复叶、2 是垂柳。枯槐无叶不会生成卡片，银杏未配置。正式场景不会自动启用。

sprays.png 是 1024 × 768 的数据图。每行四种变化，R 为覆盖率，G 为笔触灰度。保持无损、非 sRGB 采样和 Mipmap。项目工具 tools/art_validation/vegetation/bake_leaf_atlas.gd 可离线重建，插件运行只需要已打包的图集。

P5 在 P4 原表面后添加一个独立的双面裁切表面，每株至多 750 张四边形。按开放程度和种子排序，锚点来自已有树叶。原模型、根系和碰撞不变。整实例 Material Override 会同时盖住裁切材质，如需覆盖主体请仅覆盖表面 0，或先将密度设回 0。远景仍使用原简化网格。

## P6 分层风动

Paint 的 Wind Strength 为 0 时静止，Wind Direction 为世界 XZ 方向。运行时调用 paint.wind(mesh, strength) 只更新两层材质，第三参可传固定秒数复拍，负值恢复 TIME。共享网格共用参数。主干低频弯曲，外枝跟随，柳叶按高度滞后。卡片 CUSTOM0 记录锚点和叶尖力臂，禁止清除该通道。树根及物理碰撞固定，预留摆动包围盒。复拍脚本 painted_trees.gd 在 paint edges 后加 wind 输出三组各 60 帧，按 20 FPS 播放。

## P7 曲线造型

Detailed Style 近景单树可设置 Trunk Guide 和 Branch Guide 两个 Curve3D 资源。曲线首点作为相对原点，控制点单位米。主干从第一段以上按弧长采样 XZ，保留原高度、根部与树洞。主枝按局部 XYZ 从枝根采样，Branch Index 从 0 起按生成顺序选择一根。Guide Mix 调节混合，0 恢复原树。建议先画舒展的上升曲线，避免自交。未覆盖独立剧情老槐、Growth 和 Distant。使用复拍参数 paint edges guide 查看示例山松。

## P8 静态树的距离分级

在场景的 _ready 中为已经定位的树注册一次。manager 按当前相机到树根的距离自动切换。调用 strength(0.) 可停风。下例的 tree 为已入场的 MeshInstance3D。

```gdscript
var manager = preload("res://addons/procedural_trees/tree_lod.gd").new()
manager.profile.edge_density = .68
add_child(manager)
var builder = preload("res://addons/procedural_trees/detailed_tree.gd").new()
var far_mesh = builder.build(0,460,212,true)
builder.tag_parts = true
tree.mesh = builder.build(0,460,212)
manager.register(tree,0,far_mesh)
```

- 默认进入 15 米用手绘主体与叶缘，15 至 36 米仅保留手绘主体，更远用传入的远景网格。未传远景时退回原网格。离开近、中景时分别延迟 2 米切换，可调 close_range、middle_range、margin。切换没有淡变。
- 只注册未上色的单表面非索引标记网格。也支持单实例、独享资源的 MultiMeshInstance3D。远景恢复实例的初始材质覆盖，近中景由管理器接管。勿与其他换材质脚本共同控制。移动树位、改配方或色板时先释放管理器再重新注册。
- 优先为最近的树后台计算密度及卡片，每次只处理一株。等待时显示原树。主线程创建渲染资源，缓存到管理器退出。超大场景建议分区管理，随分区释放缓存。
- 归灯镇在场景初始化前设 painted_trees = false 可关闭自动分级和天空可见度烘焙，仍保留游戏树形及基础笔触材质。仅处理程序标记树和镇口老槐。寺院批量树群和远山继续使用原有合批与距离策略。无需将游戏侧脚本复制到独立项目。
