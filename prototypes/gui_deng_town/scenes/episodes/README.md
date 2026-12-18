# 单元场景

| 既有 F6 入口 | 剧本与演出 |
|---|---|
| [住一宿](../one_night.tscn) | [one_night](../../scripts/episodes/one_night/) |
| [红线](../red_thread.tscn) | [red_thread](../../scripts/episodes/red_thread/) |

[借伞](borrowed_umbrella/)共用住一宿入口，见[互动与敲门时序](../../scripts/episodes/borrowed_umbrella/umbrella.gd)。

两个既有入口只继承主场景并指定剧本脚本。保留路径，供测试和复拍使用。

[第四间客房](fourth_room/guest.tscn)是正式镇中的可选异空间，入口与退路由[房间控制脚本](../../scripts/episodes/fourth_room/room.gd)管理。

## 新增单元

1. 用同一个英文篇名创建 `scenes/episodes/<篇名>/` 与 `scripts/episodes/<篇名>/`。只需住宅调查配置的单元，优先用「单元故事」编辑器维护 [episodes.tres](../../story/episodes.tres)。
2. 独立运行的篇章在 Godot 选择「新建继承场景」，从 [main.tscn](../main.tscn) 继承，保存为篇名目录的 `entry.tscn`。根节点替换为继承 `res://scripts/town.gd` 的单元脚本。用 F6 启动，保持 F5 默认入口。
3. 单元专用的异空间、临时摆设和演出子场景放在篇名目录。共用地图留在 [world](../world/)，共用房间放在 [interiors](../interiors/)。单元通过稳定锚点定位，动态机关标记 `story_dynamic=true`。
4. 在本页登记入口和脚本。新增实走测试，覆盖入口、剧情结算、重试和回返。按[测试索引](../../tests/README.md)复测主线和相邻单元。
