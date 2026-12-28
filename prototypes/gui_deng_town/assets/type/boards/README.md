# 归灯镇匾额用字

仅覆盖 [题字表](../../../scripts/world/inscriptions.gd) 中的固定文字，不能拿这些子集做通用界面字体。保留原文、繁简、左右读向和换行。每一行指定字形、设色与相对字号。客栈的漆板遮住原模型上的仿字凸纹。

|用处|原始字体文件|来源与授权|
|---|---|---|
|镇门、祠堂、碑刻|NotoSerifCJK-Bold.ttc 的简体中文面，索引 2|[Noto CJK](https://github.com/notofonts/noto-cjk)，[许可](../NOTO-LICENSE.txt)|
|客栈和寺门|Iansui-Regular.ttf|[芫荽](https://github.com/google/fonts/tree/main/ofl/iansui)，[许可](iansui.txt)|
|戏台、水磨坊|MaShanZheng-Regular.ttf|[马善政](https://github.com/google/fonts/tree/main/ofl/mashanzheng)，[许可](mashanzheng.txt)|
|纸扎铺、渡口|LongCang-Regular.ttf|[龙藏](https://github.com/google/fonts/tree/main/ofl/longcang)，[许可](longcang.txt)|
|药材铺、戏衣铺|ZCOOLXiaoWei-Regular.ttf|[站酷小薇](https://github.com/google/fonts/tree/main/ofl/zcoolxiaowei)，[许可](zcoolxiaowei.txt)|

五个衍生字体均沿用 SIL Open Font License 1.1，子集更名为 GuiDeng Board 系列。原始文件放在工程外的同一目录。安装 Python fontTools 后，在工程目录执行 `python3 tools/subset_boards.py <原始字体目录>`，再让 Godot 导入。新增题字必须同时更新表和子集。运行 `godot --headless --fixed-fps 60 --script tests/story/arrival.gd` 检查实际场景中的字形覆盖，并实拍确认边距、读向和遮挡。
