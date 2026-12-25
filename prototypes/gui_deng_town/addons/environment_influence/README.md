# Environment Influence 1.1.0

Godot 4.7.2。将 environment_influence 目录复制到 addons 并启用插件，可单独使用。没有对其他插件、贴图或地图的硬依赖。

1. 添加 EnvironmentInfluence，与待采样的建筑、道路、河道并列。原点在地面，extent 是本地 XZ 正方形的边长，resolution 是每边像素数。样例为 32 米、160 像素，每格 20 厘米。保持单位缩放和竖直 Y 轴。
2. 新建使用 surface.gdshader 的 ShaderMaterial，设 albedo_map、tint 和 metres。铺石启用 paved，墙体启用 wall。法线贴图接 grain_map 并设置 relief。将材质加入 materials 且勾选 Local To Scene。网格内部持有的材质还需要让上层 Mesh 资源勾选 Local To Scene。不同影响节点使用独立的材质实例。
3. 添加 InfluencePatch 子节点，选择 DEPRESSION 低洼积水、SPRING 局部水源、SHELTER 遮蔽或 VEGETATION 植被。radius 与 strength 控制半径和强度，可旋转和缩放。多源用最大值合并，遮蔽取最小暴露度。积水用单独的 R8 遮罩，受雨量、湿度与遮挡影响，着色时限制到近地面朝上的面。
4. 建筑 2.2 提供墙脚与室内，路径 2.1 提供有效沟段，河道 1.2 提供两岸。自定义同级节点可实现 environment_shapes(target)，返回字典数组。kind 取 wall、shelter、drain 或 bank，points 为目标局部 XZ 的 PackedVector2Array。除 shelter 闭合多边形，其他均为折线。几何更新后发出 footprint_changed。
5. 散布 2.1 的 growth_field 指向该节点。采样 G 通道控制密度，minimum_growth 限制最小适生度。散布的道路避让依旧生效。普通道具可留空。

## 数据与复测

RGBA8 依次存湿度、植被适生度、接触、室外暴露度。sample_world(world_position) 和 puddle_world(world_position) 返回最近格点，图外为零。材质用线性过滤。view 可查看成片、湿度、适生度、接触、暴露度和积水。Bake 可强制刷新。同一帧内的属性变化合并后在主线程烘焙，完成时发出 baked。适合区块初始化和低频环境变化，避免逐帧修改雨量。

二维影响图无法表达多个楼层共用同一 XZ 位置的不同地表。积水由美术标记低洼区，不计算水流、体积或蒸发。rain 仅调节表面与植被条件，不生成降雨粒子。原镇脚本复用 raster.gd 的线段烘焙算法，保持原有布局和材质。

1.1 为 WeatherSystem 提供天气遮蔽图和实时表面参数。连接后由 set_surface_water 调节积水与湿度，原始 rain 仍控制静态烘焙和苔藓潜力。sample_world 和 puddle_world 会读取实时结果，mask 和 pools 保留静态结果。传入负含水量恢复烘焙值。set_rainfall 控制向上表面的瞬时雨滴。
