# 河桥手绘样板

在 Godot 4.7.2 里打开 `scenes/previews/bridge_study.tscn`，按 F6。根节点的 Stylized 复选框决定启动时显示样板或原版。两者都实例化正式主镇，冻结剧情、角色和天气，保留水流与树木风动。用于美术审看，新增的松石、灯柱不带碰撞，未改变正式入口、存档或通行逻辑。

- 1、2、3 切换白天、黄昏、午夜。Tab 循环上游全景、廊桥、松树和北市街。按住鼠标左键环视，滚轮前后移动，换机位复位。
- 空格开关两棵样树的风。这是已放弃推广的独立样板。分级以本样板为限，正式主镇见[四树说明](../world/masters/README.md)。树形修改后运行下方烘焙命令，将两个 .res 一并提交。着色器单独引用，修改它无需重烘。
- 西岸柳保留原树位置，限制纵深给纸扎铺留出风动距离。东岸松放在苔岩上。树根、树冠和笔触共用一个不透明裁切材质，每棵树每级一个表面。岩石和草丛在场景启动时用固定种子合成一个网格。
- 材质按主镇节点选取。铺装叠加在原路面上，范围 24 米。选中的整批建筑、河水和天空在样板内整体生效。水面使用屏幕颜色和深度做短程反射，屏幕外目标会淡出。夜晚的两盏灯无实时阴影。
- 性能比较包含美术、灯光和雾的变化。三时段均在上游全景预热两帧、记录五个连续渲染帧间隔，截图编码不计时。其余三机位只拍照。驱动使用固定模拟步长，记录真实墙钟间隔。帧统计包含整座主镇可见图元及额外绘制通道。

从项目目录复现，两个版本依次运行，输出到已有目录。测试图顺序为日、暮、夜、柳、松、街。

```sh
godot --headless --script scripts/bridge_study/trees/bake.gd
godot --headless --fixed-fps 60 --script tests/vegetation/bridge_study.gd
godot --headless --fixed-fps 60 --script tests/art_validation.gd
godot --rendering-method gl_compatibility --resolution 480x320 --script tools/art_validation/vegetation/bridge_wind.gd
for variant in baseline stylized
do
  godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --disable-vsync --script tools/art_validation/vegetation/bridge_study.gd -- /tmp "$variant"
done
```
