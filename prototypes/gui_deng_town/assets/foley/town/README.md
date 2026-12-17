# 归灯镇 · 探索声景

八段原创程序合成音效。使用滤波噪声、衰减振荡、变频和短延时制作，无外部采样。游戏内使用单声道 24 kHz、16 位 PCM，经三维声源定位。

[山口实机混音](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/exploration-audio-v1/opening.mp3) · [八段干声串听](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/exploration-audio-v1/sounds.mp3)

山口片段来自 Godot 4.7.2 无界面运行《住一宿》时的 Master 总线，静止约四秒，试听整体增益 16 dB。干声未应用距离衰减，请调低音量后播放。串听顺序如下。

|文件|用途|
|---|---|
|bamboo|竹林枝节碰撞|
|pages|山口信纸、远处回声、客栈翻账、后院字条|
|drop|客栈缺角伞落水，按伞架动画落点间歇播放|
|drawer|《红线》药铺抽屉，只在首次调查前出现|
|hull|渡口木船轻碰与拍水|
|eave|旧寺檐铃，与报时钟声分开|
|leaffall|老槐树的纸条与干叶|
|shutter|夜间或较强降雨时，附近未支开的窗扇|

## 体验路径

- 主镇或《住一宿》沿石灯下山，听第一声翻纸和远处重复声。进入镇口后可自行选择先去老槐、纸铺或客栈。首轮与回门后用不同开场文字。
- 《住一宿》用 J 或手柄 Y 翻阅来信。先送伞再靠近尚未调查的账簿，或先送掌柜再到檐下听滴水。读过练字纸时优先提示缺角。两条调查线继续共用原有状态。
- 《红线》独立入口从药铺开始。抽屉调查后把空间留给织机，不串入客栈线索。

游戏层 scripts/runtime/discovery_audio.gd 管理一个位置声源。各入口通过 discovery_offers 和 discovery_reserved 提供地点与演出时机。首次字幕 3.2 秒，线索之间至少留 4.2 秒，纯环境声后留 7 秒。同一声源另有独立间隔。剧情演出打断时清理低优先级字幕，归门和成功读档清空临时提示记录。没有新增任务条件、存档字段或地图节点文件。

回归使用 tests/story_suite.sh、tests/story/discovery_audio.gd、tests/story/umbrella.gd、tests/story/umbrella_walk.gd 和 tests/red_walk.gd 的默认、early、reverse 三条路线。自动化验证触发与状态，不能替代耳机定位和初见玩家体验。
