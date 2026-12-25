# 局部流雾与原镇整合验收

基线取自 Day Night Sky 2.0 提交 旧版第57次提交。运行环境为 Godot 4.7.2、OpenGL Compatibility、Mesa llvmpipe，960 × 600。原镇场景及人工模型文件未改动。程序化天空、原有溪面薄雾和寺院灯笼摇曳保留。时钟、剧情、任务和场景重置仍由原系统负责。

## 本轮边界

- Local Fog System 1.0 可单独安装。主镇运行时在 LocalMist 下生成山口、街巷、桥渠、竹林、山谷、山腰、墓地、山阶和前院 9 个局部雾区。雾量随日光和实际雨势变化，各区有各自的漂移方向。近处 2.75 米留空，避免镜头附近起雾遮住沈照。
- 材质库的石板和山石预设用于进镇石路与山阶，复用旧材质路径的纹理。街面和建筑沿用原来的遮雨与接触图，桥石调节粗糙度，寺院保留特殊水洼和回声效果。只接管明确列出的运行时材质，不批量替换人工资产。未给原镇增加自动降雨事件。以天空的实际雨势为输入，湿度约 7 秒积累，48 秒退去，夜晚有少量基础返潮。
- 23 个街区、山口和客栈环境灯按各自初始值调节，沿路灯笼在原有剧情明暗包络之上轻微摇曳。排除书桌、桥钩和任务专灯。紧张度可压低背景灯，未改全局曝光。主场景根节点 Porch Shadows 可在运行前开启门灯投影，默认关闭。

## 实测

1. 见 01-valley、02-town、04-day。10 个午夜和 3 个正午前后机位逐一核对，相机变换及曝光均相同。首轮竹林、墓地前景雾偏近，改为先切掉近处射线段，再逐步混入。第二轮人物和台阶轮廓更清晰。桥头的雾集中在水面附近，避免冲淡桥灯。
2. 首轮客栈投影使绘制调用增加 429 次。改成可选后，此机位只多 1 次。全部 13 组画面多 1～4 次绘制调用。初版石材双路径重复加载增加约 21.33 MiB，统一引用后各机位纹理内存读数与基线相同。见 before-town.json、after-town.json，数组依次为相机、曝光、绘制调用、纹理字节。未测独显帧率和加载时瞬时峰值，不能从绘制调用推断 GPU 填充耗时。
3. 见 03-demo。仅插件目录的空工程中实际启用、禁用、再启用，调节参数，保存和重开，内部体积没有重复。标准档 0 秒和 12 秒渲染不同，重置后和原图相同。另拍摄轻量档和相机进入雾区的画面。编辑器探测 Vulkan 时提示缺少 VK_KHR_surface，实际用 OpenGL 完成。
4. 见 05-moisture。固定午夜，先用实际雨势驱动湿度，再停雨拍摄，最后推进干燥过程。暴雨后山阶过暗，最终将新石材的湿润上限设为 0.44，保留踏步接缝。水波、树叶和旧雾材质仍有各自时间，不能把整帧像素差全部解释为湿度。
5. 独立和集成专项、材质库、天象、天气及美术共 8 项测试通过。剧情套件 23 项通过。另跑午夜实走以及最后一次湿度上限变更后的主镇专项。完整剧情套件在最后一次湿度上限调整之前运行。

## 复现

在工程目录执行，合图和原图另存于 HF 的 godot_daoshi/local-fog-v1。单独安装用 local-fog-1.0.zip。基于 旧版第57次提交 的完整改动含插件，使用 town-integration.patch，先在干净仓库根目录运行 git apply --check。

```sh
godot --headless --import
godot --headless --script tests/local_fog.gd
godot --headless --fixed-fps 60 --script tests/town_atmosphere.gd
godot --headless --fixed-fps 60 --script tests/valley_route.gd -- night
bash tests/story_suite.sh
mkdir -p "${TMPDIR:-$PWD}"/fog-review
godot --resolution 960x600 --audio-driver Dummy --fixed-fps 30 --script tools/art_validation/local_fog.gd -- "${TMPDIR:-$PWD}"/fog-review after
godot --resolution 960x600 --audio-driver Dummy --script tools/art_validation/fog_study.gd -- "${TMPDIR:-$PWD}"/fog-review
godot --resolution 960x600 --audio-driver Dummy --fixed-fps 30 --script tools/art_validation/town_moisture.gd -- "${TMPDIR:-$PWD}"/fog-review
```
