# 归灯镇 · 阴天与灯影

[六处正午和午夜](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/town-overcast-v1/overview.jpg) · [正午改前和改后](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/town-overcast-v1/before-after-day.jpg) · [午夜改前和改后](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/town-overcast-v1/before-after-night.jpg)

正式场景 `scenes/main.tscn` 沿用原镇建筑、摆放、路线与碰撞。白天增加灰云覆盖、减弱直射和硬阴影，远山融入雾层。午夜收低天空和环境补光，客栈与桥头保留暖色引导，竹林保持青雾，旧寺保留原有火光。市集树下最暗，人物背部与树干对比偏低。

- TownClock 仍控制时间。主镇在 town_atmosphere.gd 设置自己的天空参数，再按原时钟、天气、海拔调用天空插件，保留区域调色。没有替换昼夜事件、任务或存档。
- 九处雾区沿用原位置。主镇显式启用 overcast_finish，墙根苔痕和湿石反光随遮挡、地面朝向和湿度变化。其他场景默认关闭。
- 街屋挂灯更新合批中的对应实例，灯体绕悬点摆动，光源跟随。五盏路线灯独立控制灯纸，客栈剧情触发时灯纸和光源同步降到 6%。固定石灯不摆动。

## 实拍与复核

在 prototypes/gui_deng_town 使用 Godot 4.7.2 Compatibility、Mesa llvmpipe。基线 旧版第109次提交，复拍脚本使用同一份。关闭 HUD，固定天空、雾和灯火采样时刻。对比为无雨条件，雨天与闪电另做逻辑测试。原图为 1280×800 PNG，拼图仅添加标题与缩放。

```sh
godot --resolution 1280x800 --fixed-fps 60 --audio-driver Dummy --script tools/art_validation/environment/town_overcast.gd -- "${TMPDIR:-$PWD}"/town-after
```

before.json、after.json 依次记录相机变换、视场角、小时、雨量、曝光和绘制调用次数。12 对改前改后前五项相同，六组昼夜机位和视场角一致。下表为画面平均亮度代理值（sRGB 8 位通道按 0.2126、0.7152、0.0722 加权），不代表物理照度。雾层使部分白天画面均值上升，夜间六处都下降。

|位置|正午前 → 后|午夜前 → 后|单帧绘制调用增量（两时段相同）|
|---|---:|---:|---:|
|镇口|96.7 → 99.0|70.7 → 36.0|54|
|市集|85.0 → 79.4|60.4 → 23.2|24|
|客栈|76.9 → 79.9|52.0 → 23.5|42|
|桥头|77.1 → 78.0|57.1 → 23.8|30|
|竹林|97.9 → 92.6|66.3 → 53.0|0|
|旧寺|70.8 → 76.9|50.1 → 44.5|0|

路线灯纸独立材质减少了合批机会。以上为截图单帧统计，未测实体显卡帧率。

## 回归

集成过程中 tests/story_suite.sh 的 23 项全部通过，覆盖剧情、真实移动、两轮轮回、钟鼓、天气和山路。最后调整灯纸后另跑 tests 下的 town_atmosphere、day_night、day_night_v2、local_fog、weather_system 五项，均通过。新增检查包含客栈变暗及恢复、挂灯摆动、阴天灯纸和雷暴闪光。
