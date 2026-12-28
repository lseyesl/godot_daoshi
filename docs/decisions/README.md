# 已采用与未采用的设计

[入口](../README.md) · [执行规范](../standards/README.md) · [问题清单](../validation/audit.md)

采用表示在指定范围内作为开发依据，不表示所有测试已过。候选表示仍需评审与接入。放弃只约束当时否决的具体路线。历史样板可保留复现。以后改变结论时写明范围、原因、证据和取代关系。

|对象|状态与范围|判断依据和后续边界|
|---|---|---|
|正式人物|采用，沈照、四位主线亡魂与六位市井亡魂|[角色配置](../../prototypes/gui_deng_town/characters/README.md)与[六人说明](../../art/characters/townsfolk/README.md)。正式资产路径见审查。保留程序化表情、角色插件和行为插件的既有分工|
|亡魂日程|采用，正式主镇六人|白天只留物证，暮鼓后按线索渐显，夜间重演执念，晨钟前返家。与主线送别条件分离|
|全天常驻的普通居民作息|放弃用于这六位亡魂|与昼夜设定冲突。历史演示不能用作战役默认行为。通用行为插件仍可支持其他时间表|
|树木|采用，主镇指定四树|[实装说明](../../prototypes/gui_deng_town/scripts/world/masters/README.md)。中模半写实半国画，保留分级、预烘焙与风动。枯树和远林另有策略|
|概念图单树重制|候选，主镇 `--tree-studies`|仅山口松、桥柳、戏台银杏与旧街老槐各一棵。[样板复拍及回归](../../prototypes/gui_deng_town/scripts/world/masters/README.md#概念图单树候选)。保留默认树位、默认模型与原有河桥|
|河桥整套 Stylized 换肤|放弃推广，保留[对照样板](../../prototypes/gui_deng_town/scripts/bridge_study/README.md)|项目负责人对比后明确选择原版。保留原桥、原水陆及建筑表现，不把该结论扩大到所有手绘材质|
|路边屏风墙遮视线|放弃作为通用街道布置|按项目负责人反馈，用房屋、依墙柴货棚和生活杂物组织视线。室内屏风及剧情机关不在此限|
|手绘中模与笔触|局部采用，整体换肤仍属实验|[中模提案](../art/stylized-mid-poly.md)与 art_style 需查调用点。室内已有局部引用，禁止据样板批量改原镇|
|十一人 v07|候选，未替换正式人物|[精修记录](../../scripts/blender/second/likeness.md)及[新旧同机位](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/live-vs-v07)。v01、v02、v03、v05 为迭代资料。剪影贴合率衡量参考图相似度，不能证明动作、表情和性能合格|
|非人物重建 v02|[14 包的正式场景接入](../../scripts/blender/environment/live.md)，可动部件保留分件和原交互|可编辑建筑保留场景层级和碰撞。门窗、船、竹林、动物等从运行时生成，外部展示包不直接整包实例化|
|非人物重建 v01|采用[七件街巷器物及室内器物的优化派生版](../../scripts/blender/environment/props.md)，其余仍为候选|[复建说明](../../scripts/blender/environment/README.md)。逐项核对原场景、挂点、碰撞和通行，再决定替换范围|
|所有人物统一四级 LOD、固定三角面上限|候选优化建议|先测目标设备与主镇同屏成本。树木分级规则不能直接套用到人物|
