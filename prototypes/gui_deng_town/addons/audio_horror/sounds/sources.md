# 声音来源

当前音效为 Stable Audio 3 Small SFX 生成。下表记录旧版音源，旧重建工具会覆盖当前文件。

第二列为原工程 assets/foley 下的 CC0 文件基名（.ogg），作者、原始链接和加工记录见[原始许可表](../../../assets/foley/README.md)。第三列是原创合成类型。破折号表示未使用该类来源。所有声部均为重新剪辑或合成，未引入外部曲目、人声或语音模型。动物、哭腔和民俗乐器为风格化音色示意。使用 tools/audio/build_horror.py 从工程根目录重建。

| 键 | CC0 采样 | 合成 |
|---|---|---|
| snap | paper-effigy, wood-step-2 | — |
| bare | earth-step-3, ferry-worker | — |
| drag | earth-step-4, gear, stone-step-3 | — |
| scratch | creak | — |
| latch | creak, hang | — |
| above | wood-step-1, wood-step-2, wood-step-3, wood-step-4 | — |
| under | gear, paper-effigy | — |
| wall | creak, gear, wood-push | — |
| slam | creak, hang, wood-land | — |
| breath | gear | air |
| whisper | letter | voice |
| sob | spirit-in | chant |
| drone | spirit-out | rumble |
| thunder | stone-land | storm |
| tiles | stone-step-2 | — |
| rain_tile | ferry-worker | air |
| rat | earth-step-1 | — |
| cloth | gear, paper-effigy | — |
| wind | leaves | wind |
| well | river-light | — |
| wick | letter | — |
| owl | — | wind |
| dog | gear | animal |
| cat | — | animal |
| block | wood-step-2 | wood |
| coin | hang | metal |
| ash | letter, paper-artisan | air |
| gong | — | metal |
| reed | — | reed |
| chant | — | chant |
| opera | — | chant |
| rhyme | — | wind |
| wedding | — | reed |

室内演出增补。giggle（短促笑声）、shriek（窗外尖叫）、feast（陶碗碰撞和宴席人声）由 Sound 生成独立干声，转换为单声道 32 kHz PCM，空间混响和遮挡由 soundscape.gd 实时处理。无背景配乐。
