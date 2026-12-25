# 东方手绘志怪 · 三个样板复拍

对应[需求](oriental-painted.md)，实拍提交 旧版第87次提交。HF 的 godot_daoshi/oriental-painted-v1 中，compare-1 至 3 从上至下是原版、手绘样板、D 概念图。base 和 paint 为 Godot 原始截图，D 为早期概念图。art_style.zip 仅含独立模块，镇子样板使用项目资源。

## 复现

在 prototypes/gui_deng_town 打开 examples/materials/painted.tscn，F6 后按 1、2、3 切换机位，空格还原或再次开启。切换机位时重新实例化以隔离事件进度。样板固定视角，关闭 HUD，正式入口保持原样。

```sh
godot --headless --import
godot --resolution 1280x800 --fixed-fps 60 --audio-driver Dummy examples/materials/painted.tscn -- "${TMPDIR:-$PWD}"/paintout
```

## 观察与取舍

| 场景 | 原版至样板 | 距离 D 的差距 |
|---|---|---|
| 入口 15 时 | 朱漆柱、瓦面苔斑和粉墙更容易分辨。复拍时统一山路、镇路采样尺度，降低远山雾色亮度 | 原图街口已被建筑遮挡，改拍现有牌楼。树冠和右侧石头仍有明显大平面，路缘交界有宽度和明度变化 |
| 客栈 21 时 | 缩小暖灯范围，湿石板反光引向门口，远桥保留冷色 | 最接近 D 的光色关系。栏杆过于整齐，水面缺少灯影，远景未添加概念图中的月亮 |
| 老槐 21 时 | 压低树根和人物补光，伞影与两处水纹可见，未改动事件脚本 | 树围合批构件仍显方正，红绳在画面上缘，人物衣褶与水纹缺少笔触 |

仅作样板评估。合批几何沿用原色调制，无法逐块辨认所有材质。手绘铺路代替原材质的天气快照，未接入连续干湿变化。下一轮先试材质遮罩、局部水面反光和植被笔触，再评估是否需要改轮廓。

## 验证

Godot 4.7.2 Compatibility，Mesa llvmpipe 软件渲染。入口、客栈、老槐截图帧绘制调用分别为 1492 → 1493、1179 → 1180、1023 → 1024。增加了全屏笔触，采样、局部灯及屏幕复制仍有成本。固定模拟步长不能用来推算实际帧率。未测目标 GPU、长时间移动或全镇覆盖。

独立空工程 art_style 测试通过。项目 tests 下 materials/art_style、materials/painted_samples、material_library、material_library_integration、art_validation、story/umbrella、story/umbrella_walk 均通过。换肤测试依次覆盖 383、723、717 个实例材质槽，返回入口后仍为 383。检查每个槽恢复、相机变换及环境还原。完整剧情套件未重跑。

## 第二轮 · 山石、树木与湿光

沿用上面的复拍命令，另换空目录保存。本轮限定三个样板，保留正式入口设置。F6 后用 1、2、3 选景，空格切换，手绘模式按 W 对照干湿铺地。相机固定，模拟暂停，默认地面水量分别为 0.08、0.89、0.89。手动切换会覆盖水量，再选机位复位。材质支持连续响应水量，本轮没有模拟完整降雨过程。

- 入口复用主镇的 Procedural Trees 3.0 分级管理。保留根部、建筑和石块位置。首拍发现近岩发黄、远山苔色过亮，复拍降低苔色饱和度，加入断续岩层。右岸大石外轮廓仍然直硬。
- 客栈石板按局部明度分配湿光。原桥头灯的反射大多落在栏杆后，在桥梁下临时复用一盏纸灯。River Water 1.4 接收单灯坐标，在波面按视角和坡度近似断续灯影。关掉样板时释放附加灯具并恢复河流参数。没有新增全镇灯位，未做反射遮挡检测。
- 老槐用独立树皮和树冠着色，保留红绳、伞影与水纹。围石仍沿用原合批，衣褶和木栏的形状未改。

HF 目录 godot_daoshi/oriental-painted-v2。overview.jpg 每行左为第一轮手绘、右为本轮，按入口、客栈、老槐排列。编号 study 图片从上到下为第一轮、本轮、D 概念。paving.jpg 左干右湿。lamp.jpg 保留同一灯具，左关右开水面灯影。截图按顺序生成，波纹、树叶和时相可能有微小变化。编号 base 为本轮样板关闭状态，与第一轮手绘图分开保存。

Godot 4.7.2 Compatibility，Mesa llvmpipe，1280×800。本轮样板切换前后，入口、客栈、老槐截图帧的绘制调用分别为 1492 → 1502、1179 → 1196、1023 → 1027。客栈单独开关倒影均为 1196 次，片元计算仍有开销。未测目标显卡帧耗。回归覆盖 story_suite.sh、river_water、materials/art_style、materials/painted_samples、vegetation/town_tree_lod 和 story/umbrella_walk。
