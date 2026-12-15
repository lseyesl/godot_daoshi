# ProceduralBuilding 1.0.0

复制本目录到 Godot 4.7.2 工程的 addons，在项目设置启用 Procedural Building，添加 ProceduralBuilding。原点为首层地坪中心，正面朝 +Z。bays 默认三个开间，bay_width 与 storey 默认 3 米。floors 控制层数，depth 控制进深，open_door 留出首层中央入口。collision 生成地板和墙体碰撞。上层为外观层，没有自动楼梯。

window_module 可指定 Node3D 场景，原点位于窗中心，默认窗洞宽为开间减 0.22 米，高 1.2 米。自定义组件自带碰撞。timber 和 plaster 可替换材质。只保存参数和手放子节点，运行时自动重建。

可另加 ProceduralRoof 子节点。位置 Y 设为 floors × storey，span 设为 bays × bay_width，depth 与建筑一致。修改建筑尺寸后同步调整独立屋顶。kit.gd 的 collect 可读取已有嵌套场景的局部网格和包围盒。
