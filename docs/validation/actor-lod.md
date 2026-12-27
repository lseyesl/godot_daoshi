# 沈照与主镇十名 NPC 的四级运行版

[沈照对照与 XR 统计](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/shen-lod-v01) · [七人图像、交互对照与统计](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/actor-lod-v02) · [首批三人对照](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/actor-lod-v01) · [v13 制作源基线](audit.md)

四位主线亡魂由角色配置挂载，市井六人由 Resident.model_path 解析。Character System 2.0 使用同一套骨架、动作与挂点。v13 GLB 和可编辑源保留。表内三角面包含常驻道具。沈照的临时手持法器由仪式系统管理。

|资源 ID|LOD0|LOD1|LOD2|LOD3|骨骼|职业道具|
|---|---:|---:|---:|---:|---:|---|
|shen-zhao|32,359|14,970|6,295|2,261|103|沈照腰铃、纸符、符袋|
|keeper|31,135|14,498|6,174|2,309|95|保留钥匙，加线装账簿|
|scholar|30,087|13,995|5,933|2,224|100|保留挎包，加书卷|
|elder|30,066|13,948|5,901|2,158|101|木杖|
|ferry-worker|32,405|15,016|6,358|2,329|95|船工短桨|
|paper-artisan|30,880|14,407|6,158|2,346|96|纸扎女匠纸灯、纸花|
|temple-keeper|30,319|15,100|6,796|2,616|95|守殿人铜铃、念珠|
|physician|32,931|15,344|6,520|2,430|99|郎中药包、药箱与葫芦|
|butcher|32,203|14,946|6,318|2,321|99|屠夫切肉刀、刀鞘|
|trader|29,975|13,966|5,953|2,260|100|商贩杆秤、算盘|
|embroiderer|31,785|14,856|6,374|2,451|101|绣娘线轴、绣绷与丝线|

## 运行规则

- 逐图元从上一档选择原顶点，连同 UV、蒙皮、顶点色和形态键位移一起重排。按当前 Compatibility 渲染器把线性底色转换为 sRGB 后乘入顶点色，按贴图合并，面部和衣身分开。复用原骨架、动画、材质和面部节点。每次只换网格，带回当前表情值和材质覆盖。基础 .scn 只带 LOD2、LOD3。15 米内后台请求 -1.res，8 米内请求 -0.res。超出 18、10 米分别释放，人物隐藏时两档都释放。等待期间保持可用档，瞬移到近处可能短暂看到低档。每次请求都异步收取，销毁或走远后丢弃迟到结果。当前导出预设为 all_resources，按依赖导出时需显式带上这两档。
- 十一人保留 1536×1024 主贴图，肩部共用一张 256×256。仅处理不透明材质，去除无用透明通道，使用 Godot 的 VRAM 压缩与 mipmaps。按像素内容命名，更新源时复查旧图依赖。贴图全档共享，近档额外载入几何。角色碰撞体按原高精静止包围盒计算，道具完成挂载后再显示。
- 距离按镜头到角色局部原点上方 0.9 米计算。远离在 5.55、12、21.8 米切换，接近在 4.45、10、18.2 米切回。NPC 近两档原速采样，后两档目标 24 与 12 Hz。视锥外或遮挡持续 0.26 秒后目标 4 Hz。累计时间后推进动作，手动控制的播放器除外。游戏逻辑、交互和寻路时钟保持不变。主镇居民原有的 10 米表情和 IK 范围及作息显隐继续生效。
- Godot 视口负责遮挡剔除。扩大包围盒的通知器只影响动画更新，不主动隐藏人物。职业道具取右手挂点与烘焙握持偏移，在角色坐标系维持朝向。近两档手杖向下探测地面，远处回退到角色基面。未新增手指握拳动作或道具碰撞。

## 沈照和 PCVR

[沈照 GNM 衣装与穿插实测](../../art/characters/shen_zhao_gnm/README.md) 记录高精源和重建步骤。保留青灰道袍的 UV2、93 根原骨和 24 个表情通道。四档都带另加的十根服装骨。鞋、发髻和腰铃独立挂载，四束鬓发合并为独立可变色表面，切档继承实时材质覆盖和 24 个表情权重。四名主线亡魂从 shen-rig.scn 读取同源静姿骨架，避免为重定向加载高精网格或动作副本。

