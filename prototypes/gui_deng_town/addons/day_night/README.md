# Day Night Sky 2.0

适用 Godot 4.7.2 和 Compatibility。把 addons/day_night 原样复制到新工程，等待导入，在项目设置的插件页启用 Day Night Sky。添加 DayNightSky 节点，保持自身和父级无旋转。节点自带一个 WorldEnvironment 和一个带阴影的方向光，一个世界只放一组。删除插件前先处理引用它的场景。

## 快速预览

- F6 运行 `addons/day_night/demo/sky.tscn`。无需任何外部资源，三个球用于观察光照。完整工程的 `examples/environment/day_night/day_night.tscn` 另接入天气、岩石、河流和 examples/environment/day_night/sky_maps。状态行显示实际档位、输入、降级原因和雨量。
- 键盘 1、2、3、4 或手柄十字键左、上、右、下分别跳到 06:20、12:00、17:30 和午夜。R / Y 切晴雨，空格 / A 切换 120 秒和 24 秒周期。F / X 冻结云星，T / B 暂停时钟。H / 左肩切换 HDRI，M / 右肩切月相，L / 按右摇杆预览一次闪电，C / 按左摇杆切档位。独立样板没有预装 HDRI，H 会显示回退原因。
- 检查器选择兼容、轻量、标准或恢复默认。兼容为旧场景默认，沿用 1.0 渐变、日月及光照。轻量只用低云、静态星点，禁止 HDRI。标准开启双云与可选闪烁。恢复默认会清空本节点自定义配置，建议先保存场景。编辑器中 hour 直接控制时刻，非工具天气脚本在编辑器使用 rain。
- 在检查器把 coverage 设为 0 清空晴天云层。暴雨会提高实际覆盖率。wind 为水平风向量，两层分别有角度、速度、尺度和透明度。停风保留当前位置。固定 frozen、animation_time、种子后点「重放指定相位」可复拍。改变风向只改变后续积分。月相从 0 开始依次为新月、上弦、满月、下弦，间隔 0.25。moon_texture 接收正方形灰度月面，默认用程序月面。phase_lighting 默认 0，保持原月光。
- 雷暴默认关闭。启用 lightning 后，实际雨势达阈值才自动按固定种子选择间隔。gentle 默认降至四分之一强度。检查器的单次按钮需要先启用，手动试闪忽略雨量门槛，最短间隔 3 秒。关闭立即清除。无雷声、剧情回调或第二盏投影灯。

## 外部时钟和天气

关闭 autonomous，宿主每帧调用 `apply_at(hour, highland, valley, ridge)`，后三个参数为 0～1 区域权重，可省略。先更新天空，再对 atmosphere 和 key 做本帧调色。apply_at 不推进动画时间。外部时钟停走时若要同时暂停云层，请设 frozen 或暂停场景树。自动模式由 cycle_seconds 控制。静态 daylight 保持 06:00～07:12 和 16:48～18:00 两段平滑过渡。主镇保留 TownClock 单一计时。

weather_path 读取实际 intensity 和可选 Vector2 wind。未绑定则使用 rain 和 wind。天气节点的 environment_path 留空，避免重复写雾。雨滴、地面干燥和水面由宿主处理。夜路无需抬高全局曝光。

## 可选 HDRI

在标准档为 day_map 等槽创建 DayNightPanorama 资源，设置 HDR 或 EXR 文件路径、小时、水平旋转、EV 和权重。时段要错开。时刻按 24 小时循环，只有一张时全天使用。空槽、零权重或失效路径跳过。阴天和暴雨槽按覆盖率与雨势叠加，使用旋转、EV 和权重。最多两张时段图与两张天气图参与。完整样板预置三张时段图，清晨由午夜和正午插值。关闭 hdri_enabled 释放插件持有的贴图引用。

hdri_background 控制可见背景混入量，默认 0，天空保持程序化。hdri_diffuse 使用天空环境光与颜色环境光混合，hdri_specular 控制天空镜面通道，关掉后混合模式禁用天空反射。highlight_limit 限制日盘高光。关闭混合模式恢复原有环境来源。Compatibility 仅有一套天空辐射图，漫反射与镜面不能各用不同全景图，移动云层会使引擎更新天空，辐射尺寸保持 32。插件不模拟真实体积云、云影或天文历法。
