# Ambient Audio 1.1.0

把 addons/ambient_audio 复制到 Godot 4.7.2 工程，在项目设置启用 Ambient Audio，添加 AmbientMixer，在它下面直接添加 AmbientZone 节点。插件独立运行，音频由使用者指定。配套样板使用项目的 Stable Audio 3 Small SFX 素材，来源见 assets/foley/README.md。

## 配置

- Room 以节点为中心，用 room_size 指定本地尺寸，支持旋转。青色线框为边界，feather 控制内外各自的过渡距离，边界权重为 0.5。重叠房间取最大权重。用 preview_bounds 开关编辑器辅助线。
- Outdoor 是室外背景，所有房间共享 indoor_loss 衰减。Indoor 是所有房间共用的室内底声，多个 Indoor 会叠加。要让某个位置独有的声音具有方向感，使用 Point。
- Point 与 Event 的橙色线框显示 radius。使用单位缩放，单位为米。Point 使用 Godot 3D 距离衰减，unit_size 控制近场大小，最后 22% 半径内再平滑淡出。start_offset 让同一录音的多个点错开播放。
- Event 是随机单次声，进入有效范围才参与。event_seed 决定候选选择、音高和间隔。first_delay 是首个事件最早时间，interval 为全组共用的冷却秒数范围。多个候选可用时避免连续抽到同一处。昼夜分界取 daylight 的 0.5。
- events_enabled 关闭时暂停随机事件的冷却与新触发，不会切断底声和已经播放的音频。用于给剧情对白和关键脚步留出空间。
- 分别填 day_stream 和 night_stream，空槽代表静音。循环声支持 OGG Vorbis、WAV 和 MP3。同一素材填两次会共用一个播放声部。调整 day_db 和 night_db 以控制电平，fade_seconds 是指数平滑时间常数。
- 默认跟随 listener_path 或当前相机。手动模式关闭 automatic，逐帧调用 advance(世界坐标, 白昼权重, 秒数)。0 表示夜，1 表示昼。3D 声源的实际声像仍遵循 Godot 当前相机或 AudioListener3D。运行时更换流、增删区域或修改类型后调用 rebuild()。退出前可调用 stop_all()。

## 样板操作

运行 examples/audio/ambient_audio.tscn。默认循环播放 24 秒，穿过街巷、客栈、河岸并切换昼夜。左右键移动，Enter 切换昼夜，Esc 恢复自动试听。手柄使用方向键、确认和取消键。条形图显示四个声部在 3D 衰减之前的混音增益，不代表实际输出响度。样板提高了环境声增益，主镇留出对白和剧情声的空间。
