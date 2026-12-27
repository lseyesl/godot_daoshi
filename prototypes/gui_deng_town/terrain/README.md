# 归灯镇 · 山谷地形

用 Godot 4.7.2 打开工程的 project.godot，渲染器为 GL Compatibility。独立研究场景是 scenes/previews/terrain_study.tscn。按住鼠标右键看向四周，WASD 飞行，Q/E 下降或上升，Shift 加速。这里展示地形、水体、山松和岩石，不加载镇屋。主游戏仍使用第三人称镜头。

## 编辑方法

打开 terrain/foothills.tscn 并选中 Foothills。用 Terrain3D 地形笔刷雕刻地表，保存区块。地图由四块 256 × 256 的高度数据组成，采样间隔 1 米，原点位于四块交界处。山体的平面法线、坡度、色斑、岩层和水边湿润过渡来自 ink_ridges.gdshader。颜色由着色器控制，未接入纹理涂绘。研究场景和主场景共用同一套区块，修改前备份 terrain/regions。

树石在运行时根据地表重新布置。可在编辑器添加 ProceduralRock 节点，设置形态、种子、尺寸和苔藓比例。单个预览节点只负责网格；场景脚本给靠近可行区域的大岩块生成凸包。道路、房屋、溪桥及旧寺是独立的场景资源，手动改动附近高度后请检查它们的衔接。

山坡上的 Cliff spur 沿等高线成组排列，局部 +Z 指向下坡。生成时会检查底圈顶点及中心，任一点埋深不足 0.45 米就跳过该岩块。用图形模式运行 `godot --script tests/terrain_study.gd` 可复核实例的埋深。无窗口的 headless 模式只校验模板和实例数量，无法读取 MultiMesh 的真实变换。

山岩的亮面与暗面分别由 `ink_ridges.gdshader` 中的 slate 和 shale 控制，远松颜色在 `ridge_dressing.gd` 的 needles 材质上调节。山岩、路边石块和松林使用独立的随机序列。

## 从源码恢复

使用官方 Terrain3D v1.1.0，许可见 Terrain3D-LICENSE.txt。插件包含平台原生库，独立示例压缩包已附插件。源码检出如缺少 addons/terrain_3d，请在 Godot 工程根目录运行 python3 tools/install_terrain3d.py。可在命令末尾给出已下载的官方压缩包路径。安装器会核验 SHA-256，并在编辑器缺少旧版显示缩放键时回退到自动缩放。关闭并重新打开工程完成导入。

landform.gd 定义山脊、地形扭曲、坡脚、寺院台地、古道和河床。bake.gd 执行三轮热力侵蚀近似处理，保护道路和河床。地形不在启动时重新烘焙。修改参数后仅在备份完毕并确定放弃手工雕刻时运行 godot --headless --script terrain/bake.gd -- --replace。该命令重建四块高度数据，未模拟水力侵蚀。运行 godot --headless --script tests/terrain_study.gd 检查区块、材质和地形碰撞。

新装脚本还会为锁定版本的编辑器导出回调添加空对象检查。已有 v1.1.0 安装在关闭编辑器后运行 `python3 tools/install_terrain3d.py --fix-export`。脚本只改已知版本的导出脚本，重复运行不会再次改动。无界面打包时没有选中的地形节点，此时沿用插件关闭自定义资源导出的行为，不改运行库或地形数据。
