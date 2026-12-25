# 回水湖 · 北市外的旧木埠

从北市走到沈氏祠与旧戏台之间的巷口，沿碎石路绕过老树，再从两株柳树间穿过去。先看见一盏灯和水面，走近才看见埠头侧面系了一艘空篷船。走到木埠尽头，视线上只剩湖心石洲和一株枯槐。回头还能看见岸上的灯，方便玩家找到回镇的路。

北河在镇外展开，湖面最宽约 60 米。水位与主河相接，使用原河道反射、天气和涟漪。湖雾、风吹芦苇和随天气变湿的木板接入原来的环境系统。落水沿用当前探索阶段的安全点恢复。可步行区域包括南岸、木埠和浅滩旁的空地，可驾船绕石洲一周，石洲不开放登陆。

## 解缆与行船

沿木埠右边走到篷船旁，看到「解缆上船」后按 E 或手柄 X。松开方向后有一小段滑行距离。先直行越过木埠，再向左绕开孤槐。靠近石洲、木桩或浅滩时船会停下，倒退后再转向。

| 操作 | 键鼠 | 手柄 |
|---|---|---|
| 前进、倒船 | W、S | 左摇杆上下 |
| 左转、右转 | A、D | 左摇杆左右 |
| 环顾 | 鼠标 | 右摇杆 |
| 上船、系缆下船 | E | X |

航行提示以船头为准，显示原泊位的方位和距离。回到木埠东侧，船头、船尾或船身靠近时松开方向，看到「系缆下船」后交互。角色落在近旁的木板上，船自动归回原泊位。要再次出航，请走到系缆处。桌面主镇可按 V 或右摇杆切换第一、第三人称。导演和 PCVR 模式不开放驾驶。

船使用原有交互与移动输入、浅水音效和河面涟漪。按湖岸曲线、木埠范围和石洲轮廓检测船舷，限制在湖区。单船固定吃水，不模拟浮力。船上角色保持站姿，摇橹由桨模型表现。读档或回门会把船系回原处，船位不写入存档。

## 后续单元预留位置

正式主场景运行时在 `Valley/NorthLake` 下创建四个 Marker3D。后续剧情按节点名取位置。下表坐标为米，按 X、Y、Z 排列。

| 节点 | 位置 | 适合的用途 |
|---|---|---|
| ReedCove | −7, −0.08, −58 | 岸边近距离调查，能侧看船舷 |
| Mooring | −11.9, 0.04, −66 | 船缆附近的道具或水声 |
| Landing | −13, 0.04, −70 | 木埠尽头的回望、倾听位置 |
| LoneTree | −5, 0.25, −85 | 远处轮廓或声源的空间参照 |

本轮没有新增剧情触发器。进入和离开均不会新建任务、消耗阳火或推进轮回。后续若增加事件，保留岸上旁观、主动靠近和随时离开三种选择。

## 维护与复测

在 `prototypes/gui_deng_town` 下运行。湖盆在 `terrain/north_lake.gd`，驾驶在 `scripts/world/lake_boat.gd`，木埠、石径、船和岸边植被在 `scripts/world/north_lake.gd`。地形只在主镇运行时更新高度和碰撞，不需要覆盖保存 Terrain3D 区块。下列命令分别验证主地形、备用地形和拍摄固定机位。

```sh
godot --headless --fixed-fps 60 --script tests/terrain/north_lake.gd
godot --headless --fixed-fps 60 --script tests/terrain/north_lake.gd -- fallback
godot --disable-render-loop --audio-driver Dummy --resolution 1088x612 --fixed-fps 60 --script tools/art_validation/town/lake.gd -- "${TMPDIR:-$PWD}"/north-lake
```


驾驶专项测试按真实输入动作绕岛，含正向、倒船靠岸和再次登船。带图形的命令需先创建输出目录。

```sh
godot --headless --fixed-fps 60 --script tests/terrain/lake_boat.gd -- loop
godot --headless --fixed-fps 60 --script tests/terrain/lake_boat.gd -- one_night fallback
godot --headless --fixed-fps 60 --script tests/terrain/lake_boat.gd -- red_thread
mkdir -p "${TMPDIR:-$PWD}"/lake-boat
godot --disable-render-loop --audio-driver Dummy --resolution 1088x612 --fixed-fps 60 --script tests/terrain/lake_boat.gd -- "${TMPDIR:-$PWD}"/lake-boat loop
```
