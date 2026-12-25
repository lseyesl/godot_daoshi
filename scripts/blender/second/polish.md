# 归灯镇人物精修 · 第五版

使用第三版的 GNM、参考图和 TripoSG 分件。按 hanfu.md 的复建步骤设置 RECAST_DIR 为 .local/recast/v05。第四版是内部试姿，交付以第五版为准。

主衣装保留连续肩袖，增加衣摆折边和内衬。下摆按左右腿及屈膝程度分配骨骼权重，每顶点最多四项。裤脚和小腿按高度收放。腰带挂件增加系绳，沈照和绣娘的衣装侧面绕开原图重复的铃铛和线轴。部分侧面仍有纹理拉伸和色差。

每人附正面、抬臂和迈步渲染，沈照另有背面。检查读取 GLB，在前三种姿势外增加左右迈步。arm_contacts 仅检查可见外侧手臂，max_split_gap_m 仅表示重合顶点分离量。领口仍与身体接触。迈步是骨架试姿，未验证实际跑步、道具碰撞和布料自交。Godot 4.8 独立验证，正式角色未替换。

[模型与预览](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v05/models) · [参考图](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v03/refs)
