# XR System 2.0 · 归灯镇

使用 Godot 4.7.2 内置 OpenXR 和已随仓库安装的 [Godot XR Tools 4.5.2](https://github.com/GodotVR/godot-xr-tools/releases/tag/4.5.2)。先在工程目录执行一次 `godot --headless --import`。无需重复下载。默认桌面渲染器仍为 Compatibility。

## 启动

在 `prototypes/gui_deng_town` 运行。默认 F5 进第三人称，V 或按下右摇杆切到第一人称，再按恢复。WASD 行走，鼠标环顾，E 调查，F1 手记。第一人称隐藏自身角色，保留碰撞、交互高度和音效。F6 独立单元和导演拍摄沿用各自镜头。

```sh
godot --path . -- --first-person
godot --path . -- --xr-sim
godot --path . --rendering-method mobile --rendering-driver vulkan --xr-mode on -- --pcvr
```

- Windows 先连接头显与控制器，进入当前 OpenXR 运行时对应的 PCVR 环境（例如 Quest Link 桌面），再双击工程目录的 `pcvr.cmd`。脚本依次使用环境变量 `GODOT` 指定的可执行文件、Steam 注册的 Godot 安装目录、Steam 默认目录和 PATH 中的 godot.exe。额外参数传给引擎，例如 `pcvr.cmd --quit-after 240`。
- 排查黑屏时查看 `%APPDATA%\Godot\app_userdata\归灯镇 · 序章场景\logs\godot.log`。应出现 Vulkan 和 `PCVR: views=2 use_xr=true camera_current=true`。仅从编辑器开启 OpenXR 会缺少主镇需要的 `--pcvr` 参数。若出现 `XR_ERROR_FORM_FACTOR_UNAVAILABLE`，请先在头显内确认已进入电脑端 VR 环境，再退出游戏并重新运行脚本。
- PCVR 使用单独启动参数，毋须更改项目全局设置。进入场景后若无法初始化 OpenXR，回退桌面第一人称并显示提示。若驱动在启动引擎前就失败，请直接运行第一条命令。已进入 XR 后失焦会释放操作，恢复跟踪后松开各键和摇杆再继续。
- 模拟入口是单目桌面调试，鼠标和键盘控制，F1 打开空间手记。模拟模式下 B 听铃，C 打开符纸，左右方向键换符，鼠标左键描画，回车确认，Esc 或 C 取消。手的位置固定在视野下方，提示采用 VR 键位。没有头显时，可用下方脚本验证控制器操作。
- 从桌面进入头显需要重启。正式游戏接入只覆盖正式归灯镇自由探索。未支持独立一体机、手指追踪或任意刚体抓取。

## 载入和画面

启动窗口会显示主镇资源读取进度。读完后引擎还要在主线程生成街屋、碰撞和场景节点。两种 XR 入口使用较疏的屋瓦网格，进入 XR 后缩短远景细节和阴影距离。手记纹理按 30 Hz 刷新，头部跟踪和手柄拖放按原频率更新。关门的住宅在接近时分帧预加载，门前和屋内优先。

复测时分别记录首次启动和再次启动到可操作的时间。固定头显刷新率与渲染比例，从入镇街转向客栈、推门、打开手记并拖动，再沿高巷与山路往返。用 OpenXR 运行时检查 CPU、GPU 帧耗时和重投影。90 Hz 下每帧约 11.1 毫秒，模拟器不能测出双眼渲染的耗时。

## 控制器

| 操作 | 作用 |
|---|---|
| 左摇杆 | 按头部水平朝向移动 |
| 右摇杆左右 | 每次转 30°，回中后可再次转动 |
| 右摇杆前推 | 用右手指向地面，出现青环后松开短移，侧拨取消。无环时不移动 |
| 按下右摇杆 | 保持正常坐姿或站姿，重新校准眼高和水平中心 |
| 右扳机 | 手记打开时指向「合上手记」按下再松开，平时使用当前调查提示，开门、挂灯、摇铃、拾取或操作寺院机关 |
| 右握把 | 手记打开时按住拖动，松开固定。转头不会带动手记，重开时回到眼前。平时指向可调查的账簿、旧灯笼或字条，射线转青后握取。松手撤去手中展示，已取得线索仍保留 |
| 右 A / B | 自由探索时摇随身铃 / 打开符纸。桥头可转灯时改为朝山路 / 桥面转灯 |
| 左扳机 | 长按回应，松开取消。香炉旁按下上香 |
| 左握把 | 燃护身符 |
| 左 X / Y | 收回阳火 / 开关手记。Index 左手对应 A / B |
| 左手腕 | 三盏金焰表示可用阳火，青焰表示借出，空灯托表示已消耗，最后一盏可用阳火居中，手记显示确切数量和护符状态 |

## 沈照的手与道袍

正式镇通过 `pcvr.gd.create_hand` 覆盖独立样板的手套工厂。握把控制后三指和拇指，扳机控制食指。握铃与执笔各有独立指节角度、拇指对掌旋转和轴线。持物期间锁定握姿，手柄仍驱动手腕，铃舌单独摆动。袖口随腕部，袖管末端根据头部位置估算上臂位置。失去追踪时手和法器一起隐藏。

[主镇实拍](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/shen-palms-v02) · [从沈照近景模型重建](../../characters/README.md#pcvr-手部)

## 沈照的法器

开启生存玩法后，在室外站稳，把左手抬到胸前，短暂停稳后快速往返挥腕一次即可摇铃，也可按右 A。随身铃冷却两秒，夜间连摇可能引来余影。右 B 展开符纸并暂停，转头不移动符纸，右握可拖动。右 A 切换避影、镇魂和封门。笔尖先离纸约三厘米，再直接触碰朱点，按数字一笔描完，抬笔验符。够不到时可用右握拖近符纸，或用白点瞄准朱点、按住右扳机描画。左 X 确认施符，右 B 或左 Y 取消。白天练笔、未完成、取消或施符条件不足不消耗阳火。桥头剧情铃继续用右扳机。

[模拟 XR 主镇实拍](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/xr-touch-v02) · [道士能力与施符条件](../../../../docs/design/taoist-abilities-v1.md)

## 独立样板

打开 `addons/xr_system/demo/lab.tscn` 按 F6。模拟下按住 G 抓取红色方块，松开观察落地，重启样板复位。键盘 G 只用于样板。真机使用右手握把。

```sh
godot --path . --rendering-method mobile --rendering-driver vulkan --xr-mode on res://addons/xr_system/demo/lab.tscn -- --pcvr
```

## 工程边界

- 迁移时同时复制 `addons/godot-xr-tools`、`addons/xr_system` 和动作表。在编辑器启用 Godot XR Tools，核对自动加载 XRToolsUserSettings、XRToolsRumbleManager 与本工程 project.godot 一致。两项服务也随桌面启动。正式镇入口、角色与剧情不属于样板依赖。
- `providers.gd` 接收 XRToolsMovementDirect 和 XRToolsMovementTurn 输出，不运行第二套物理身体。短移复用 XRToolsFunctionTeleport 并沿途检查 0.45～3.8 米路径。自定义 tracker 输入只在运行时注入。升级上游须复测手动驱动的弧线物理回调及目标节点、`grab.gd` 调用的 `_pick_up_object` 和手套腕部偏移。
- `panel.gd` 使用 XRToolsFunctionPointer 与第 29 层专用碰撞。迁移前检查层冲突。screen.tscn 改自上游 objects/viewport_2d_in_3d.tscn，沿用原脚本和 MIT 许可，移除未绑定的初始视口纹理。

`rig.gd` 管理头显、双手和会话，`comfort.gd` 检查连续地面与胶囊扫掠，`hand.gd` 提供腕部提示、授权线索副本与射线。动作表在工程根目录 `openxr_action_map.tres`。正式镇适配器为 `scripts/runtime/pcvr.gd`，复用玩家身体、候选目标、剧情裁决、阳火、音频与时钟。换房时头显随玩家移动一次。空间手记由原 HUD 渲染到透明子视口。其他项目复用时需带上动作表并另接宿主逻辑。

## 验证

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/story/xr_tools.gd
godot --headless --script tests/story/xr_inputs.gd
godot --headless --script tests/story/xr_comfort.gd
godot --headless --fixed-fps 60 --script tests/story/view_modes.gd
godot --headless --fixed-fps 60 --script tests/story/xr_boot.gd -- --pcvr
godot --headless --fixed-fps 60 --script tests/story/xr_boot.gd -- --xr-sim
godot --headless --script tests/story/xr_palms.gd
godot --headless --fixed-fps 60 --script tests/story/xr_ritual.gd -- --xr-sim
godot --headless --fixed-fps 60 --script tests/runtime/story_walk.gd -- --xr-sim
godot --headless --fixed-fps 60 --script tools/art_validation/town/fourth_room_walk.gd -- --first-person
FIRE_VOICE=1 godot --headless --fixed-fps 60 --script tools/art_validation/town/fourth_room_walk.gd -- --xr-sim
godot --headless --fixed-fps 60 --script tests/story/director_studio.gd
bash tests/story_suite.sh
```

## 真机检查清单（待验）

1. 清空活动范围，先坐姿校高。在山口左右转头，核对双眼对齐、跟踪和手柄朝向。检查空间字幕与手记有无重影。
2. 实走牌楼、桥头、客栈、山道、寺院。确认地形、河水、天空与薄雾在双眼正确，检查贴墙、斜坡、楼梯和门槛。分别试短移、转向、校高、摘戴和重连。
3. 听脚步、身后低语和钟声，验证转头后的声源位置。借火时松开、切后台和断开手柄均应取消。核对房间进出、握持方向、振动与左腕提示。
4. 实机记录运行时、显卡、分辨率、刷新率、CPU 与 GPU 帧时间及重投影比例。72 / 80 / 90 Hz 帧预算分别为 13.89 / 12.50 / 11.11 ms。项目自定义浮点设置 `guideng/xr/render_scale` 默认 0.9，范围 0.65 至 1。更改后重启。软件单目截图不能作为双眼性能证据。
