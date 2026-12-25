# 归灯镇 · 市井六人

打开 [Godot 样板](../../../prototypes/gui_deng_town/examples/townsfolk/gallery.tscn) 按 F6。A 轮换七段动作，W 切换职业待机和原地步行，左右键近看，Esc 回总览，拖动旋转，Tab 切换灰模（书生保留覆盖裁面区域的长衫及同批配饰）。1–7 切换平静、迎客、狐疑、惊惧、悲戚、愠怒、诡笑。B 眨眼，空格切换说话，R 复位。主镇不加载此场景。

|角色|焊接底模|造型意图|
|---|---|---|
|书生 scholar|船工|高瘦、长脸窄颌，青衫书册|
|郎中 physician|掌柜|肩窄微俯、长鼻、灰须，背药箱|
|屠夫 butcher|船工|厚胸宽肩、方颌，红头带、皮围裙和刀|
|老妪 elder|纸扎女匠|矮小含胸、瘦颊、眼下皱纹，披肩和杖|
|商贩 trader|掌柜|圆腹宽脸，暖褐短衣和算盘|
|绣娘 embroiderer|纸扎女匠|细腰、柔和下颌，花簪和绣绷|

[参数表](profiles.json) 的 shape 传给 lseyesl/skills 438ef63 的 gnm_npc.Identity。height、shoulders、waist、hips、depth 控制身高、肩、腰、胯与厚度，stoop 是相对原身高的前倾位移。face、length、jaw、cheeks、eye_spacing、nose 控制脸宽、脸长、下颌、脸颊、眼距和鼻部。coat 是上衣的线性色乘数。服饰用绑定姿态坐标制作，修改身份后需复查手持物和发际线。握持使用手掌和合并的手指骨，手持物跟随手掌。身份烘焙进网格与静止骨架，24 个表情键单独保留。

## 重建与复查

