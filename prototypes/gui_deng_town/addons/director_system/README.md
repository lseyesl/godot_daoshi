# Director System 1.0 · 导演拍摄

适用于 Godot 4.7.2 Compatibility。归灯镇内打开 `scenes/systems/director.tscn` 按 F6。F5 仍是普通游戏。命令行可运行 `godot scenes/systems/director.tscn`。

## 第一次复拍

1. 「现场」装载山口或单元预设。重置会销毁本次现场，重新实例化，保留剪辑轨。切换地点前请先保存方案，避免错用其他地点的动作。
2. 「环境」直接修改时刻、雨量、雾密度、主光倍率和环境音。调整时刻会锁定钟点。闪电是即时事件。重置清除覆盖。
3. 「演员」读取当前站位，按世界坐标和角度调度。沈照和鬼魂使用定点与角色支持的动画，行走等为原地表演。动物按栖点调度，可用注视、静止、惊散、引路或休息。解除恢复原站位。沈照实际位移请用录制。
4. 按 3 进入第三人称，F9 收起面板，H 切游戏界面。R 开始录制，正常操作沈照，再按 R 停止。每次重录替换动作轨，单次上限五分钟。F9 打开面板，进入「剪辑」。
5. 先取消「按关键帧运镜」，拖动时间轴或填秒数，按 1 自由取景。右键拖动，WASD 平移或前后，Q/E 升降，Shift 加速。调好 FOV 后插入关键帧。在不同秒数重复。勾回运镜，回到起点，播放。相同时间插入会替换，删除按秒数匹配。镜头分段缓入缓出。轨道较短的一方保持末帧。
6. 取消运镜后可按 2 第一人称、3 跟肩、4 固定机位复看。回放期间暂停主镇剧情推进，按「恢复操控」离开回放。要复拍另一机位，请先换方案编号再保存，原编号保存会覆盖。
7. 「剪辑」可保存或打开 `user://director/slot-001.take` 等本地方案。仅打开可信的同版本同角色方案。若使用样片，先按「打开输出目录」，将两份 take 复制到该目录，已有同名文件时改用空闲三位编号。选择相应编号打开。
8. 选 12–60 fps，点击无界面导出。需要可渲染的窗口，分辨率随视口。每次新建一个 shot 目录，保留逐帧 PNG。PATH 中有支持 libx264 的 ffmpeg 时自动合成无声 MP4。编码时窗口可能短暂停顿。长镜头需预留足够磁盘空间。

## 边界与接入

方案保存现场预设、种子、环境覆盖、演员指令、机位、视野、运镜轨、输出帧率及沈照逐采样的根节点、外观、跟肩相机和骨骼姿态。重开方案会重建现场。闪电、已触发的故事事件、其他演员的逐帧表演、粒子和音频不在动作轨中。逐帧导出暂停场景处理，重放主角和镜头，着色器时间仍可变化。适合动作复拍与取景。实时环境声或其他演员连续表演可用 F9、H 后另外录屏。

独立工程只需复制 addons/director_system，启用插件，添加 DirectorStudio 为独立场景根，把 location 指向自有 PackedScene。默认查找首个 Camera3D 并以 3D 根为主体。宿主继承 studio.gd，在 stage_ready 调用父实现后绑定 subject、figure、view、rig、mixer 并 register_actor。环境和事件可实现 director_control、director_event，演员可实现 director_action。需在宿主读写和重启入口识别场景根的 director_session 元数据。归灯镇适配代码位于 scripts/runtime/director_studio.gd。不要挂在正在进行的存档会话里。

独立验证运行 `godot --headless --script addons/director_system/check.gd`。正式工程运行 `godot --headless --fixed-fps 60 --script tests/story/director_studio.gd`。复拍命令见 tools/art_validation/README.md。
