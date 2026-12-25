# 归灯镇人物重建候选 01

[预览与模型目录](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/characters/gnm-triposg-v01) · gallery.png 为独立布光合影，身高按展示排布。原镇继续使用原资产。

沈照 shen-zhao、掌柜 keeper、船工 ferry-worker、纸扎女匠 paper-artisan、守殿人 temple-keeper，以及书生 scholar、郎中 physician、屠夫 butcher、老妪 elder、商贩 trader、绣娘 embroiderer。

- 每人同名 .blend 含已适配角色骨架的 GNM Body V4 身体。Under clothing 遮罩只露出手与前臂。关闭遮罩检查底模时先隐藏外层，内层头身没有为裸露展示校形。保留原角色的脸、发饰、腿部外观、衣领、道具和 UV，按生成件截面调整衣身并重建双袖。肘部渐变权重只绑定上臂和前臂，保留原游戏骨名。手指弯曲为静态造型。
- .glb 应用遮罩和手部减面，保留原有骨骼动画。源 .blend 用于静姿编辑。没有内置动作的三位亡魂沿用游戏外部动作库。文件名对应游戏模型。合影和单人 PNG 仅作外观参考。
- 同名 JSON 记录原始 TripoSG 面数、连通块、袖管与躯干采样。生成件有碎片和孔洞，不能直接穿戴。采样采用局部范围、分位数及限幅，袖口可能残留的手部轮廓不作为手模。深度、背面和内衬由单视图推定。
- check.json 记录 GLB 回读的形态键、手和袖子在静姿、半抬臂和抬臂屈肘三个位姿的跨度与相交面数。仅检查露出的 GNM 部分和新袖，不保证隐藏层无交叉、道具逐指贴合、全部动画极值无穿插或游戏内挂点完全一致。独立 Godot 4.8 读取后对每段内置动作抽查三个时间点，项目 4.7.2 实走另验。

## 复建

在项目根目录使用独立 .local/recast，前置为 Blender 5.3.1、Python 3.13、lseyesl/skills 69d333d 的 blender-python-modeling。GNM 源码 google/GNM 69a73d4 与 google/gnm-v4 的 v4_0/gnm_body.npz 使用 Apache 2.0。GNM 衍生体经坐标、比例、指姿、权重、遮罩与减面处理。TripoSG 权重 VAST-AI/TripoSG 使用 MIT。本次 ComfyUI-TripoSG 基于 a75193d3，使用本机已有的分段卸载和 6/7 层解码修改。GTX 1070，FP16，seed 0，20 步，CFG 7。库存节点若不支持此配置，需换用对应的低显存节点，或直接读取存档的原始分件。

1. 将项目版本 旧版第308次提交 的 prototypes/gui_deng_town/assets/townsfolk 解包到 .local/recast 下并保持目录。其余五人取自原工程。将 GNM 源码加入 PYTHONPATH，安装其 NumPy 后端依赖，执行技能 scripts/gnm_body.py 权重路径 .local/recast/body.npz。用技能 gnm_body_rig.py 生成独立身体快照检查默认 A 姿势。
2. 以下 Blender 脚本统一用 blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/blender/recast/文件名。执行 studio.py 渲染分件，检查透明通道。使用 ComfyUI 环境运行 python scripts/blender/recast/infer.py ComfyUI根目录，保留原始 GLB。重新推理请使用干净的工作目录。
3. 执行 build.py 和 check.py，两者末尾均追加 -- 和空格分隔的角色 ID。输出到 .local/recast/delivery。build.py 会覆盖同名候选，手改文件先另存。执行 python scripts/blender/recast/clips.py 核对父子关系及静姿并迁移原 GLB 采样。运行 gallery.py 出图，非 Windows 设置 RECAST_FONT 指向中文字体。
4. 在独立空 Godot 工程用 godot --headless --script 验证脚本绝对路径 -- 交付目录绝对路径 11 运行 verify.gd，检查最终验证计数。只在单独分支试换角色，回退时移除候选，游戏原资源不依赖制作环境。

本轮守殿人与商贩两侧的袖口末层缺采样，沿前一层轮廓延伸，详见 extended_cuff。原始服装网格和输入图在 raw-parts.zip 中。游戏动作检查见 godot.txt。
