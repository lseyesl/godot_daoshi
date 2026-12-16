# 东方手绘志怪 · 三个样板复拍

对应[需求](oriental-painted.md)，实拍提交 be31eae。HF 的 godot_daoshi/oriental-painted-v1 中，compare-1 至 3 从上至下是原版、手绘样板、D 概念图。base 和 paint 为 Godot 原始截图，D 为早期概念图。art_style.zip 仅含独立模块，镇子样板使用项目资源。

## 复现

在 prototypes/gui_deng_town 打开 examples/materials/painted.tscn，F6 后按 1、2、3 切换机位，空格还原或再次开启。切换机位时重新实例化以隔离事件进度。样板固定视角，关闭 HUD，正式入口保持原样。

```sh
godot --headless --import
godot --resolution 1280x800 --fixed-fps 60 --audio-driver Dummy examples/materials/painted.tscn -- /tmp/paintout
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