从项目根目录运行，使用 Blender 4.3.2。请将 [lseyesl/skills](https://github.com/lseyesl/skills/tree/438ef63/skills/blender-python-modeling) 检出到游戏仓库的同级 skills 目录，保留仓库内的 .agents/skills/blender-python-modeling 软链接。构建和服装检测使用这份共享脚本，游戏运行、样板展示与截图不需要安装 skills。OUT 是临时输出目录。脚本始终读取相邻 innkeeper_face 下的原始焊接源文件，末尾可追加一个或多个英文角色 ID。若已手改样板，先保留修改再替换文件。

```sh
OUT=$(mktemp -d)
blender -b -t 3 --factory-startup --python-exit-code 1 -P art/characters/townsfolk/build.py -- "$OUT"
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/characters/townsfolk/check_drape.py -- "$OUT"
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/characters/innkeeper_face/check_motion.py -- "$OUT"
cp "$OUT"/*.blend art/characters/townsfolk/
cp "$OUT"/*.glb prototypes/gui_deng_town/assets/townsfolk/
cd prototypes/gui_deng_town
godot --headless --import
godot --headless --script examples/townsfolk/check.gd
godot --resolution 1600x900 --audio-driver Dummy --script examples/townsfolk/check.gd -- "$OUT/proof"
```

末条需要图形显示。复拍包含全员、素模正侧、每人七种表情及头骨姿态，迎客叠加闭眼和张口。颈耳自交检查不覆盖服饰。头部改编自 Google GNM V4.0，Copyright 2026 Google LLC，Apache 2.0，见 [许可](../innkeeper_face/GNM-LICENSE.txt)。源自[手绘风格化底模](../innkeeper_face/README.md)，本组另修改脸型、体态、着色、发型和配件。无官方模型权重。

## 五官与衣料精修

[portrait.py](portrait.py) 在焊接底模的毫米坐标中分别调整眉峰、眉粗、眼角、睑裂、鼻翼、嘴宽和嘴角，再由 GNM 烘焙体型。眼睑在每个形态键的位置上重算，以便闭眼与中性脸共用同一套参数。眉毛独立成片的底模和直接画在皮肤上的底模分别处理。调整后应并排检查平静、闭眼张口与左右转头。

[textiles.py](textiles.py) 生成墨竹、折枝花、钱纹、明线和补缀，按静止姿态铺设 UV。每人的布纹贴图打包在 Blender 中，和顶点底色相乘。请保留材质中的 ShaderNodeMix 及顶点色连接。Godot 检查会在从灰模切回彩色后确认两者都在。改动较大的体型仍需目测衣片边缘、束带和道具。

## 动作与主镇夜间显现

在 Blender 动作编辑器选择骨架，切换 Trade、Stride、Run、Bow、Reach、Turn 和 Sit。每人七段独立循环，24 fps，时间范围由 [motion.py](motion.py) 的 GESTURES 及步幅设定控制。导出后在 Godot 中由 [resident.gd](../../../prototypes/gui_deng_town/scripts/characters/resident.gd) 实例化 [Character System 2.0 共享配置](../../../prototypes/gui_deng_town/characters/townsfolk.tres)。每人使用本模型原生动画及服装辅助骨轨道，按实测腿长和步相匹配步速。游戏中的角色原点为足底，画廊以原生模型坐标采样。角色会低头看书、理药箱背带、看刀、扶杖抬手、抬算盘或提起绣绷。道具没有独立功能。前襟、衣摆、靴筒按高度及左右位置混合蒙皮，不需要布料物理。步行动画原地循环，主镇另算移动和地面高度，拐杖没有单独的落地约束。

正式主镇和战役遵循[昼夜规则](../../../docs/design/game-design.md)。白天只查物，暮鼓后才有机会遇见物件的主人。开场山路、导演拍摄与独立章节不启用[这六位亡魂](../../../prototypes/gui_deng_town/scripts/runtime/residents.gd)。调查对应住址的物件即可触发，表中的额外条件任选其一也可触发。调查包括本轮昼夜记录和上一轮留下的见闻，开门或点灯不算。

|角色与对应物件|额外条件|最早显现 → 启程返家|前半夜 → 深夜|反复未竟的事|
|---|---|---|---|---|
|书生 · 17 号纸灯|15 号戏面或取得旧灯|18:21 → 03:27|井巷 → 北市南口|向戏面宅俯身，回望空座，戏单总少一人|
|郎中 · 9 号药屉|22 号红线|18:42 → 03:18|高巷北段 → 高巷西段|向绣娘家递药，回头又递，药仍在手里|
|屠夫 · 11 号碗筷|13 号粗瓷碗或桥头挂灯|19:03 → 03:09|高巷口 → 客栈后巷|望向自家，俯身给面墙的人摆饭|
|老妪 · 14 号襁褓|仅本户|19:24 → 03:15|断巷西口 → 高巷口|朝襁褓宅探手、弯腰，怕惊醒小桃|
|商贩 · 5 号石磨|送走掌柜|19:45 → 03:00|东岸渡巷 → 水磨巷北口|望向磨坊反复盘点，多出一袋面和一张义庄收条|
|绣娘 · 22 号红线|9 号药屉|20:06 → 03:36|井巷西段 → 断巷药屉宅附近|朝药屉宅反复引线，低头检查断不开的线|

[住户记录](../../../prototypes/gui_deng_town/scenes/interiors/residents.gd)提供了物件和文字。上表的出场条件和动作编排是本次新增的演出规则。《红线》独立篇涉及 9、22、10、12 号宅，主镇只呼应药与线，14 号的桃字襁褓保留自己的故事。主线桥灯送别的是掌柜，六人不占用四位主线亡魂的送别状态、渡牌或结局条件。

[夜间路线](../../../prototypes/gui_deng_town/scripts/runtime/resident_routes.gd)配置街巷交点、室内外高程、夜间时刻和动作序列。[NPC Behavior System](../../../prototypes/gui_deng_town/addons/npc_behavior/README.md) 在共享路网执行 A* 寻路、让行和调度，游戏层决定显现、通行和对话。亡魂在家显现，通常等约 24 个游戏分钟后出门。22:30 换区，深夜循环职业动作并切换表情。午夜不重置路线。03:00 起分批回家，05:30 到凳边坐下，06:00 晨钟强制结束显现和交谈。即使被堵在门口或剧情跳时，白天也不留人影。02:30 后新满足条件者等下个暮鼓。读档按证据重新判断，从家中出发，不存逐帧位置。

居民会等玩家让出通道，不会推开玩家。过门时暂时保留门的控制权，只关自己打开的门，玩家站在门扇范围内则延后关门。没有增加阻挡玩家的实体碰撞。

靠近可见居民，用 E 或手柄 X 发问。沈照问完后自动答话，再按可提前听答或告辞。22:30 与 03:00 切换答话内容。问题与答话在 [presentation.tres](../../../prototypes/gui_deng_town/story/presentation.tres) 的 street/ 条目中。口型按字幕时长驱动，没有录音。剧情字幕优先，走远或天亮会结束本次交谈。交谈不会完成入户调查、改变任务或写入存档。

进入 32 米内按顺序异步请求模型，首次加载后在本次场景中复用。远处仍推进路线。通常在 25 米外隐藏并停用骨骼动画，已可见的返家居民沿途保留至 55 米，10 米外停用面部更新和脚底 IK，并清除锁脚状态。动态投影在 10 米外关闭，回到 8 米内恢复。

在 Godot 工程根目录复查，OUT 指向可写的绝对路径。动作复拍按循环进度同步六人以便逐帧比较，游戏中各有自己的时长。

```sh
godot res://scenes/main.tscn
godot --headless --script addons/npc_behavior/check.gd
godot --headless --fixed-fps 60 --script tests/ground_contact.gd -- residents
godot --headless --fixed-fps 60 --script examples/townsfolk/ground_bench.gd
godot --headless --script examples/townsfolk/check_motion.gd
godot --resolution 1280x720 --script examples/townsfolk/check_motion.gd -- "$OUT/motion"
godot --headless --fixed-fps 60 --script examples/townsfolk/check_town.gd
godot --resolution 1080x608 --fixed-fps 60 --script examples/townsfolk/check_town.gd -- "$OUT/street"
godot --resolution 640x360 --fixed-fps 60 --disable-vsync --script examples/townsfolk/street_bench.gd
```

[西巷性能对比](../../../prototypes/gui_deng_town/examples/townsfolk/street_bench.gd) 在战役场景激活所有线索，00:30 等六人到达深夜停留点，03:42 让六人同时处于返家途中，在同一相机下按关、开、开、关测试。每段预热三帧，记录六帧。Godot 4.7.2 GL Compatibility、640×360、llvmpipe 下，关闭居民时中位数为 928 次绘制、1,358,847 个图元。开启后为 941 次、1,393,487 个图元，与迁移前同机位一致。六人都在返家，不代表六人同时入镜。对照仅隐藏和暂停角色，未测首次加载或内存。软件渲染帧耗时受并发任务影响，不能推算实际设备帧率。

六人同时近距离步行的独立压力测试使用平地、无画面、固定 60 Hz。按完整、精简、精简、完整的顺序运行 [ground_bench.gd](../../../prototypes/gui_deng_town/examples/townsfolk/ground_bench.gd)，每轮按关、开、开、关切换 IK，每段预热 30 帧后记录 120 帧。开启 IK 时，两次完整采样的物理帧间隔中位数为 14.93 和 17.66 毫秒，精简为 3.76 和 5.22 毫秒。关闭时为 0.18 至 0.31 毫秒。该值含引擎和并行任务调度，不是单独求解器耗时。

共享配置启用 compact_sole，每脚保留 17 至 25 个外缘点。独立检查仍用完整下身网格，六人步行、跑步在平地、上下坡、台阶、上下阶和混合动作共 84 组通过。平地步行支撑期最大滑移 0.34 毫米。老妪右手拐杖另计，上阶步行最低点低于踏面 8.86 厘米，跑步为 9.13 厘米。脚底 IK 不修正手持物。

[主镇实拍](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/npc-behavior-v1)（[迁移前](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/night-echoes-v1)）包括六人深夜交谈、书生返家与晨钟前后同机位对照。冻结主镇流程时，时钟文字由 refresh_clock 更新，场景光照另调 update_hillside_lighting。无画面回归还会按默认六分钟一昼夜的速率，连续推进暮鼓至晨钟，检查六人显现顺序、各自穿过家门和天明清场。

## 外衣贴合与复查

腰带、盘扣、贴身前襟、披肩纹样由 textiles.py 的 tailor 在底模静置姿态中绘入原衣 UV 图集，使用原衣的蒙皮权重。投影时按手臂权重排除衣袖。调整版型需从原始焊接文件重新生成，不可在已经绘制的图集上反复叠加。Tab 隐藏独立配件后，灰模中仍能看见原衣轮廓。

书生长衫与屠夫下围裙保留独立网格。wardrobe.py 按腰、胯和下摆高度设置截面，收起底模腰结，并对书生内层衣裤同步调整全部形态键。检查 Trade 的半程抬手、Stride 的两个跨步极值和背面，重点看衣片是否脱离腰带、腰包是否顶穿前襟、长衫两侧是否露出裤腿。腰头保留缝入内层的重叠量。更换底模时需重测截面和 UV 覆盖范围。

## 模块化服装样板

六人均使用 lseyesl/skills 的 438ef63 或兼容版本。按 profiles.json 从干净的焊接底模重建，或在工作副本中直接编辑样板 .blend，再用第二条命令导出手改结果。后一条命令不会重跑裁剪或身份变形。OUT 应为可写的新目录。

```sh
blender -b -t 3 --factory-startup --python-exit-code 1 -P art/characters/townsfolk/build.py -- "$OUT"
blender -b -t 3 --factory-startup --python-exit-code 1 -P art/characters/townsfolk/build.py -- "$OUT" --from-blend
```

- Blender 里保留隐藏的 GNM.Full.SpiritFace。它是变形后、未裁面的原穿衣底模。显示时先隐藏裁面身体与外衣。SpiritFace 负责 24 个表情，Jacket、Bib、Shawl、Tunic、Vest、Bodice 是从底模按区域和权重提取的贴身衣片。接缝锁定，内部按法线少量放松。原有图集、顶点色和骨架共用。
- 按部件标记拆开头饰、道具、靴子、书生长衫及屠夫围裙。体型变形同时作用于静置骨、衣物和角色。书生、屠夫、老妪分别从身体裁掉 2105、173、218 个多边形，其中 593、173、218 个用于贴身衣片。书生另裁去 1512 个被长袍覆盖的内层面。郎中、商贩和绣娘分别移出 60、60、72 个面制作贴身衣片。改短长衫须重算 modules.py 中的覆盖区。
- 导出在副本中合并同材质的 Costume 配件，头发常色转顶点色。输出按身体、贴身衣片、服装道具、头发分成四个蒙皮节点。使用脚本导出，直接导出整个场景会包含备份。

下列命令在 Godot 工程目录执行，均需要图形环境。第一条采样动作，第二条输出七张同机位对照，第三条记录六人同屏步行的开销。

```sh
godot --audio-driver Dummy --resolution 160x100 --fixed-fps 60 --disable-vsync --script examples/townsfolk/check_wardrobe.gd
godot --audio-driver Dummy --resolution 2160x648 --script examples/townsfolk/check_wardrobe.gd -- "$OUT/poses"
godot --audio-driver Dummy --resolution 1024x360 --fixed-fps 60 --disable-vsync --script examples/townsfolk/wardrobe_bench.gd -- "$OUT/stride.png"
```

## 垂坠与坐姿回归

[drape.py](drape.py) 保留衣片范围、顶点分区和各角色的版型参数。体型确定后，GNM 的 `gnm_drape.py` 绑定左右 Sleeve 和 Hem，老妪与绣娘另加 Sash。手臂带动宽袖，腿部带动长袍和围裙。[motion.py](motion.py) 将主动作相位、肩肘角度和落座进度传给 GNM 的 key、swing 和 compress，烘焙进七段动作。屠夫围裙增加两道截面，坐下时沿膝部转折。老妪的腰腹骨分担前襟压缩。新增动作也需制作这些骨骼的动画，运行时没有布料模拟、座椅接触或道具避碰。

在仓库根目录运行下列命令检查已保存的六份源文件。也可在命令末尾附加 `-- "$OUT"` 检查临时构建。脚本检查 24 个表情键的名称和位移、七段动作的辅助骨轨道与蒙皮，再用 `gnm_drape_checks.py` 计算腰部自交和围裙间距。以 Sit 第 30 帧为准，屠夫围裙末端 18 点距身体表面的均值从 0.0590 降到 0.0314（Blender 世界单位）。老妪前腰固定 562 个面的非相邻相交对数从旧版模拟坐姿的 326 降到 15，静置为 14。这个数包含衣料原有的重叠，不能直接换算为可见折痕数。

```sh
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/characters/townsfolk/check_drape.py
```

Godot 的 check_wardrobe.gd 无输出目录时，通过项目软链接加载 `gnm_crossings.gd`。本地脚本负责动作采样、从合并配饰中选出长袍和围裙、指定腰缝高度。共享脚本在骨架坐标系中检测穿插。每人每段取 12 个姿势，共 504 次，检查贴身衣片边对身体、自由衣摆边对身体及贴身衣片、袖口区域对躯干。腰头缝入内层的重叠单列。检查未覆盖完全包裹、反向边穿透、全身自交、靴子和头饰、手持物及采样帧之间的碰撞。

与 旧版第300次提交 对比，Godot 4.7.2、GL Compatibility、llvmpipe，六人同屏步行，预热 8 帧后取 48 帧。绘制调用从 49 降到 38，提交图元从 68,368 增至 68,440。帧间隔中位数从 273.8 ms 降到 218.8 ms，P90 从 347.0 ms 降到 249.8 ms。软件渲染受机器负载影响，不能据此推算 VR 帧率。
