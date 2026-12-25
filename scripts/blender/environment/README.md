# 归灯镇非人物模型

当前正式版见[第二轮重建与场景接入](live.md)。下文记录第一轮基线，复建第一轮时使用 旧版第330次提交 的脚本。

## 第一轮

原始包供独立评审。[七件街巷器物及室内器物的优化派生版](props.md)已接入正式主镇，其他采用范围见[决策记录](../../../docs/decisions/README.md)。

[下载模型、场景副本与预览图](https://huggingface.co/buckets/lseyesl/mv_assets/tree/godot_daoshi/environment/rebuild-v01/models)

共 14 包，包含 353 个可见网格条目与 4 个原样保留的碰撞网格。此处按文件内独立网格计数，含复用部件的整栋展示、不同精度和不同住户的同类物件。场景中共有 418 个网格节点，山坡保留实例共享关系。每包提供 Blender、GLB、同名 PNG 和分类三角面数 JSON，selection.png 为器物选图。图版按格缩放，坐标和尺寸以 GLB 为准。

|文件|对象|
|---|---|
|town-kit、east-bank-kit、ruined-temple-kit|原 125 个场景部件，保留部件名。recipes.zip 中的场景副本保留挂点与碰撞节点|
|temple-hillside|山坡、山路、溪流、竹林、树石和原碰撞体|
|paper-effigy-apparition、river-light-apparition|纸人和河灯的分件|
|trees|两套树库共 6 份资源，每份 4 级细节，使用基础顶点色展示|
|joinery、streets|门 6 款、窗 7 款，分别包括整体和分件。街屋屋面与门廊采用代表性跨度|
|furniture、keepsakes|12 件家具和灯具，居民 LOTS 表中 46 个地块对应的案上陈设，使用固定种子与分级家具|
|buildings|9 栋现有建筑和暮鼓的合并展示，候船棚、市门和望亭补承重木作|
|lake、wildlife|乌篷船、系绳和桨，12 种环境生物的静态造型|

## 制作与限制

直接用项目模型、程序化配方和尺寸作依据。陶罐、花瓶、木桶、木盆、粮袋和灯笼重建截面，船和鼓重建结构。其他部件按原网格重新处理共面板、硬边、地面起伏、枝叶形态或顶点色，修改程度不一。使用原有拓扑的部件也包含在计数中。模型包内不含角色、第三方插件演示、历史版本和整张地图。运行时生成内容按类型选样，未穷举随机组合、关卡临时特效或每个剧情脚本中的附属小件。

这是离线候选。合并展示不包含原脚本、骨架动作、实时着色器或互动逻辑。独立 Godot 4.8 中对照制作输入校验节点名、局部变换、包围盒和碰撞顶点，另对照项目里 125 个独立部件的 Visual 尺寸并重新保存和打开场景。validation.json 的数值是各节点包围盒两端较大的偏差，单位为米。未在正式 4.7.2 工程中替换或实走。部分切边会增加面数，正式接入需测帧率、动作、通行、交互及灯光。请保留原资源和场景 UID。

## 离线复建顺序

从仓库根目录运行 scripts/blender/environment/stage.ps1。默认工作目录为 .local/recast/environment，先在其 lab 子目录运行 Godot 的 --headless --import。用 --script 依次执行本目录 collect.gd、extras.gd、houses.gd，参数分隔符 -- 后传入 input 的绝对路径。确认日志没有脚本错误。

设置环境变量 RECAST_DIR 指向工作目录。在仓库根目录用 Blender 5.3 后台执行 build.py，参数分隔符后列出 input 内 GLB 文件名，不带扩展名。再用 boards.py 传入相同参数并追加 selection。最后在 lab 工程运行 verify.gd，参数为工作目录绝对路径，检查日志末尾 PASS，场景副本保存在 recipes 子目录。
