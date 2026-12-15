# 天空样图与许可

三张均来自 [Poly Haven](https://polyhaven.com/license)，CC0 1.0。采用 Pure Sky，避免重复的山脊、房屋和明显地标。下载的是 2048 × 1024 等距柱状 Radiance HDR，未裁切或重编码。下表时间、EV 为样板初值，旋转为 0°，权重为 1。

|时段|资源页|时间|EV|
|---|---|---|---|
|白天|[Kloofendal 48d Partly Cloudy](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky)|12:00|−0.62|
|黄昏|[Qwantani Dusk 1](https://polyhaven.com/a/qwantani_dusk_1_puresky)|17:30|−1.78|
|夜晚|[Qwantani Night](https://polyhaven.com/a/qwantani_night_puresky)|00:00|−1.65|

下载地址为 `https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/<资源页末段>_2k.hdr`，本地仅移除文件名的 _2k。日图原始太阳峰值高，着色器在运行时先按 EV 换算线性强度，限制高光再插值，夜晚和雨天另衰减。默认背景只绘程序化日月。示例不含第三方月面图，内置月面由程序噪声生成。导出时将用路径加载的 HDR/EXR 纳入工程导出范围。
