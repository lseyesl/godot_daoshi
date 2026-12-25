# Audio Horror System 1.0 · 恐怖声景

Godot 4.7.2 运行时模块，无编辑器注册、Autoload、项目场景依赖或永久总线。单独安装时复制整个 addons/audio_horror 目录，等待导入。一个本地监听者创建一个实例，加入树后调用，移除时直接销毁节点。音频会自动导入，导出工程能跟踪 preload。采样与合成清单见 [sources](sounds/sources.md)。

## 接入

以下为宿主 Node3D 的最小示例，camera 应指定本地有效 Camera3D。用游戏事件调用 once()。使用 BANK 中的音源键作为冷却键，示例使用内置的 snap 和 bare。

```gdscript
extends Node3D
@export var camera:Camera3D
var sound=preload("res://addons/audio_horror/soundscape.gd").new()
func _ready():
    add_child(sound)
func once():
    var f=-camera.global_basis.z
    var behind=camera.global_position-f*3.0
    sound.offer("snap",behind,behind+camera.global_basis.x,f,-8.,1.45,true,1.,"bare")
func _physics_process(dt):
    sound.advance(dt,camera.global_position,-camera.global_basis.z,"street",false)
```

- offer 参数依次为库键、世界起止点、镜头前向、分贝、静默准备秒数、是否可回头打断、播放倍率、后续库键。单声源，不排队。后续段从前段终点开始。sounded(id, point) 在启动播放时发出。
- advance 的区域可选 street、bank、house、hall，末两项是剧情让位布尔值与射线忽略 RID 数组。默认碰撞层 1，每秒最多约十次检查。遮挡时低通约 1150 Hz 并额外衰减 9 dB。各实例总线独立，混响只处理本模块的声音。无绕射、逐墙材质估计或耳机 HRTF。
- 声音发出后全局间隔 12 秒，同键 64 秒。预静阶段被打断只退避 2 秒。回头且视线无遮挡时约 0.2 秒退去。hush 输出 0 到 1，宿主对每帧更新后的虫鸣与叶声基准应用，禁止反复累减。切档或换轮调用 reset()。不改变存档、视角和输入。

## 正式归灯镇

scripts/runtime/town_horror_audio.gd 选择区域、朝向、动静、天气和轮回变奏。项目设置 guideng/audio_horror/enabled 默认为 true，设 false 后重进可关闭。只用于 F5 正式镇，剧情、四响、鬼魂短演出及《多一步》优先。独立章节和导演保留原混音。屋内有移动的楼上脚步、门扣和墙响。街巷入夜静走或跑过三米后停步，若没有线索抢占，有机会听见先折枝再落脚。低火优先近身异息，零火让位逃生。井口以实景节点定位。床下摩擦 under 仅在有床位的住宅演出中使用。雷声要求天空已产生闪电，不强制开启雷暴。远处乐句只在后续轮回的深夜街巷候选。气语、动物与乐句均是合成示意，无人声台词。

## 复测和实机录音

从项目目录执行。录音使用正常速度，不能传 --fixed-fps。命令设置起点及 21 时，low 在测试脚本内将阳火调至一盏，其他提示和声景由主镇运行时产生。未直接调用音效播放。before 关闭新模块，street 保持朝向，turn 在第 290 物理帧转身。不同进程混音线程与随机环境事件可能略有差异。

```bash
godot --headless --import
godot --headless --script tests/environment/audio_horror.gd
godot --headless --fixed-fps 60 --script tests/environment/town_horror_audio.gd
mkdir -p "${TMPDIR:-$PWD}"/ahrec
for mode in before street turn inn bank temple low; do
  godot --headless --max-fps 60 --script tools/audio/record_town.gd -- "$mode" "${TMPDIR:-$PWD}"/ahrec
done
python tools/audio/preview.py "${TMPDIR:-$PWD}"/ahrec "${TMPDIR:-$PWD}"/ah-del
```

Python 工具使用 NumPy、SciPy 和 FFmpeg，游戏运行不依赖它们。试听复制 Master 双声道，FLAC 保持原始电平，MP3 只做等增益、片段边缘淡化及间隔。完整对照以实录日志为准。

[街巷对照](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/audio-horror-v1/compare.mp3) · [五段试听](https://huggingface.co/buckets/lseyesl/mv_assets/resolve/godot_daoshi/audio-horror-v1/tour.mp3)

## 住宅演出专用声道占用

Horror Event System 1.1 由主镇统一授权，使用 perform(id, at, to, db, rate) 顺序替换同一空间声源。演出期间保留遮挡、混响、监听器位置和逐帧 priority 中断，允许连续落脚绕过单键冷却。其他环境声音仍使用 offer。不要把剧情对白或生存反馈接入 perform。