- 主角所有档位按原时钟播放。靠近时可直接请求 LOD0。走远时保留近档至中档就绪或释放阈值。VR 继续使用独立手柄模型，隐藏的主角不请求近档，省去脚底 IK、面部更新和服装辅助骨更新。移动、跳跃和脚步事件仍读取动画相位。
- 开启 PCVR 后，每个视口同时只放行一个角色网格分档请求，完成后隔一帧再发下一个。每帧按当前距离重判，近于 4.45 米直接请求最高档，冷启动先显示常驻档。多人同时靠近时需要等待顺序加载。此限制只覆盖角色近景资源。
- 基线 旧版第336次提交，Godot 4.7.2 Compatibility，llvmpipe 单目独立测场 720×600。沈照从 24 次绘制、77,830 图元降至 11 次绘制。当次四档为 32,361、14,968、6,293、2,262 图元，加入衣装骨后的数据见上表。194 帧步行镜头从 3 到 24.12 米再返回，六次相邻切换，无误剔除。仪式握铃和画符分别采样 11 次，阳火变色、角色换装和步态单独回归。

主镇 768×432 同机位，第三人称从 717 次绘制、395,826 图元降至 678 次、350,357 图元。模拟 XR 视角原本就隐藏身体，两版均为 647 次、357,404 图元。5、11、20 米处用同姿势相邻档截图与背景最大通道差大于 12 的像素估算轮廓交并比，分别为 99.2%、98.0%、96.4%。该指标不衡量五官或纹理细节。

### 模拟 XR 压力测试（添加服装骨之前，旧版第337次提交）

五轮交替启动独立进程，主镇加载并运行十个物理帧，另挂六名居民预热 30 帧后同时进入近景。每轮采样 270 帧，下表取各轮指标的中位数。Godot 静态分配量不含显存，新增峰值为采样期间相对六人显示前的增量。CPU 间隔取相邻 process_frame 之间耗时，剔除手动补足 90 Hz 的等待。无头测试未覆盖双眼渲染、驱动上传和合成器。

|指标|原版|运行版|
|---|---:|---:|
|启动到十个物理帧（秒）|11.99|10.40|
|启动峰值（MiB）|696.8|679.1|
|六人近景新增峰值（MiB）|57.5|37.9|
|同时在途请求|12|1|
|六人最高档全部就绪（毫秒）|534.1|441.8|
|CPU P50（毫秒）|2.16|2.42|
|CPU P95（毫秒）|4.84|4.89|
|CPU P99（毫秒）|7.05|7.62|

每版共 1,350 帧，超过 11.11 毫秒的帧由 3 帧降到 1 帧，最大值由 42.85 降到 35.76 毫秒。前三轮 P99 略升，追加两轮并保留全部结果。内存与请求峰值下降，CPU 各分位仍偏高，不能据此判定帧时间整体改善。真实头显需复测双眼 GPU、重投影和转身时的尾帧。

## 新增七人对照

基线 旧版第335次提交。Godot 4.7.2 Compatibility、llvmpipe。固定相机、灯光和步行姿势，分三位主线亡魂和四位居民两组拍摄。两组分别统计，非七人同屏。独立测场 1000×560，数据为可见绘制次数 / 图元。

|组别|高精源各距离|3 m|8 m|15 m|26 m|
|---|---:|---:|---:|---:|---:|
|船工、纸扎女匠、守殿人|74 / 220,992|18 / 93,604|18 / 44,523|18 / 19,312|18 / 7,291|
|郎中、屠夫、商贩、绣娘|103 / 302,710|24 / 126,894|24 / 59,112|24 / 25,165|24 / 9,462|

