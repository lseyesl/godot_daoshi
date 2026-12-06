# 《归灯镇》序章 · 小镇模块原型

用 Godot 4.7.2 导入这个目录的 project.godot，按 F6 运行已打开的场景，或按 F5 运行项目。首次导入需要处理沈照的 GLB 贴图。

- 键鼠可用 WASD 移动，按住 Shift 跑，Space 跳，鼠标控制右肩镜头，E 调查和挂灯，R 重置，Esc 释放鼠标。
- 手柄可用左摇杆移动，右摇杆控制镜头。按住 LB 跑，A 跳，X 调查和挂灯，View 重置。PlayStation 手柄对应 L1、×、□、Share 或 Create。游戏按最近使用的设备切换按键提示，手柄提示使用 Xbox 键名。
- 从主街进入客栈取账簿，沿客栈南侧窄巷进后院，在杂物棚找到字条和旧灯笼，再到桥头挂灯。也可从客栈后门进后院、越过石桥探路。
- 可在 scenes/town.tscn 调整整镇布局，在 scenes/parts 中按文件名选择独立模块并放入场景。对路、墙和梁柱等主体优先使用 0.25 m 网格吸附。建筑标准为 3 m 开间、1.5 m 半开间、3 m 楼层。每块墙的 +X 沿跨度由左到右，+Y 向上，+Z 朝外。临街民居、铺面和客栈都引用该模块库。
- 仅在替换整套 Blender 导出时，使用随包提供的 town-kit.glb、town-recipe.json 和 scripts/assemble.gd 执行下方命令重建 parts 和 town 场景。通过 Godot 编辑器改过的生成场景应另存。

东岸新增茶铺、粮仓、望河亭和集市门。建筑可从 scenes/buildings 独立拖入场景，组成它们的梁柱、墙件和屋顶仍可在 scenes/parts 内单独使用。新增的河柳、黑松、银杏、枯槐和街巷道具也放在 parts 中。整条东岸的摆放保存在 scenes/east_bank.tscn，主场景已经加载。

```sh
godot --headless --path . --script scripts/assemble.gd
godot --headless --path . --script scripts/assemble_east_bank.gd
```

本版包含可进入的客栈首层和后院。客栈二层、街边民居和铺面以外观为主，桥头流程止于挂灯。实现了首批模块和部分外观变化，材质为低模色块与几何细节。后续可补完整受潮贴图、专用破损件、亡魂和完整超度演出。

沈照的人体基于 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。

## 东岸山径与破败寺院

从原石桥过河，沿东岸走到「旧寺山径」路牌后转向镇外。小径穿过竹林，跨过溪桥，再沿折线升高至约 4.8 米的石砌台地。扩建寺院位于台地上，保留前院、中院、东西偏院和藏经院，原镇的出生点和桥头流程沿用同一主场景。

山径两侧分布阔叶树、松树、溪边枯树和成组山石。低处用蕨草、野花和溪岸芦草覆盖。大树主干与大山石带有碰撞，花草沿路缘分布。

出东岸后，环境光逐步压低，冷雾在溪谷最浓。溪桥和寺门的灯笼提供暖色路标，流水与林风是随位置变化的环境声。

`scenes/temple_hillside.tscn` 组装地形、桥、溪流与寺院，可独立编辑。山径 GLB 由仓库根目录下的 Blender 脚本生成。

```sh
blender -b --python-exit-code 1 --python scripts/blender/build_temple_hillside.py -- \
  prototypes/gui_deng_town/assets /tmp/temple-hillside.blend
```

## 归灯镇河街夜景

全镇采用低照度冷色夜景，河道保留低雾，客栈和渡口用不同强度的暖灯定位。新增更楼、可进入的纸扎铺、渡口候船棚和两栋封门民居。新建筑单独保存在 `scenes/buildings/`，可用 `scripts/assemble_night_quarter.gd` 重建。

## 小镇与旧寺的鬼影

- 纸偶残影在纸扎铺工作台旁显形，从背巷站在铺门口往里看。
- 河灯游魂沿旧渡口旁的河面漂走，靠近候船棚时向水面看。
- 守殿亡魂经过旧寺西侧残碑院，进院后沿石廊方向看。

鬼影在玩家靠近、进入第三人称视野且没有墙体遮挡时显形。一轮中每处出现一次，重开后可以再次遇见。桥头的原掌柜和挂灯流程照常使用。

四魂造型使用烟熏纸、旧漆、炭黑布和褪色朱砂。纸偶用翼冠、红面印和破纸袖，河灯用破莲座、竹骨和青玉火，守殿人用漆面具、炭黑袍和朱砂长披带，掌柜用账簿、破围裙和暖色手灯。守殿人和掌柜保留完整身体网格及原绑定，头饰、衣片和随身道具分别绑定到对应骨骼。

鬼影摆放与停留时间集中在 `scenes/town_apparitions.tscn`。可用仓库根目录下的 `scripts/blender/build_town_apparitions.py`、原掌柜 GLB、Godot 资源目录和目标 Blender 文件路径重新生成素材。可在末尾加上 `art/characters/spirits_redesign/jiangnan-spirits-concept.png`，把设定图打包进 Blender 文件。
