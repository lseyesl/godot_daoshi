# ProceduralPath 2.2.0

Godot 4.7.2 中复制本目录到 addons，启用 Procedural Path，添加 ProceduralPath。沿 Path3D 编辑 Curve3D，width 是净宽，slab_length 控制纵向分段。drains 控制两侧边沟与路缘，gutter_width 和 curb_height 以米计。stone 可替换材质，推荐双面、顶点色及世界三平面贴图。

## 同层路口

把道路放到同一父节点下并打开 join_paths。priority 较大者保留完整铺面，同值按场景树先后顺序。低优先级道路按主路轮廓裁切，双方在交叉处留出边沟开口。位置、曲线或宽度变化后重建。适用于同高、同平面的开放道路。桥上桥下请关闭连接或分组，路口处避免高差、极窄急弯和垂直段。不会自动改变道路走向或修改地形。

## 坡地

启用 project_to_ground 后，沿世界 Y 轴上下各 50 米采样左右边缘，命中后加 surface_offset，未命中保留控制点高度。ground_mask 默认 4，表示第 3 层。地表用专用层，避开路面及建筑碰撞层。修改地形后按 Reproject。stairs 将每段高差细分到 max_rise 以内，踏步横向取两侧均高。collision 使用连续坡面，沟槽与路缘只作装饰。可行走坡度仍受角色限制。

同级 ProceduralScatter 可通过 scatter_outline 获取含沟槽的占地。street.gd 仍供原镇生成器单独调用。

2.1 在铺面重建后向环境影响插件提供两侧排水沟的中心线。关闭 drains 后移除湿痕源。

Mid Poly 默认关闭。开启后按每排截面错缝，Flag Width 为目标板宽，单位米。石板比连续路面高 14 毫米，碰撞仍使用原整面，独立裁切交口。台阶延用原踏高。优先用于近景短路径。急弯请加大转弯半径，避免内侧截面交叉。
