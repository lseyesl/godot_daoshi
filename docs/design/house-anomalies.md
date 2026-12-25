# 归灯镇 · 夜间住户异常

进入主镇或《住一宿》，夜间沿支路走进普通住户。这些事件没有任务标记，不需要按键确认，错过不影响任何结局。《红线》保留自身演出，封门铺不参与。

|事件|发现方式|结束条件|
|---|---|---|
|空屋开饭|在户外停留超过 8 秒，走到未进过的 11、13、19、26、33 或 40 号屋门前约 4～8 米，门还关着|靠近至 2.4 米、开门或进入室内，碗筷声突然中止|
|窗扇自合|屋内支起窗扇，离开门口约 3 米|使用原窗扇动画，仅同步该户已有记录的 vented 字段|
|回头一眼|探过的房子留着门，走开几步，让门口落到镜头后方，再回头|人影最多停留 5 秒。视线抵达后约半秒消散，过近、关门、天亮或剧情打断会提前消失|
|挂轴朱印|先看见书案背后的空白挂轴，掩门离开约 5 米，等挂轴离开视野后再回来|本次探索保留朱印，房间卸载后再回来仍可见。归门或成功读档后清除|

每类在同一段探索中最多触发一次，事件之间至少 38 秒。以上为可触发条件，遇到更高优先级演出、其他声源或冷却时可能错过。复用女匠外形，不触发角色任务，不增加碰撞体。读档重置临时事件，已保存的真实窗扇状态照常恢复。新增 supper.wav 由衰减谐波、敲击和滤波噪声合成，无外部录音。

## 复验

从 prototypes/gui_deng_town 运行。专项使用正式 main.tscn 的 11 号屋，单独设置时间、位置、镜头及冷却，以便复现各事件。图形模式隐藏主角和界面，以固定观察机位复拍。对照从上到下为门口人影、窗扇、挂轴。短音频是完整干声，游戏内依距离提前截断。

```sh
godot --headless --fixed-fps 60 --script tests/story/house_anomalies.gd
godot --resolution 768x480 --script tests/story/house_anomalies.gd -- "${TMPDIR:-$PWD}"/house-views
```

[同机位对照](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/house-anomalies-v1/compare.jpg) · [碗筷声](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/house-anomalies-v1/supper.mp3)

## 离屋后的物件变化

四户静默陈设全天有效，独立于上面的夜间声画事件。进镇后在屋内停留至少 1.2 秒，离开所有住宅，到门外至少 3.5 米。等整间屋子的陈设区域转到镜头后方或室内已卸载，再回去看。站在门口来回跨步、盯着敞开的门或只从街上经过，都不会在眼前切换。导演拍摄、《红线》独立场景、活动调查和第四间客房保留演出期间不推进变化。

|地块|首访|第一轮回访|归门后再走一遍|
|---|---|---|---|
|32 戏班|衣柜半开|格口垂下浅色袖口|袖外多一条暗红长带|
|35 渔户|一人饭菜|对面添空碗与筷子|新碗盛了饭|
|36 育儿人家|床沿空着|多一双朝里的布鞋|旁边多了一双朝外的鞋|
|41 染户|晾衣架右端打结|布结挪到左端|左端垂带变长|

每轮每户只提交一次。归门后首次进入仍恢复原貌，第二轮起采用加强版，不无限累加。待触发的访问只存在运行时，已提交的地块存于 run.departure_traces，旧存档默认空字典。重新加载住宅和读档时从记录还原。独立装饰网格随房间释放，不创建碰撞、光源、交互和剧情标志。未更改原始调查、轮回记忆和生存代价。

在工程目录执行。第一条按固定玩家位置和时间复现两轮，第二条在 35 号用控制器移动并沿斜巷折返。图形模式在正式主镇 14 时隐藏角色与界面，按首访、回访、下一轮回访保存 12 张同机位实拍。

```sh
godot --headless --fixed-fps 60 --script tests/story/departure_traces.gd
godot --headless --fixed-fps 60 --script tests/story/departure_walk.gd
godot --disable-render-loop --audio-driver Dummy --resolution 896x560 --fixed-fps 60 --script tests/story/departure_traces.gd -- "${TMPDIR:-$PWD}"/house-returns
```
