# 归灯镇 · 破败寺院扩建版

围合范围约 45 × 54 米。沿中轴依次经过外山门、前院、内山门、香炉和正殿。中院向西接残碑院和石拱残廊，向东接钟亭和断续瓦廊。从两翼都可以继续绕到后院；从正殿两侧的侧门也能进入后院。后院藏经阁首层可进入，二层保留外观，作为辨认方向的地标。

概念图确定布局、构件和破损特征。场景尺度、背部构造和碰撞按游戏场景制作。原寺院的缺瓦正殿、老树、井和香炉都保留，井的位置向南挪出一段距离，给东侧门留出通路。Blender 的 +Y 指向藏经阁，Godot 对应 −Z。

## 查看和使用

- Blender 文件默认打开组装庭院，可在上方场景菜单切到「模块库」。扩建概念图已打包到文件内。
- Godot 包单独解压并导入 `project.godot`，按 F5 进入第三人称预览。WASD 移动，鼠标转镜头，Shift 跑，R 回到外山门，Esc 释放鼠标。包也沿用手柄操作。
- 在归灯镇主工程内按 F6 运行 `scenes/ruined_temple_preview.tscn`。关卡可实例化 `scenes/ruined_temple.tscn`，也可从 `scenes/temple_parts/` 取独立模块。
- 模块库有 43 类可复用构件，组装场景共 391 个实例。新增石拱廊、断瓦廊、钟亭与悬钟、石碑、照壁、侧门、双檐藏经阁及卷轴架。

## 重新生成

从归灯镇仓库根目录运行。第二个输出目录用于 Blender 文件与渲染图。

```sh
blender -b --python-exit-code 1 --python scripts/blender/build_ruined_temple.py -- \
  prototypes/gui_deng_town/assets "${TMPDIR:-$PWD}"/ruined-temple \
  --concept art/environment/gui_deng_town/ruined_temple/ruined-temple-expanded-concept.png
godot --headless --path prototypes/gui_deng_town --script scripts/assemble_ruined_temple.gd
```

Godot 配方记录每件模块的三角面、摆放坐标和碰撞范围。正殿与藏经阁入口的石阶都采用连续斜面碰撞。