- 各组步行时镜头从 3 至 24.12 米往返 194 帧，每人六次相邻切换。5、11、20 米同姿势强制相邻档对拍，按下述剪影算法，主线组重合 98.92%、98.59%、96.95%，居民组 99.24%、98.67%、96.64%。遮挡后两组均归零，撤墙后恢复 18、24 次绘制。
- 七人的基础场景共约 12.39 MiB，LOD1 约 18.69 MiB，LOD0 约 38.43 MiB，均为磁盘尺寸，不含外部贴图。各自新进程读取底色纹理，按 RID 去重，含 mipmaps 的图像数据从 45,416,448 字节降到 7,383,848 字节。未包含驱动开销、骨骼与网格。连续三轮交替启动独立进程，依次加载七人，耗时中位数从 1,173 ms 降至 258 ms。只计首次 load 与 instantiate，运行版不含后续近档载入，后台任务和系统缓存会影响结果，不能作为场景启动或头显帧率指标。
- 十人的初始场景不直接依赖任何近档，逐人检查 14 米仅请求 LOD1，3 米再载入 LOD0，26 米缓存释放。40 个档位全部检查 24 个表情名称、实际位移和切档权重。骨架检查涵盖服装骨、父级和静止变换。

### 正式主镇西巷夜间

通过 examples/townsfolk/street_bench.gd 进入真实主镇，设置六户均已调查、夜间 3.7 时、640×360 固定机位。启用与停用居民各取 12 帧，按中位数比较。这里统计整帧渲染，口径与上方独立测场的视口可见数量不同。

|状态|基线绘制|运行版绘制|基线图元|运行版图元|
|---|---:|---:|---:|---:|
|关闭居民|851|851|1,313,433|1,313,433|
|启用居民|915|863|1,464,429|1,343,145|
|居民带来的增量|64|12|150,996|29,712|

整景图元少 8.28%，居民增量少 80.32%。本机位只覆盖当时视野内的居民。并行任务负载不同，关闭居民时软件渲染耗时也有变化，不能据此判断 FPS 增幅。角色组合 84 项、系统 247 项、六人 42 段动作及两组接地回归通过。多人同时预取与近档贴图复用已检查。

## 首批三人历史同机位结果

基线 旧版第334次提交。Godot 4.7.2 Compatibility，Mesa llvmpipe，固定步长。表内为视口可见绘制次数与图元，未计阴影等额外通道。软件渲染数据不能推算头显帧率、GPU 时间或首次加载耗时。

|画面|原绘制|新绘制|原图元|新图元|
|---|---:|---:|---:|---:|
|三人 3 m|60|19|219,262|91,288|
|三人 8 m|60|19|219,262|42,441|
|三人 15 m|60|19|219,262|18,008|
|三人 26 m|60|19|219,262|6,691|
|戏台夜间南望|696|681|757,729|685,688|
|同机位临时隐藏掌柜|675|675|683,379|683,379|

主镇 640×360，六机位各取昼夜。其余 11 个机位统计不变。南望减少量正好等于掌柜从 74,350 面换成 2,309 面的差额。三人同屏数据来自独立 1000×560 测场，不能外推为整镇降幅。

- 步行动作推进，镜头 3 至 24.12 米往返 194 帧，每人六次相邻切换，无误剔除。另在每条分界线附近 ±0.12 米往复 20 次。固定步行姿势在 5、11、20 米强制相邻档对拍，三人合并剪影交并比分别为 99.14%、98.21%、96.75%（任一 RGB 通道与背景差超过 12 计入前景）。远处仍有细节简化，剪影指标不覆盖衣纹与表情。
- 三人共 12 个档位逐项检查 24 个通道名称、非零位移及换档权重，逐骨比对名称、父级与静止变换。每 120 次 60 Hz 更新，远两档和遮挡档分别采样 48、24、8 次。老妪行走与坐姿在平地和正负 0.12 弧度坡面上测得杖尖间隙约 9 毫米。

- 独立测场在 12 米位置插入箱形遮挡体，三人都进入降频状态，可见绘制和图元归零。移除遮挡后复拍恢复 19 次绘制与 18,008 个图元。掌柜剧情口型、居民 42 段循环动作、夜间对话与返家、两组脚底接地测试、84 项角色组合和 XR 模拟启动通过。

## 复烘与复测

