# 归灯镇 · 开发与验收入口

第一次接手先看[项目协作指南](../AGENTS.md)。正式工程为 [Godot 4.7.2 Compatibility](../prototypes/gui_deng_town/project.godot)，F5 打开菜单，F6 只运行当前场景。主镇基础场景、战役、独立章节和样板的启用范围不同。

|我想知道|先看|随后验证|
|---|---|---|
|哪些功能已经有了，改哪里|[组件目录与选用边界](architecture/plugin-catalog.md)|[游戏调用点](../prototypes/gui_deng_town/scripts/README.md)、[示例](../prototypes/gui_deng_town/examples/README.md)|
|AI 如何选择技能、同步软链接|[项目技能](architecture/reuse.md#项目技能)|[上游索引](https://github.com/lseyesl/skills/blob/main/index.md)、`python3 scripts/check_project_docs.py --skills`|
|AI 如何避免重复实现|[复用指南](architecture/reuse.md)|[已采用、候选、放弃的决策](decisions/README.md)|
|画面、人物和建筑要做到什么程度|[执行规范](standards/README.md)|[正式角色台账与问题](validation/audit.md)、[美术复拍](../prototypes/gui_deng_town/tools/art_validation/README.md)|
|如何增删街屋、改街道|[门牌与尺寸规范](standards/streets.md)|[逐户面积与例外](validation/street-scale.csv)、[正式地块](level/terraces-v2/layout.json)|
|操作、VR、性能有什么约束|[交互与设备规范](standards/README.md)|[测试入口](../prototypes/gui_deng_town/tests/README.md)、[头显实测清单](../prototypes/gui_deng_town/addons/xr_system/README.md)|
|现在哪些通过，哪些还不能交付|[合规审查与问题清单](validation/audit.md)|[验收记录](validation/checks.md)|
|剧情为什么这样设计|[游戏设计，含剧透](design/game-design.md)、[剧情运行时](architecture/story-runtime.md)|[场景组织](../prototypes/gui_deng_town/scenes/README.md)|
|声音从哪里来|[声音制作清单](design/audio-comfyui/README.md)|[环境声音](../prototypes/gui_deng_town/addons/ambient_audio/README.md)|

**读法**　设计决策回答是否采用，执行规范回答怎样判断，审查报告记录特定版本的证据。旧方案、概念图、插件样例、下载链接均不能单独证明正式启用。工程行为以调用链为准，发现偏差登记问题，不用当前缺陷反推设计标准。

**维护**　在仓库根执行 `python3 scripts/check_project_docs.py` 检查索引、插件配置和正式模型结构。首次检出若缺 Terrain3D，按[地形安装说明](../prototypes/gui_deng_town/terrain/README.md)安装。缺失仍应在检查中显示。改变功能时更新对应条目和验收证据，历史报告保留版本，后续审查从本页链接最新一轮。
