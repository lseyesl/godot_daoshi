# 归灯镇 · 东岸模型包

| 类型 | 模型 |
| --- | --- |
| 建筑 | 沿河茶铺、粮仓、望河亭、集市门 |
| 树木 | 河柳、黑松、银杏、枯槐 |
| 物品 | 陶瓮、竹篮、鱼篓、粮袋、手推车、系船桩、木盆、油灯、香炉、布招 |
| 建筑部件 | 茶铺柜面墙、粮仓通风墙、粮仓门墙、布檐、窄跨亭顶、亭栏、门匾、门翼墙 |

四栋建筑由原有石基、梁柱、地板、瓦件配合八种新部件拼装。茶铺宽 9 米，粮仓宽 6 米，亭与门楼用 3×3 米框架。建筑尺寸来自现有 3 米开间。茶铺和粮仓本次制作的是外观，望河亭和集市门可步入。

Godot 工程导入 zip 中的 project.godot，按 F5 运行。过石桥后沿东岸向茶铺方向走，可见望河亭、集市门、茶铺和粮仓。独立建筑位于 scenes/buildings，单件组件位于 scenes/parts。重新生成东岸时，使用 Blender 导出的 east-bank-kit.glb、east-bank-recipe.json 和工程内的 scripts/assemble_east_bank.gd。

Blender 源文件包含整个小镇。东岸摆放在 Town assembly 下的 East bank expansion 集合，基础资产位于 Module library。
