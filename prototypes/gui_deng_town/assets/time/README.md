# 晨钟、暮鼓音效来源

当前的晨钟与暮鼓为 Stable Audio 3 Small SFX 生成，任务 ID 为 `signal_morning_bell`、`signal_evening_drum`。下列归属和许可仅适用于旧版录音。

两条源录音的原始页面都标为 [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)。工程所用 WAV 由 Freesound 页面公开提供的高质量 MP3 预览制作，处理包括低频滤波、裁剪、淡入淡出和峰值调整。输出为 48 kHz、16 位单声道，供 Godot 的 3D 音源播放。

| 工程文件 | 录音来源 | 游戏版处理 |
| --- | --- | --- |
| `morning-bell.wav` | tec_studio 的 [temple_bell_002.wav](https://freesound.org/people/tec_studio/sounds/668647/)，在旧金山录下的日本青铜寺钟 | 保留前 10.8 秒的钟声和衰减尾音。 |
| `evening-drum.wav` | ManDaKi 的 [Grand Myanmar Royal Drum](https://freesound.org/people/ManDaKi/sounds/858466/)，在缅甸 Shwe Yaung Taw 佛塔录制的仪式大鼓 | 从原录音约 0.865、8.365、14.950 秒处取三次敲击，剪成约 3.62 秒的报时音效。 |
