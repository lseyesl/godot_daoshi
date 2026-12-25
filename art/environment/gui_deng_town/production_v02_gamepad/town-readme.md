# 《归灯镇》序章 · 小镇模块原型

用 Godot 4.7.2 导入这个目录的 project.godot，按 F6 运行已打开的场景，或按 F5 运行项目。首次导入需要处理沈照的 GLB 贴图。

- 键鼠可用 WASD 移动，按住 Shift 跑，Space 跳，鼠标控制右肩镜头，E 调查和挂灯，R 重置，Esc 释放鼠标。
- 手柄可用左摇杆移动，右摇杆控制镜头。按住 LB 跑，A 跳，X 调查和挂灯，View 重置。PlayStation 手柄对应 L1、×、□、Share 或 Create。游戏按最近使用的设备切换按键提示，手柄提示使用 Xbox 键名。
- 从主街进入客栈取账簿，沿客栈南侧窄巷进后院，在杂物棚找到字条和旧灯笼，再到桥头挂灯。也可从客栈后门进后院、越过石桥探路。
- 可在 scenes/town.tscn 调整整镇布局，在 scenes/parts 中按文件名选择独立模块并放入场景。对路、墙和梁柱等主体优先使用 0.25 m 网格吸附。建筑标准为 3 m 开间、1.5 m 半开间、3 m 楼层。每块墙的 +X 沿跨度由左到右，+Y 向上，+Z 朝外。临街民居、铺面和客栈都引用该模块库。
- 仅在替换整套 Blender 导出时，使用随包提供的 town-kit.glb、town-recipe.json 和 scripts/assemble.gd 执行下方命令重建 parts 和 town 场景。通过 Godot 编辑器改过的生成场景应另存。

```sh
godot --headless --path . --script scripts/assemble.gd
```

本版包含可进入的客栈首层和后院。客栈二层、街边民居和铺面以外观为主，桥头流程止于挂灯。实现了首批模块和部分外观变化，材质为低模色块与几何细节。后续可补完整受潮贴图、专用破损件、亡魂和完整超度演出。

沈照的人体基于 Blender Studio 与社区的 [Human Base Meshes](https://www.blender.org/download/demo-files/#assets)，CC0。双手基于 Snow Rig (CC) Blender Foundation | studio.blender.org，[Snow v4](https://studio.blender.org/characters/snow/v4/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。
