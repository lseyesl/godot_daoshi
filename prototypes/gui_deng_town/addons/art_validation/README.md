# Technical Art Review 1.0.0

Godot 4.7.2 编辑器插件。复制 addons/art_validation 并在项目设置启用。运行和对照只依赖 Godot。底部“技术美术验收”面板会启动独立图形进程，读取磁盘上的主场景，期间可以继续使用编辑器。关闭插件会结束仍在拍摄的进程。

## 操作

1. 先保存工程。填写空格分隔的机位名称，选择昼夜或四时段。按需开启性能采样。
2. 改动前点击“保存新基准”。只有成功的拍摄才会更新当前组合的基准索引，旧目录保留。
3. 改动后保存工程，保持机位、顺序、时段和采样选项一致，点击“运行验收”。验收不会替换基准。
4. 点击“打开报告”。在“历史记录”下保留每次的 index.html、views.json、result.json、原图、并排对照图、四倍灰度差图与进程日志。向他人提供报告时保留整个目录。运行失败且没有报告时查看 capture.log。

输出位于 user://art_validation。图像左侧为基准、右侧为本次。帧处理、渲染 CPU 和 GPU 的值取 30 帧样本中位数，单位毫秒，0 可能表示驱动未提供该计时。软件渲染数据不能代表目标设备帧率。

## 检查范围

- 核对机位矩阵、时刻、视场、尺寸、调试模式、引擎、渲染器、显卡及采样模式。缺图、空白图、配置不一致或几何检查缺失会阻止通过。
- 默认复核阈值在 report.gd 的 thresholds 中。绘制调用或图元数增长超过 10%，或平均灰度差超过 8 级（0～255）时标记复核。局部缺陷、等亮度的色差及动态水雾须结合原图检查。判定用于筛查，不能代替美术验收。
- geometry.gd 提供 grounded 接地深度、seam 底边覆盖、footprints 平面多边形交叠及 record 自定义异常。投影交叠适用于同层不应相交的物件。楼上楼下、屋檐与墙体等有意交叠需分组处理。

## 接入其他工程

默认使用插件自带 capture.gd，机位为名称唯一的 Camera3D，名字须为合法标识符。主场景根节点实现 set_validation_hour(hour) 和 validation_geometry(checks)。在第二个方法里登记实际采样，参考配套样板 examples/validation/art_review.gd。主工程使用主镇复拍脚本，独立拍摄 Front 和 Side 请按[示例索引](../../examples/README.md)操作。把 East 向上移动 0.2 米，或横向移至西侧方块上再运行验收，可验证错误定位。

自定义项目可在 project.godot 的 [art_validation] 下配置 views 和 capture_script。适配脚本继承 SceneTree，参数依次为输出目录、机位列表、day-night 或 four-times、可选 profile、最后是 review=基准目录（留空表示生成基准）。实现须写出 views.json 并调用 report.gd 的 finish，未通过时以非零退出。截图必须在图形环境运行，自动化几何和报告测试可用 headless。