在 prototypes/gui_deng_town 下执行，先导入高精源。使用 NumPy、SciPy、Pillow 和 meshoptimizer 0.2.30a0。烘焙时停止并行游戏与测试，避免脚本读到上一版场景。仅在重建后加 catalog 更新清单，日常回归省略该参数。

```bash
work=$(mktemp -d)
godot --headless --import
python3 -B ../../scripts/blender/second/actor_lod.py "$work"
godot --headless --import
godot --headless --script ../../scripts/blender/second/pack_actor.gd -- "$work"
godot --headless --fixed-fps 60 --script tests/characters/actor_lod.gd -- catalog
python3 ../../scripts/check_project_docs.py
godot --headless --fixed-fps 60 --script tests/characters/actor_lod.gd
godot --headless --fixed-fps 60 --script tests/story/innkeeper_face.gd
godot --headless --fixed-fps 60 --script examples/townsfolk/check_motion.gd
godot --headless --fixed-fps 60 --script examples/townsfolk/check_town.gd
godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 1000x560 --script tools/art_validation/characters/actor_lod.gd -- "$work/live"
godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 640x360 --script tools/art_validation/architecture/prop_walk.gd -- "$work" after cast
```

基线用单独已导入的 旧版第334次提交 工程，人物复拍使用新版脚本绝对路径并传入 `-- "$work/baseline" baseline`，主镇改传 `-- "$work" before cast`。脚本使用调试断言，检查错误输出和完成标记。


复拍新增七人时，在当前工程和已导入的 旧版第335次提交 各自工作目录中运行，脚本路径取自新版。对话复拍固定相机方位，运行版等近档就绪后再截图。基线将 mode 设为 baseline。主镇居民压力机位同时记录居民禁用和启用两组数据。

```bash
mode=live
scripts="${LIVE_PROJECT:-$PWD}/tools/art_validation/characters"
mkdir -p "$work/$mode"
for group in spirits citizens; do
  godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 1000x560 --script "$scripts/actor_lod.gd" -- "$work/$mode/$group" "$mode" "$group"
done
godot --rendering-method gl_compatibility --script "$scripts/actor_memory.gd" -- "$work/$mode/memory.json" "$mode"
for view in tests/story/spirit_faces "$scripts/../../../examples/townsfolk/check_town"; do
  godot --fixed-fps 60 --resolution 640x360 --script "$view.gd" -- "$work/$mode/town"
done
godot --fixed-fps 60 --resolution 640x360 --script examples/townsfolk/street_bench.gd
```


### 沈照复拍

单独重建时，在 actor_lod.py 和 pack_actor.gd 的工作目录参数之后追加 shen-zhao，照常导入新增贴图、刷新 catalog 并运行校验。每次同时生成不含网格和动画的重定向骨架。以下脚本用新版绝对路径，在两份工程目录分别执行，输出目录分开。五轮压力测试应交替启动独立进程，避免与其他烘焙、渲染并行。

```bash
mkdir -p "$work/$mode"
godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 720x600 --script "$scripts/shen_lod.gd" -- "$work/$mode"
godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 768x432 --script "$scripts/shen_town.gd" -- "$work/$mode"
godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 768x432 --script "$scripts/shen_town.gd" -- "$work/$mode" --xr-sim
godot --headless --fixed-fps 90 --script "$scripts/xr_actor_stream.gd" -- "$work/$mode/xr1.json" --xr-sim
```

## 近景直接出场与回程

角色在 4.45 米内首次出现时优先请求 LOD0。已有 LOD1 时保留中档供回程使用，冷启动后向外走到 4.45 米开始请求中档，在 5.55 米切换前留出加载时间。中档未就绪时沿用已加载的近档，近档加载失败可回退至中档。离场时仍须收完在途请求。

在工程目录执行 `godot --headless --fixed-fps 60 --script tests/characters/close_stream.gd`。Godot 4.7.2，十名 NPC 同时在 3 米处首次请求，每版独立进程三次。请求数由 20 降至 10，新增资源文件共 81.20 → 54.63 MiB，Godot 静态内存增量 94.34 → 63.26 MiB。测量起点为远档挂载完成后，未计显存。正常从远处走近仍会经过中档。模拟 XR 六人同时靠近最多一个请求在途，未做头显帧率测试。
