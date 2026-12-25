# 材质库 1.0 验收记录

基于工作区 旧版第55次提交。HF 指定的 docs/art 下未找到文件，依据同一 Bucket 中 godot_daoshi/docs/material-library-v1.md。仅 project.godot 注册插件，未写入原镇场景、旧材质或手工布局。运行时的环境演示只在独立院落中。HF 交付目录为 godot_daoshi/gui_deng_town/material_library_v1。

## 对照记录

|编号|结果与证据|
|---|---|
|A1 通过|发布 ZIP 解压到仅含 project.godot 的目录，离线导入成功。八种预设实际出图。另在隔离编辑器用临时测试驱动禁用再启用，检查面板、搜索、独立视口、关闭释放及普通网格应用。见 gallery.png、editor.png、tests/editor-mesh.log、tests/control.log。|
|A2 通过|从空白创建仅含基础色的 local_sample，保存到项目。资源测试另验证缺图回退、重新扫描、同 ID 拒绝和原件不变。|
|A3 通过|两栋真实生成建筑同时应用旧木，撤销后重做，单独调第一栋老化到 0.91，再次撤销重做，保存并重开核对两栋和墙面绑定。见 editor-buildings.png、tests/b-editor.log。|
|A4 通过|跨插件测试改变开间、屋面和道路曲线，连续重建 20 轮，核对公开槽和实际渲染子件、屋顶自动适配与绑定数。另测共享网格和其他表面保护。|
|A5 通过|左侧西院降雨，右侧东院保持干燥。wet-mask.png 中墙脚与露天受潮，檐下较干。pool-mask.png 仅西院低洼处显示积水，墙面无积水。停雨后保湿再干燥，影响图引用不变。|
|A6 通过|检查影响节点平移和旋转后的逆矩阵、换绑共享、解绑清理、卸载后租用表清空、负值恢复静态模式。见 tests/material_library_integration.log 和对应脚本。|
|A7 通过|00-before 为生成器默认外观，01 至 06 固定机位依次为默认、左院老化、雨中、刚停雨、干透、夜景。梁柱近景 timber 与 timber-aged 可辨纵横木纹和墙角剥落。瓦行沿坡面排列，院落接缝铺装连续，夜间能分辨铺路、灯笼和两处门洞。样板不含剧情交互逻辑。|

1600×1000 原图，从左上角 (240,620) 与 (990,620) 各截 380×170，ImageMagick 忽略 alpha 转灰度。默认、雨中、刚停雨、干透的西院均值依次为 126.24、93.41、94.08、126.24，东院均为 127.70。01 与 05 文件逐字节相同。干雨并排图为 dry-rain-pair.jpg，差分为 dry-rain-delta.png。近景采用另一个固定机位。此结果只适用于该场景和光照。

## 性能

Godot 4.7.2，Compatibility，Mesa llvmpipe LLVM 19.1.7，固定时间步 30 Hz。两次实例化同一院落，先跳过库与预设加载，再启用库。统计为全帧绘制、全场景 Mesh 和 MultiMesh 实际使用的唯一材质、RenderingServer 纹理内存以及主线程连续调用两套建筑、屋顶、道路 rebuild 的时间。中位数取 20 次的中间两次均值，不含延迟更新和 GPU 等待。详见 metrics.json。

|指标|生成器默认|应用材质库|
|---|---:|---:|
|绘制调用|224|224|
|渲染图元|164634|164634|
|实际材质实例|65|55|
|纹理内存 MiB|37.40|89.40|
|重建中位数 ms|14.549|14.237|
|资源计数 初始 / 重建后 / 再等 12 帧|28 / 28 / 28|51 / 51 / 51|

纹理内存约增加 52 MiB，库启动读取整套预设。测量期间材质数和纹理内存均未持续增长。软件渲染的内存统计并非独立显卡实测显存。单轮计时不足以断言提速。未在目标玩家设备或其他渲染后端验证。

## 复测

从 prototypes/gui_deng_town 执行。导入与下面八个回归退出码均为 0，日志无 ERROR。独立包导入、像素验证、双建筑编辑器和院落拍摄均退出 0。17 组参数各自引起像素变化，同种子重复出图一致。

```sh
set -e
godot --headless --import
for test in material_library material_library_integration procedural_kit inn_kit street_kit environment_influence weather_system art_validation
do
  godot --headless --fixed-fps 60 --script "tests/$test.gd"
done
# 下列命令需要图形环境
godot --resolution 384x384 --audio-driver Dummy --fixed-fps 30 --script tools/art_validation/material_controls.gd
godot --resolution 1600x1000 --audio-driver Dummy --fixed-fps 30 --script tools/art_validation/material_library.gd -- "${TMPDIR:-$PWD}"/material-review
# 可选，重新生成八张插件缩略图，会写入插件目录
godot --resolution 1600x1000 --audio-driver Dummy --fixed-fps 30 --script tools/art_validation/material_thumbnails.gd -- "${TMPDIR:-$PWD}"/material-review
```

编辑器复测按 README 中步骤逐项做 A1 至 A3。隔离测试的临时驱动不随插件注册。云端编辑器启动时探测 Vulkan 缺少 VK_KHR_surface，并提示无法设置垂直同步。实际使用 OpenGL 4.5，非 Vulkan，编辑器检查失败计数为 0。

开发时曾出现测试访问空 mesh、测试 UndoRedo 未释放、编辑器驱动早于场景就绪的问题，已修正并重跑。早期试跑未完整保留进程码。首轮像素测试失败 1 项，球顶高于地面导致积水差分为 0，外层命令因 tail 返回 0，改成贴地平面独立复测，差异为 107063 字节，最终退出 0。雨区边界已改为分区裁切，避免圆形遮雨区影响西院洼地。二维影响图、特殊材质与旧接口的限制见 README.md 和 SOURCES.md。

## 文件

- addons/material_library/ 内含编辑器、预设资源、材质工厂、绑定节点、预览、着色器、图鉴和离线资源。material-library-1.0.zip 为独立发布包。
- examples/materials/material_gallery.tscn、material_courtyard.tscn、material_courtyard.gd、material_rain_boundary.gd 为工程样板。project-samples.zip 包含这些文件、测试和拍摄工具，需配合主工程的现有插件与独立包。
- tests/material_library*.gd 与 tools/art_validation/material_*.gd 用于回归及拍摄。project.godot、工程 README.md 和仓库 AGENTS.md 分别更新注册、使用入口和插件边界。完整变更路径见 files.txt。
