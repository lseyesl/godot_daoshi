# 主镇树木与独立预览

正式版见[主镇四树](#主镇四树)。以下独立预览保留上一版模型。

用 F6 运行 `scenes/previews/tree_masters.tscn`。数字 1 到 4 分别选松、老槐、垂柳和银杏，左键拖动环绕，滚轮改变观察距离，空格开关风动。左上显示相机至树根的距离、当前级别和三角面数。它与主镇的旧版对照模式共用资源。松树、垂柳、银杏及旧街红绳老槐由 `town_trees.gd` 接管现有节点。12 棵枯树保留各自的种子和旧版分级，远山林带仍使用合批网格。

## 旧版独立预览制作约定

- 在 `specimen.gd` 中按米编辑树干走向和主枝末端位置。四级都从同一组落点建模。远景保留主干拐点，松树各级保留双折长枝，其余树种最远级简化主枝，省略根部和红绳。
- 在 `crowns.gd` 中先组织树冠暗面和空隙，再画外沿笔触。松树按横向层次留白，柳帘分悬挂点，银杏在灰墙前压低橙红色，老槐以粗大分叉、折枝和朱绳作识别特征。材质色板集中在 `ink.gdshader`。
- 山口松树保留主扇折面，侧扇用直笔触。近两档共用六边形冠团和 550 个笔触，1,100 个笔尖顶点的位置及贴图坐标由主镇测试比对。烘焙时在平面法线生成后合并属性相同的顶点。四档分别为 3,532、2,165、676、422 个三角面，统计索引网格时用索引数除以三。
- UV2.x 区分木质、笔触、冠团和绳索。叶片的顶点色 alpha 是固定权重，挂点为 1，柳梢为 0。柳丝按整条长度连续变化，重复贴图时不重置。冠团、枝干和绳索共用同一基础位移。风动包围盒预留 0.55 米。
- 运行时添加 `catalog.gd` 节点后用 `plant(kind, transform)` 加树。独立样板按树根距离在 35、18、8 米切换，远离时依次在 9、19、36 米退出。每个样板首次同步加载其四级资源，后续共享网格，每组树的风力独立。按需在加载画面调用 `load_levels(kind)` 预热。

正式主镇按相机到 LOD0 世界包围盒的最近距离计算，计入旋转、非均匀缩放和风动余量。树根周围至少覆盖水平各方向 2 米、高 2 米的区域，避免窄巷小树在旧切换点跳变。靠近时在 31、14、8 米升档，远离时在 10、16、33 米降档。始终以同一档的包围盒为准，防止换网格后距离反复跨过阈值。LOD1 与 LOD0 共用笔触数量、宽度和柳帘分束，主要通过减少折面、曲线采样和枝干截面节省几何。

## 旧版烘焙与验证

在工程根目录执行。几何或材质引用改变后重新烘焙，提交四个压缩资源。单独修改着色器代码无需重烘。

```sh
godot --headless --script tools/art_validation/vegetation/bake_masters.gd
godot --headless --script tools/art_validation/vegetation/bake_masters.gd -- --check-only
godot --headless --script tools/art_validation/vegetation/masters_bench.gd -- --prepare
godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 640x360 --disable-vsync --script tools/art_validation/vegetation/masters_bench.gd
```

资源复验检查面数递减、包围盒、法线、风权重、跨级与滞回、共享和风力隔离。准备时间对比同一进程中生成 16 个样板网格与读取 4 个资源包的耗时，受缓存影响。渲染对比单独摆放四树，采用旧版中景和新版中景，固定相机与灯光，按旧、新、新、旧顺序每组预热 6 帧、记录 20 次绘制完成事件间隔。该值包含 CPU 等待，不能推算头显 GPU 帧时。

旧版老槐在烘焙时由 `scholar.gd` 沿旧街整形，保留 1.9 米以下的树根和树干。红绳集成在树网格中。移动 2、13 号房屋或树池后需重新校核两侧屋檐。街巷树按四档最大半径和 0.55 米摆动余量收窄，桥柳沿 Z 方向单独避让。

以下命令假定输出目录已存在。第一项拍正侧面和四级，第二项导出 24 fps 柳帘风动序列，第三项直接拍正式场景的街巷、山口和老槐，含昼夜机位。旧槐树对照提取原有树网格，街道单独生成的红绳不在其中。

```sh
godot --rendering-method gl_compatibility --resolution 840x720 --script tools/art_validation/vegetation/masters.gd -- "${TMPDIR:-$PWD}"/trees
godot --rendering-method gl_compatibility --resolution 960x540 --script tools/art_validation/vegetation/masters_bench.gd -- "${TMPDIR:-$PWD}"/trees
godot --rendering-method gl_compatibility --resolution 860x536 --fixed-fps 60 --script tools/art_validation/vegetation/town_trees.gd -- "${TMPDIR:-$PWD}"/trees live
```

## 正式主镇回归

```sh
godot --headless --fixed-fps 60 --script tests/vegetation/town_tree_lod.gd
godot --headless --fixed-fps 60 --script tools/art_validation/vegetation/town_tree_route.gd
godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 480x300 --fixed-fps 60 --disable-vsync --script tools/art_validation/vegetation/town_tree_frames.gd
```

第二项按山口、镇门、老槐、街巷、桥边、回镇顺序取样，统计受管理节点在当前 LOD 下的总三角面及等待树木烘焙完成的时间。统计包含视锥外的树。第三项在山口、镇门和河桥拍摄完整场景。每处预热四帧，读取七次绘制完成间隔、场景图元数和绘制调用。固定步长只控制游戏时钟，耗时使用真实单调时钟。对比时在相同硬件与渲染模式下使用同一脚本。

## 主镇四树

启动正式主镇即可看到新版，使用 `godot res://scenes/main.tscn -- --legacy-trees` 对照旧版。每个树种只加载一套压缩包。保留 39 棵松、6 棵柳、3 棵银杏与 1 棵老槐的树根、父节点和碰撞，12 棵枯树和远山林带沿用原方案。

在 `studies/pine_layout.gd`、`street_layout.gd` 维护测量过的世界 XZ、朝向、水平和竖直比例，山坡另设倾角。未命中的新树沿用场景变换。移动原树后须重测坡面和地块净距，再更新相应布局和 `placements.gd` 的四处复拍锚点。用 `tree_studies.gd` 检查四档叶片三角形并集与邻树有无交叉，包含透明边缘，未模拟极端风下的逐帧碰撞。树木远近投影仍会自然遮挡。

|位置与样板|造型约束|LOD0|LOD1|LOD2|LOD3|
|---|---|---:|---:|---:|---:|
|山口石灯旁松树|根贴坡，长枝跨向道路，松针分层留出山雾|2662|1903|735|511|
|河桥垂柳|主枝探水，柳丝疏密相间，保留下垂曲线和起止点|3792|2826|1374|925|
|戏台旁银杏|灰墙前的低饱和赭黄扇叶，少量落叶|4376|3582|1244|860|
|旧街老槐|老干树瘤、分杈、绳结与朱绳|4861|3761|1327|756|

- 在 `studies/riverside.gd` 修改松柳，在 `studies/courtyard.gd` 修改银杏、老槐。共用笔触图集与 `grove_wind.gdshaderinc`，松针用 UV2.y 区分墨底、半色与干笔亮梢。色阶、顺木纹的干笔和青苔由 `studies/wash.gdshader` 处理。各档合成单表面，运行时读取独立压缩资源。
- 松树和老槐从 `studies/grain.gd` 生成弯曲截面，按弧长和绕轴角度展开树皮，保留老槐断枝、树穴和沿树干表面裁出的绳结。`study_mesh.gd` 在离线阶段用三角形角度加权平滑木质法线及色差，先平滑再拆分纹理接缝。保留叶片、绳索和树穴暗面的独立属性。
- 沿用主镇 8、14、31 米进入与 10、16、33 米退出规则。四档共用几何并集外扩 0.60 米的包围盒。近两档的每个叶片角点、采样坐标、颜色及风动权重逐一相同。远档按固定顺序减少叶簇，保留主枝和剩余柳丝的曲线采样。
- 行走时相邻两档用 0.28 秒互补像素遮罩交替显示，复用同一风动材质。每个较细档的 `to_coarser` 存放与下一档合并的单表面网格。完整角点属性相同的三角形只保存一份。UV2.x 的整数部分按四舍五入还原部件，偏差 0 表示共用，+0.25 属于细档，−0.25 属于粗档。保持风动分类边界不变。切档期间仍使用同一实例，折返沿当前进度反向过渡。跨多档的镜头跳转和停用调度后的定点复拍直接选档。目标头显仍需检查细枝闪烁、过渡和多树同屏开销。

在工程目录烘焙、校验并复拍。风动测试需要图形设备。桌面和 XR 模拟测试以固定步距驱动主镇的实际分档逻辑，另测阈值附近折返，不能替代设备实走。

```sh
godot --headless --script tools/art_validation/vegetation/bake_studies.gd
godot --headless --script tools/art_validation/vegetation/bake_studies.gd -- --check-only
godot --headless --fixed-fps 60 --script tests/vegetation/tree_studies.gd
godot --headless --fixed-fps 60 --script tests/vegetation/tree_studies.gd -- --xr-sim
godot --audio-driver Dummy --resolution 560x400 --fixed-fps 60 --script tests/vegetation/study_wind.gd
out=$(mktemp -d)
godot --disable-render-loop --audio-driver Dummy --resolution 960x600 --fixed-fps 60 --script tools/art_validation/vegetation/study_views.gd -- "$out"
godot --disable-render-loop --audio-driver Dummy --resolution 960x600 --fixed-fps 60 --script tools/art_validation/vegetation/study_views.gd -- "$out" --legacy-trees
```

在新目录按相同机位分别检查切档和行走。加 `pairs` 强制依次显示四个完整档及三个过渡中点，`pairs.json` 按该交替顺序记录整帧可见绘制调用和图元数。行走复拍沿山口观察方向跨入 8 米内，在旧街巷道内近看老槐，另存侧面及仰视。切勿把位于房屋内的理论距离点当作可通行位置。

```sh
out=$(mktemp -d)
godot --disable-render-loop --audio-driver Dummy --resolution 480x300 --fixed-fps 60 --script tools/art_validation/vegetation/study_views.gd -- "$out" day pairs
godot --disable-render-loop --audio-driver Dummy --resolution 560x350 --fixed-fps 60 --script tools/art_validation/vegetation/study_approach.gd -- "$out"
```

稳定画面和过渡都使用单表面。过渡时仍需提交相邻两档各自独有的三角形，不能以绘制调用数代替图元和整帧耗时。

复拍固定街屋细节、风相位和镜头，在 14 时及零时保存 PNG 和可见绘制统计。另用新目录在两条复拍命令末尾加 `bench`，每处记录五次绘制与读回的合计微秒数，不输出图片。统计包含整帧，不能当作单树耗时。

### 全镇替换复测

使用 Godot 4.7.2 Compatibility 对比旧正式版 `c8b1206` 与新版导出包，按 960 × 600 固定七机位复拍白天及午夜。[昼夜、行走与切档对照](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/town-trees-release)中的 `comparison.html` 可离线查看。切档细节单独对比上一轮四棵单树样板，旧正式版没有过渡中点。

- 14 组整帧平均可见绘制调用从 643.6 降至 641.3，可见图元从 581,370 降至 577,048。山口白天从 556,530 降至 538,272，河桥白天从 443,216 增至 444,230。软件渲染与读回耗时受机器负载影响，不能用于估算头显帧率。
- 61 棵受管理树木含视锥外节点。山口当前网格总三角面从 100,302 降至 87,248，桥边从 31,139 增至 37,116。远档保留更多细枝，后续重点检查桥边和街巷的实际遮挡与像素开销。
- 桌面和 XR 模拟各验证 49 × 841 个位置，每棵往返切换六次。16 项风动和 12 项过渡检查通过。松针四档静态最小间距约 0.42 米。保留目标设备实走和大风复核。
