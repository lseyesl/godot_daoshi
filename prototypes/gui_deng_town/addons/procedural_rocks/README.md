# Procedural Rocks 1.1.0

将整个目录复制到 Godot 4.7.2 工程的 addons 下，启用插件并添加 ProceduralRock。调整 Form、Rock Seed、Dimensions 和 Moss。Mid Poly 默认关闭，开启后在岩层间插入连续内凹的暗色石缝，不改变原轮廓采样的随机数序列。可在材质覆盖中指定支持顶点色的石材。

脚本入口为 rock.gd 的静态函数 build(kind, key, size, cover, detailed)，最后一项可省略。插件输出网格，不创建碰撞。已有地形与河岸继续使用四参数调用。
