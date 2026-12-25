# ProceduralRoof 2.2.0

复制本目录到 Godot 4.7.2 工程的 addons，启用 Procedural Roof，添加 ProceduralRoof。原点在屋顶基准面中心，屋脊沿 X。作为 ProceduralBuilding 的直接子节点时可开启 auto_fit，同步 span、depth、本地位置、seed_value 和 damage。独立使用时保留手工尺寸和位置。关闭自动适配后沿用上次尺寸。

|Form|形制|轮廓|
|---|---|---|
|OVERHANG|悬山|双坡出山，默认形式|
|FLUSH|硬山|收窄山面出挑，取消起翘|
|HIP_GABLE|歇山|上部山面与下部四坡|
|HIP|庑殿|四坡及短正脊|
|PYRAMID|攒尖|四坡汇聚到顶饰，适合方形平面|

overhang 控制出檐，rise 控制脊高，sweep 调整坡面，upturn 控制檐角起翘。close_gables 可封闭山面。瓦片、瓦当、脊条和简化斗拱使用 MultiMesh。tiles 和 wood 可覆盖瓦面和檐木材质。damage 以 seed_value 为种子去除部分瓦片，保留下层屋面。当前为低多边形外观，无屋面行走碰撞，瓦件与斗拱按轮廓简化。weathered_roof.gd 继续为既有单表面三角网格提供顶面下沉。

Mid Poly 默认关闭。按现有曲面、破损和种子生成弧形筒瓦、檐头凸纹与椽端。连续底板封住瓦下方，瓦片仅生成上表面和迎水端。沿用 Tiles 与 Wood 插槽。近景优先开启，远景应另行使用简化资源，关闭本项仅恢复原版。

## 2.2 屋脊与重檐

Crown 默认 NONE，保留旧几何。STEPPED 为悬山或硬山添加阶梯马头墙，Gable Finish 可换墙面。SWALLOW 加长上翘脊线，LOW_CAP 用于商铺低脊，CEREMONIAL 增加吻饰和简化垂脊小兽。DOUBLE_EAVE 生成内收木构和上层歇山顶，至少需面宽 6 米、进深 4 米、脊高 1.6 米，否则仅生成仪式性脊饰。攒尖顶统一使用顶饰。适合近景地标，额外生成的屋顶不增加碰撞或改变建筑层数。
