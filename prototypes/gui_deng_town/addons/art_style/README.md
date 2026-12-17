# Art Style 0.1 · 运行时模块

复制整个目录即可，不用注册编辑器插件。Godot 4.7.2 Compatibility。由调用方持有 style.gd 的实例，先用 bind_library(mesh_instance) 登记 Material Library 的 ml_id，或用 bind(node, surface, id) 显式登记。整实例覆盖或单材质的 MultiMesh 用 -1。每个表面登记一次。

调用 apply_profile("custom", {"wood_aged": material}) 切换，未映射项保持原样。用 restore() 或 apply_profile("low_poly") 撤销，释放管理器前先撤销。覆盖期间不要更换网格。共享资源不写入，不接管场景保存和时钟。动态灯、透明件、角色、特效由调用方排除。

用 preload("res://addons/art_style/painted.gd").palette(true) 创建湿润样板，false 为干燥。paint 下四张 PNG 为本项目使用 OpenAI 图像生成工具制作的手绘样本。按世界主轴投影，镜像平铺，适合静态建筑。斜面转角可能换向，移动物件会产生滑动。wood_tinted 与 paving_tinted 要求有原色数据。对 palette 返回的字典调用 moisture(colors, amount)，可用 0 到 1 连续调整石板湿度。低洼处优先积水，保持材质引用不变。rock_tinted 使用原有岩石顶点色、石层笔触与朝上面的苔色。

gouache.gdshader 是可选 CanvasItem 笔触处理。将材质放在全屏 ColorRect 上，用 strokes 指定明度有变化的浅色笔触贴图，amount 控制混合。独立层放在 HUD 之前，普通游戏场景不自动启用。适合静态样板，实际移动时需另外评估屏幕纹理的稳定性。

用 painted.gd 的 mid_palette() 获取 post、beam、tile、lime、base、slab 六种共享材质。对应立柱、横木、屋瓦、灰墙、原色石面与石板。后两者需要网格顶点色。调用方持有并按角色分配，生成器本身不依赖此目录。

中模材质参数 pigment_scale 为 RGB 各通道乘数，默认 Vector3.ONE。ground_y 是世界空间的地面标高，默认 0。坡地建筑可复制材质后按基座高度分别设置，避免共用材质时互相影响。纹理采用世界轴投影，适用于静态建筑。

mid_poly.gdshader 的 wood_weathering 参数默认 0，仅对 post、beam 起效。可在材质副本上调至 0～1，配合 ground_y 设置露木和底部潮痕。Procedural Building 2.5 可自动传入此参数。
