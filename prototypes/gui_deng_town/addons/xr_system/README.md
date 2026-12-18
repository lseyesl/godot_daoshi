# XR System 1.0 · 归灯镇

使用 Godot 4.7.2 内置 OpenXR。先在工程目录完成一次资源导入。默认桌面渲染器仍为 Compatibility，无需安装 XR Tools 或启用编辑器插件。

## 启动

在 `prototypes/gui_deng_town` 运行。默认 F5 进第三人称，V 或按下右摇杆切到第一人称，再按恢复。WASD 行走，鼠标环顾，E 调查，F1 手记。第一人称隐藏自身角色，保留碰撞、交互高度和音效。F6 独立单元和导演拍摄沿用各自镜头。

```sh
godot --path . -- --first-person
godot --path . -- --xr-sim
godot --path . --rendering-method mobile --rendering-driver vulkan --xr-mode on -- --pcvr
```

- Windows 可双击工程目录的 `pcvr.cmd`。将 godot 加入 PATH，或将环境变量 GODOT 设为 Godot 可执行文件完整路径。先连接头显与两个控制器，将 SteamVR 或 Meta Quest Link 设为当前 OpenXR 运行时，确认设备待机正常。
- PCVR 使用单独启动参数，毋须更改项目全局设置。进入场景后若无法初始化 OpenXR，回退桌面第一人称并显示提示。若驱动在启动引擎前就失败，请直接运行第一条命令。已进入 XR 后失焦会释放操作，恢复跟踪后松开各键和摇杆再继续。
- 模拟入口是单目桌面调试，鼠标和键盘控制，F1 打开空间手记。手的位置固定在视野下方，提示采用 VR 键位。没有头显时，可用下方脚本验证控制器操作。
- 从桌面进入头显需要重启。第一版只覆盖正式归灯镇自由探索。未支持独立一体机、手指追踪或任意刚体抓取。

## 控制器

| 操作 | 作用 |
|---|---|
| 左摇杆 | 按头部水平朝向移动 |
| 右摇杆左右 | 每次转 30°，回中后可再次转动 |
| 右摇杆前推 | 用右手指向地面，出现青环后松开短移，侧拨取消。无环时不移动 |
| 按下右摇杆 | 保持正常坐姿或站姿，重新校准眼高和水平中心 |
| 右扳机 | 使用当前调查提示，开门、挂灯、摇铃、拾取或操作寺院机关 |
| 右握把 | 指向可调查的账簿、旧灯笼或字条，射线转青后握取。松手撤去手中展示，已取得线索仍保留 |
| 右 A / B | 桥头转灯朝山路或桥面 |
| 左扳机 | 长按回应，松开取消。香炉旁按下上香 |
| 左握把 | 燃护身符 |
| 左 X / Y | 收回阳火 / 开关手记。Index 左手对应 A / B |
| 左手腕 | 亮点数表示剩余阳火，手记显示确切数量和护符状态 |

## 工程边界

`rig.gd` 管理头显、双手和会话，`comfort.gd` 检查连续地面与胶囊扫掠，`hand.gd` 提供双手与射线。动作表在工程根目录 `openxr_action_map.tres`。正式镇适配器为 `scripts/runtime/pcvr.gd`，复用玩家身体、候选目标、剧情裁决、阳火、音频与时钟。换房时头显随玩家移动一次。空间手记由原 HUD 渲染到透明子视口。其他项目复用时需带上动作表并另接宿主逻辑。

## 验证

```sh
godot --headless --import
godot --headless --script tests/story/xr_inputs.gd
godot --headless --script tests/story/xr_comfort.gd
godot --headless --fixed-fps 60 --script tests/story/view_modes.gd
godot --headless --fixed-fps 60 --script tests/story/xr_boot.gd -- --pcvr
godot --headless --fixed-fps 60 --script tests/story/xr_boot.gd -- --xr-sim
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
