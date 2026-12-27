# 归灯镇石材

以下贴图来自 Poly Haven，按 [CC0](https://polyhaven.com/license) 使用。均为 1K JPG，包含原色、OpenGL 法线、粗糙度。文件名省略了原色的 diff 后缀和分辨率。

- [Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08) 用于镇内街巷和南侧入口，世界坐标每 2.65 米重复。
- [Rock Boulder Dry](https://polyhaven.com/a/rock_boulder_dry) 用于山道的踏步、压沿与平台，每 1.85 米重复。

石板由 steps.gd 生成，踏步采用独立的倒角和缺角。物理行走面仍为连续坡面，以避免镜头逐阶跳动。水瀑的形状和水花为程序生成，未使用照片贴图。

木材、苔石、灰泥和铺石共用 `res://addons/material_library/textures/` 下的贴图和导入设置。迁移组件时需同时保留材质库中的对应贴图。
