# 《归灯镇》序章音效与授权

当前游戏的环境声和动作声来自 Stable Audio 3 Small SFX。原有文件名用于兼容场景和资源。原配音 `umbrella-farewell.ogg` 保留。见[音频批次、格式和来源](../../../../docs/design/audio-comfyui/README.md)。

## 历史版本的素材与许可

本目录音效取自下列 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 素材。Freesound 使用各素材公开的高质量 MP3 预览进行剪辑，Kenney 使用发行包里的原始 OGG。游戏文件统一为单声道 OGG。短音效做了裁切、淡入淡出、滤波和音量调整，部分叠加了第二声源。环境录音做了首尾交叉淡化。夜虫取样做了高通处理，以削弱原录音的低频风暴背景。

| 游戏文件 | 原始素材 |
| --- | --- |
| `stone-step-*`、`stone-push`、`stone-land` | Fission9 [石面脚步 521590](https://freesound.org/s/521590/)。落地叠加 Kenney 的 `impactSoft_medium_001.ogg`。[Impact Sounds](https://kenney.nl/assets/impact-sounds) |
| `wood-step-*`、`wood-push`、`wood-land` | Fission9 [木板脚步 521589](https://freesound.org/s/521589/)。落地叠加 Kenney 的 `impactWood_medium_001.ogg`。[Impact Sounds](https://kenney.nl/assets/impact-sounds) |
| `earth-step-*`、`earth-push`、`earth-land` | Fission9 [碎石脚步 521588](https://freesound.org/s/521588/)。落地叠加 Kenney 的 `impactSoft_medium_001.ogg`。[Impact Sounds](https://kenney.nl/assets/impact-sounds) |
| `gear` | WasabiWielder [衣料窸窣 334219](https://freesound.org/s/334219/)，叠加 Kenney `beltHandle1.ogg`。[RPG Audio](https://kenney.nl/assets/rpg-audio) |
| `ledger` | Kenney `bookPlace1.ogg` 和 `bookFlip2.ogg`。[RPG Audio](https://kenney.nl/assets/rpg-audio) |
| `letter`、`paper-artisan`、`paper-effigy` | lematt [纸料 725251](https://freesound.org/s/725251/) |
| `lantern`、`hang` | happy_boozer [提灯摆动 411530](https://freesound.org/s/411530/)。挂灯叠加 PinnaclePickle 的[挂扣 565732](https://freesound.org/s/565732/) |
| `blocked`、`reset` | Kenney `click_004.ogg` 和 `select_001.ogg`。[Interface Sounds](https://kenney.nl/assets/interface-sounds) |
| `birds` | BayTsai [阿里山晨鸟 860231](https://freesound.org/s/860231/) |
| `insects` | Defelozedd94 [夜间蟋蟀 522299](https://freesound.org/s/522299/) |
| `river` | Garuda1982 [河流 707576](https://freesound.org/s/707576/) |
| `leaves`、`room` | SamuelGremaud [风与树叶 546527](https://freesound.org/s/546527/)。室内底声用另一段录音压低高频 |
| `creak` | adharca [木材吱响 275471](https://freesound.org/s/275471/) |
| `spirit-in`、`spirit-out` | thepodcastdoctor [幽冥氛围 487543](https://freesound.org/s/487543/)。消退声片段反向播放 |
| `river-light`、`ferry-worker` | Adielees9 [浅水脚步 369580](https://freesound.org/s/369580/) |
| `temple-keeper` | Fission9 [石面脚步 521590](https://freesound.org/s/521590/)，叠加 WasabiWielder [衣料窸窣 334219](https://freesound.org/s/334219/) |
| `innkeeper` | happy_boozer [提灯摆动 411530](https://freesound.org/s/411530/)，叠加 adharca [木材吱响 275471](https://freesound.org/s/275471/) |

晨钟、暮鼓以及旧寺山径原有的溪水和竹风仍由 `assets/time` 和旧寺场景管理。晨钟暮鼓的来源记录见 [assets/time/README.md](../time/README.md)。

《借伞》的“那便好”使用 [eSpeak NG](https://github.com/espeak-ng/espeak-ng) 1.52 的 cmn+f4 普通话合成输出，经滤波与短混响处理，文件为 `umbrella-farewell.ogg`。工程不分发合成器。湿脚步与敲门复用上述浅水和木板音效。
