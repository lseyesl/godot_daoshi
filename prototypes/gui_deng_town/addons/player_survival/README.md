# Player Survival System 1.0 · 三盏阳火

Godot 4.7.2 GDScript 规则模块，无 Autoload、编辑器扩展、场景、模型或声音依赖。复制本目录后用 `preload("res://addons/player_survival/fires.gd").new()` 创建实例。每个角色一份，由宿主物理帧推进。默认三盏火和一张符。

## 在归灯镇体验

F5 进入正式镇，F1 或 Start 查看手记。白天照常探索。夜间从客栈沿槐树巷折返牌楼，等到上方出现回应提示。可全程忽略。按键提示会跟随键鼠和手柄切换。

| 操作 | 键盘 | 手柄 |
|---|---|---|
| 回应（仅夜间有提示时） | 按住 F 两秒 | 按住 Y 两秒 |
| 燃符复火（有损失时） | G | 十字键上 |
| 客栈柜台香炉旁补符复火 | F | Y |
| 查看余火与符 | F1 | Start |

一次按住最多损一火，提前松开可取消。剩两火听见心跳，剩一火出现跟随的余影。零火有六秒宽限，之后连续近身两秒半才会身亡。拉开距离或隔墙可打断接触。客栈室内停留五秒复火，符需靠近柜台上香补回。天亮和完成超度也能恢复阳火与符。死亡清空本轮物品与进度，回到山口，保留以往的剧情选择和最近一次死亡落点。未触禁可正常完成主线。

如需关闭，设项目键 `guideng/survival/enabled=false` 后重进场景。独立章节、导演会话不启用。仅游戏层在 `scripts/runtime/survival.gd` 中定义可回应地点、演员、道具、UI、存档和轮回。

## 复用接口

- `answer(id, down, delta)` 每帧输入当前风险来源、是否仍按住及秒数。失去资格传空字符串，返回 true 才触发一次余焰。切换来源必须松手。宿主须在允许回应前展示警告。
- `danger(active, touching, delta)` 每帧传入追赶资格和有效接触，返回 true 后宿主负责失败流程并立即重置。暂停时不推进。禁用用 enabled。
- `ward()` 消耗一张符。静养调用 `cleanse(false)`，上香或跨日调用 `cleanse()`。保存 `snapshot()`，载入前检查 `Fires.valid(data)`，再调用 `restore(data)`。零火读档重新给予逃生时间。
- 独立测试命令为 `godot --headless --script addons/player_survival/test.gd`。正式镇专项与连续路线见 [需求与验收](../../../../docs/design/player-survival-v1.md)。
