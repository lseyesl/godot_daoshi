# Player Survival System 2.0 · 阳火与借火

## 目标与边界

让鬼借阳火短暂碰触阳世，让玩家自行决定为了一个答案愿意走多远。首轮只接正式镇《第四间客房》。借火、以火换线索先落地，骗火、强夺与其他鬼魂留待单独设计。没有随机扣火、强制追逐、主线门槛或物资奖励。探索、移动、开门、读账、回头永远免费。独立章节不变。

## 分阶段实施与验收

- P0 三盏共用一个总数。自持、借出、熄灭之和为三。两秒主动长按，一次只成交一笔，提前松手或换对象取消。同一对象不得重复收取。旧档缺借据按无外借处理，非法借据拒绝。
- P1 正式游戏左下显示三盏、数量、借出及收回方式。燃烧暖黄，外借青焰，熄灭空盏，末火颤动，手记解释。导演无游戏提示，允许单独调外观。
- P2 沈照黑、灰、白、惨白随自持数渐变，眉须同步，保留原材质层次。只覆盖角色实例，换模重绑，未识别材质不改色。
- P3 F / Y 借，H / 十字键下随时收回全部。借据占用火位，香、符、歇息只补熄灭，不能复制借火。天明、送走掌柜、轮回清账。普通回应沿用原有熄灭与追踪规则。最后一火明确警告。零火保留逃生宽限。
- P4 掌柜借火后胸前返暖，能辨认旧客。临河窗异光诱导，窗后借火开门。收回时撤去借火异象，已解开的门与知识保留，保证退出和自由探索。
- P5 账台与四响 → 桥头借火认人 → 临河窗再借火 → 肆号门、三块同名牌、本人旧账 → 门外模仿自己的声音索火。允许拒绝、收回或出门。保留原桥头追问作为另一途径，最后一句只记一次。经历留在手记，不改任务。普通槐树首次回应给出具体回音。
- P6 验证读档、旧档、非法状态、复火、回门、失败、自然天明、导演和换模，按正常输入实走首夜。检查自由探索和章节回归。截图留存。
- P7 开发与回归后启动独立盲测。不给路线或奖励说明。分别记录看到邀请、拒绝、收回、连续冒险和错过，注明声音、样本和时长限制。

判断标准是玩家能预判代价，主动追问，随时能走。一次盲测不能证明普遍接受度。后续比较明确线索下两火降一火的选择，不能把没有看到邀请计作拒绝。

## 接入与复验

插件 API 见 `prototypes/gui_deng_town/addons/player_survival/README.md`。原存档在 run.survival 追加可选 loans，读取时按旧忆校验来源。普通回应不会登记借据。最后一问由门外或掌柜共用同一笔 promise。室内不追击，零火带到室外才推进宽限。借火特效归还后消失，旧忆解锁的门仍可使用。无新配音，门外使用门响与文字。发色按已有材质逐面渐变，未划分发根 UV。换成其他资产时若没有匹配的独立发材质，保留其原色。

在工程目录运行以下检查。客房两条路线从山口连续移动，先验证取消，再检查客栈不能补借火，门外分支用环境变量切换。去掉 --headless 改用 --disable-render-loop --audio-driver Dummy，并在命令末尾追加 -- "${TMPDIR:-$PWD}"/fire-render 可保存实拍。

```bash
godot --headless --import
for t in fire_loans fire_appearance fire_restore survival fourth_memory fourth_room director_studio; do
  godot --headless --fixed-fps 60 --script tests/story/$t.gd
done
route=tools/art_validation/town/fourth_room_walk.gd
godot --headless --fixed-fps 60 --script "$route"
FIRE_VOICE=1 godot --headless --fixed-fps 60 --script "$route"
godot --disable-render-loop --audio-driver Dummy --script tools/art_validation/town/fire_portrait.gd -- "${TMPDIR:-$PWD}"/fire-portraits
bash tests/story_suite.sh
```
