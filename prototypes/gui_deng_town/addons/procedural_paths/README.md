# ProceduralPath 1.0.0

复制本目录到 addons，启用 Procedural Path，添加 ProceduralPath。沿 Path3D 编辑 Curve3D 的控制点和切线，第一条默认路沿 +Z。width 为路面净宽，slab_length 控制纵向分段。drains 添加两侧沟槽，stone 可指定材质，默认以顶点色区分石板。自定义材质可打开双面显示及顶点色。collision 生成静态三角网格碰撞。

山路设置控制点高差并启用 stairs。每个分段按 max_rise 细分台阶，建议在平台和坡度转折处加点。适用开放曲线，避免竖直段、原地折返及转弯半径小于半路宽。路口接缝需要布局层处理。street.gd 的 drains 接受路线、半宽函数与可选跳过的路线段索引。
