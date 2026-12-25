# Weather System 1.1.0

将本目录原样复制到 Godot 4.7.2 工程的 addons，在项目设置中启用 Weather System，添加 WeatherSystem 节点。运行场景后生效。只有相机也能显示风偏雨丝并播放原创合成雨声。按原路径保留两个 Ogg 文件，若导出时只打包选中场景，请把音轨显式赋给 outdoor_sound 和 sheltered_sound。

## 连接与参数

- target_rain 控制目标雨势，取值 0～1。transition_seconds 是雨势从 0 到 1 需要的秒数。wind 是世界 X、Z 风速，单位米每秒。雨幕由跟随当前相机的单批网格生成，远处循环回收。
- initial_water 是初始表面含水量。soak_seconds 与 dry_seconds 分别控制润湿、干燥全量时间。瞬时雨势与地面含水量分别使用 intensity 和 surface_water。
- field_path 指向 EnvironmentInfluence 1.1。读取 XZ 暴露度控制雨丝与声音，关闭动态含水量后恢复静态预设。地面溅点需要使用影响插件的 surface.gdshader。二维遮蔽将同一平面位置视为同一遮雨柱，无法区分屋顶和同位置的室内。未绑定时默认露天。
- listener_path 选角色节点，留空时跟随相机。volume_db 为音量上限，sound_enabled 控制开关。自定义声音建议预先开启循环。rain.ogg 和 eaves.ogg 为本项目用 Stable Audio 3 Small SFX 生成的 16 秒单声道循环。
- environment_path 指向 WorldEnvironment。运行时复制环境，以初始雾密度为基准叠加 added_fog，退出时恢复原资源。一个环境只绑定一个天气控制器。
- rivers 填入 RiverWater 1.3 的节点路径数组。近景雨纹和角色落水波纹可叠加。雨纹、石面溅点和雨幕分别程序化生成，无逐滴物理碰撞或流体求解。
- waterfalls 填入 ProceduralWaterfall 的节点路径数组。天气节点就绪时收集目标，逐帧传递当前雨势，退出时重置为晴天水量。可留空。
- 上述路径在场景启动时读取。天气强度可从脚本直接设置，例如 `$Weather.target_rain = 0.75`。自动回放时先 set_process(false)，再按固定小步长调用 advance(delta)。

完整演示见 [客栈漫游](../../examples/architecture/inn_walk.tscn)。数字键 1、2、3 或手柄方向键左、下、右分别设置停雨、小雨、大雨。
