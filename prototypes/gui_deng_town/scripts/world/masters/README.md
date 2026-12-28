# 四树样板

用 F6 运行 `scenes/previews/tree_masters.tscn`。数字 1 到 4 分别选松、老槐、垂柳和银杏，左键拖动环绕，滚轮改变观察距离，空格开关风动。左上显示相机至树根的距离、当前级别和三角面数。正式主镇与预览共用四级资源。松树、垂柳、银杏及旧街红绳老槐由 `town_trees.gd` 接管现有节点。12 棵枯树保留各自的种子和旧版分级，远山林带仍使用合批网格。

## 制作约定

- 在 `specimen.gd` 中按米编辑树干走向和主枝末端位置。四级都从同一组落点建模。远景保留主干拐点，松树各级保留双折长枝，其余树种最远级简化主枝，省略根部和红绳。
- 在 `crowns.gd` 中先组织树冠暗面和空隙，再画外沿笔触。松树按横向层次留白，柳帘分悬挂点，银杏在灰墙前压低橙红色，老槐以粗大分叉、折枝和朱绳作识别特征。材质色板集中在 `ink.gdshader`。
- 山口松树保留主扇折面，侧扇用直笔触。近两档共用六边形冠团和 550 个笔触，1,100 个笔尖顶点的位置及贴图坐标由主镇测试比对。烘焙时在平面法线生成后合并属性相同的顶点。四档分别为 3,532、2,165、676、422 个三角面，统计索引网格时用索引数除以三。
- UV2.x 区分木质、笔触、冠团和绳索。叶片的顶点色 alpha 是固定权重，挂点为 1，柳梢为 0。柳丝按整条长度连续变化，重复贴图时不重置。冠团、枝干和绳索共用同一基础位移。风动包围盒预留 0.55 米。
- 运行时添加 `catalog.gd` 节点后用 `plant(kind, transform)` 加树。独立样板按树根距离在 35、18、8 米切换，远离时依次在 9、19、36 米退出。每个样板首次同步加载其四级资源，后续共享网格，每组树的风力独立。按需在加载画面调用 `load_levels(kind)` 预热。

正式主镇按相机到 LOD0 世界包围盒的最近距离计算，计入旋转、非均匀缩放和风动余量。树根周围至少覆盖水平各方向 2 米、高 2 米的区域，避免窄巷小树在旧切换点跳变。靠近时在 31、14、8 米升档，远离时在 10、16、33 米降档。始终以同一档的包围盒为准，防止换网格后距离反复跨过阈值。LOD1 与 LOD0 共用笔触数量、宽度和柳帘分束，主要通过减少折面、曲线采样和枝干截面节省几何。

## 烘焙与验证

在工程根目录执行。几何或材质引用改变后重新烘焙，提交四个压缩资源。单独修改着色器代码无需重烘。

```sh
godot --headless --script tools/art_validation/vegetation/bake_masters.gd
godot --headless --script tools/art_validation/vegetation/bake_masters.gd -- --check-only
godot --headless --script tools/art_validation/vegetation/masters_bench.gd -- --prepare
godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 640x360 --disable-vsync --script tools/art_validation/vegetation/masters_bench.gd
```

资源复验检查面数递减、包围盒、法线、风权重、跨级与滞回、共享和风力隔离。准备时间对比同一进程中生成 16 个样板网格与读取 4 个资源包的耗时，受缓存影响。渲染对比单独摆放四树，采用旧版中景和新版中景，固定相机与灯光，按旧、新、新、旧顺序每组预热 6 帧、记录 20 次绘制完成事件间隔。该值包含 CPU 等待，不能推算头显 GPU 帧时。

老槐在烘焙时由 `scholar.gd` 沿旧街整形，保留 1.9 米以下的树根和树干。红绳集成在树网格中。移动 2、13 号房屋或树池后需重新校核两侧屋檐。街巷树按四档最大半径和 0.55 米摆动余量收窄，桥柳沿 Z 方向单独避让。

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

## 概念图单树候选

在工程目录执行 `godot res://scenes/main.tscn -- --tree-studies`。去掉参数即回到原版。只按 `studies/placements.gd` 中的树种与原有世界 XZ 落点匹配，误差上限 1 厘米。样板以米为单位沿世界轴塑形，保留原树根、父节点与碰撞，其他活树、枯树及远林沿用正式方案。若街区调整后树位变化，先在主镇重新量取坡面、路面和建筑净距，再更新落点及回归。

|位置与样板|造型约束|LOD0|LOD1|LOD2|LOD3|
|---|---|---:|---:|---:|---:|
|山口石灯旁松树|根贴坡，长枝跨向道路，松针分层留出山雾|3224|2166|1149|636|
|河桥垂柳|主枝探水，柳丝疏密相间，保留下垂曲线和起止点|3792|2826|1673|1037|
|戏台旁银杏|灰墙前的低饱和赭黄扇叶，少量落叶|4376|3582|1593|1023|
|旧街老槐|老干树瘤、分杈、绳结与朱绳|5002|4000|1758|947|

- 在 `studies/riverside.gd` 修改松柳，在 `studies/courtyard.gd` 修改银杏、老槐。共用笔触图集与 `grove_wind.gdshaderinc`，样板色阶、顺木纹的干笔和青苔由 `studies/wash.gdshader` 处理。各档合成单表面，运行时读取独立压缩资源。
- 沿用主镇 8、14、31 米进入与 10、16、33 米退出规则。四档共用几何并集外扩 0.60 米的包围盒。近两档的每个叶片角点、采样坐标、颜色及风动权重逐一相同。远档按固定顺序减少叶簇，保留主枝和剩余柳丝的曲线采样。
- 行走时相邻两档用 0.28 秒互补像素遮罩交替显示，复用同一风动材质。过渡期间每棵多画一次旧网格，结束后移除旧网格引用。跨多档的镜头跳转和停用调度后的定点复拍直接选档。中远档面数高于正式版，推广前需在目标头显检查细枝闪烁、过渡和多树同屏开销。

在工程目录烘焙、校验并复拍。风动测试需要图形设备。桌面和 XR 模拟测试以固定步距驱动主镇的实际分档逻辑，另测阈值附近折返，不能替代设备实走。

```sh
godot --headless --script tools/art_validation/vegetation/bake_studies.gd
godot --headless --script tools/art_validation/vegetation/bake_studies.gd -- --check-only
godot --headless --fixed-fps 60 --script tests/vegetation/tree_studies.gd -- --tree-studies
godot --headless --fixed-fps 60 --script tests/vegetation/tree_studies.gd -- --tree-studies --xr-sim
godot --audio-driver Dummy --resolution 560x400 --fixed-fps 60 --script tests/vegetation/study_wind.gd
out=$(mktemp -d)
godot --disable-render-loop --audio-driver Dummy --resolution 960x600 --fixed-fps 60 --script tools/art_validation/vegetation/study_views.gd -- "$out"
godot --disable-render-loop --audio-driver Dummy --resolution 960x600 --fixed-fps 60 --script tools/art_validation/vegetation/study_views.gd -- "$out" --tree-studies
```

复拍固定街屋细节、风相位和镜头，在 14 时及零时保存 PNG 和可见绘制统计。另用新目录在两条复拍命令末尾加 `bench`，每处记录五次绘制与读回的合计微秒数，不输出图片。统计包含整帧，不能当作单树耗时。
