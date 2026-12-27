# 环境材质

`weather.gd` 每个场景持有一组材质。构造时传入线性 RGBA 影响图和世界 XZ 范围（起点 x、z 和宽、深，单位米）。R 控制潮湿，G 控制长苔倾向，B 表示墙脚或沟边接触，A 表示室外暴露。地图数据和烘焙在游戏侧 `scripts/inn_influence.gd`。模式 8 显示世界空间几何法线，不含贴图凹凸。UV2.x 保留给本次构建的构件编号，烘焙光照前须迁移此字段。

贴图来自 Poly Haven 的 [Rough Wood](https://polyhaven.com/a/rough_wood) 和 [Mossy Stone Wall](https://polyhaven.com/a/mossy_stone_wall)，CC0，1K JPG，包含底色、OpenGL 法线及粗糙度。

木材、苔石、灰泥和铺石共用 `res://addons/material_library/textures/` 下的贴图和导入设置。迁移组件时需同时保留材质库中的对应贴图。
