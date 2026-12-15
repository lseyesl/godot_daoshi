# ProceduralRoof 1.0.0

复制本目录到 addons，启用 Procedural Roof，添加 ProceduralRoof。原点在屋顶基准面中心，屋脊沿 X。span 和 depth 为墙体宽深，overhang 为出檐，rise 为脊高，sweep 控制坡面弧度。close_gables 为住宅补两侧山墙，开放亭子可关闭。tiles 和 wood 可替换材质。

damage 控制随机缺瓦概率，seed_value 固定缺瓦位置。瓦片、脊条、简化斗拱和山墙以 MultiMesh 分批绘制。当前提供双坡屋顶，无可行走碰撞。weathered_roof.gd 另为已有单表面三角网格提供四级顶面下沉。
