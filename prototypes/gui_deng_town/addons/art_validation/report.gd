extends RefCounted

var issues := []
var cards := ""
var metrics := {}
var thresholds := {"draw_growth":.10,"primitive_growth":.10,"gray_change":8.}
const FIELDS := ["camera","hour","fov","debug","size","renderer","adapter","engine"]
const COUNTERS := ["draw_calls","primitives"]

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

static func write(path: String, content: String) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		return false
	file.store_string(content)
	file.flush()
	return file.get_error()==OK

static func mismatch(a: Dictionary, b: Dictionary) -> String:
	for field in FIELDS:
		if not a.has(field) or not b.has(field) or a[field]!=b[field]:
			return field
	return ""

static func valid(image: Image, size: Array) -> bool:
	if not image or image.is_empty() or size.size()!=2 or image.get_width()!=int(size[0]) or image.get_height()!=int(size[1]):
		return false
	var gray := image.duplicate() as Image
	gray.convert(Image.FORMAT_L8)
	var data := gray.get_data()
	var low := 255
	var high := 0
	for pixel in data:
		low = mini(low,pixel)
		high = maxi(high,pixel)
		if high-low>=3:
			return true
	return false

static func compare(old: Image, current: Image, path: String) -> float:
	var size := current.get_size()
	var pair := Image.create(size.x*2,size.y,false,Image.FORMAT_RGB8)
	for frame in [old,current]:
		frame.convert(Image.FORMAT_RGB8)
		pair.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i.ZERO if frame==old else Vector2i(size.x,0))
		frame.convert(Image.FORMAT_L8)
	var a := old.get_data()
	var b := current.get_data()
	var total := 0
	for i in a.size():
		var diff := absi(a[i]-b[i])
		total += diff
		b[i] = mini(255,diff*4)
	var delta := Image.create_from_data(size.x,size.y,false,Image.FORMAT_L8,b)
	if pair.save_jpg(path+"-pair.jpg",.94)!=OK or delta.save_png(path+"-delta.png")!=OK:
		return -1.
	return float(total)/a.size()

func flag(id: String, message: String) -> void:
	issues.append({"type":"画面","object":id,"detail":message})

func inspect(folder: String, baseline: String, id: String, row: Dictionary, old: Dictionary) -> void:
	if not id.is_valid_filename() or not id.replace("-","_").is_valid_identifier():
		flag(id,"机位名称无效")
		return
	var image := Image.load_from_file(folder.path_join(id+".png"))
	if not valid(image,row.get("size",[])) or int(row.get("draw_calls",0))<=0 or int(row.get("primitives",0))<=0:
		flag(id,"图像缺失、空白、尺寸异常或统计无效")
		return
	var stats := {}
	var summary := ""
	var preview := id+".png"
	var links := ""
	if not baseline.is_empty():
		var field := mismatch(old,row)
		if old.has("process_renderCPU_GPU_ms")!=row.has("process_renderCPU_GPU_ms"):
			field = "profile"
		if field!="":
			flag(id,"不可比，缺失或不匹配的字段 "+field)
			return
		var previous := Image.load_from_file(baseline.path_join(id+".png"))
		if not valid(previous,row.size):
			flag(id,"基准图像无效")
			return
		var change := compare(previous,image,folder.path_join(id))
		if change<0.:
			flag(id,"无法写入对照图")
			return
		stats.gray_change = change
		if change>thresholds.gray_change:
			flag(id,"平均灰度差超过阈值 %.2f"%change)
		preview = id+"-pair.jpg"
		links = '<a href="'+id+'-delta.png">差异 ×4</a> · <a href="'+id+'.png">本次原图</a>'
		summary = "平均灰度差 %.2f · "%change
	for field in COUNTERS:
		var count := int(row[field])
		var label := "绘制调用" if field=="draw_calls" else "图元"
		summary += label+" "
		if not baseline.is_empty():
			var before := int(old.get(field,0))
			if before<=0:
				flag(id,"基准统计无效 "+field)
				return
			var growth := float(count)/before-1.
			stats[field+"_growth"] = growth
			if growth-0.000001>(thresholds.draw_growth if field=="draw_calls" else thresholds.primitive_growth):
				flag(id,label+" 增长 %.1f%%"%(growth*100.))
			summary += "%d → %d (%+.1f%%)　"%[before,count,growth*100.]
		else:
			summary += str(count)+"　"
	if row.has("process_renderCPU_GPU_ms"):
		var medians := []
		for k in 3:
			var values := []
			for sample in row.process_renderCPU_GPU_ms:
				values.append(sample[k])
			values.sort()
			if values.size()>0:
				medians.append(values[values.size()/2])
		if medians.size()==3:
			stats.median_ms = medians
			summary += "<br>帧处理 / 渲染 CPU / GPU 中位数 %.2f / %.2f / %.2f ms"%medians
	metrics[id] = stats
	cards += '<article><h2>'+id+'</h2><p>'+summary+'</p><a href="'+preview+'"><img src="'+preview+'"></a>'+links+'</article>'

func finish(folder: String, baseline: String, geometry, expected: int) -> bool:
	issues = geometry.issues.duplicate()
	cards = ""
	metrics.clear()
	if geometry.counts.is_empty():
		flag("覆盖","没有执行几何检查")
	var log_path := folder.path_join("capture.log")
	if FileAccess.file_exists(log_path):
		for line in FileAccess.get_file_as_string(log_path).split("\n"):
			if "ERROR:" in line:
				flag("运行错误",line)
	var rows := read(folder.path_join("views.json"))
	var previous := read(baseline.path_join("views.json")) if baseline!="" else {}
	if rows.is_empty() or rows.size()!=expected:
		flag("机位","截图不完整，预期 %d 张，得到 %d 张"%[expected,rows.size()])
	if baseline!="" and (previous.size()!=rows.size() or not previous.has_all(rows.keys())):
		flag("基准","两次机位和时段集合不一致")
	for id in rows:
		inspect(folder,baseline,id,rows[id],previous.get(id,{}))
	var heading := "需复核" if issues else ("基准已生成" if baseline=="" else "自动检查通过")
	var page := """<!doctype html><html lang="zh"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>技术美术验收</title><style>body{background:#111b20;color:#dce8e6;font:16px/1.65 system-ui;margin:4% auto;padding:0 4%;max-width:1420px}h1,a{color:#91d3c4}h2{margin:0}article{background:#1b282e;padding:20px;margin:24px 0;border-radius:8px}img{width:100%;display:block;margin:12px 0}li{color:#ffc38e}</style><h1>技术美术验收 · """
	page += heading+"</h1><p>%d 张画面 · %d 个问题</p>"%[rows.size(),issues.size()]
	if not rows.is_empty():
		var first = rows.values()[0]
		page += str(first.get("adapter","")).xml_escape()+" · "+str(first.get("renderer","")).xml_escape()
	page += "<p>采样统计仅代表本次设备。0 ms 可能表示计时不可用。几何检查限于已登记的采样点与投影。</p>"
	page += "<p>检查次数　"+str(geometry.counts).xml_escape()+"</p>"
	if baseline!="":
		page += "<p>左图为基准，右图为本次。灰度差范围 0–255。画面均值无法排除小范围异常。</p>"
	for item in issues.slice(0,100):
		page += "<li>"+str(item).xml_escape()+"</li>"
	page += cards+"</html>"
	var result := {"ok":issues.is_empty(),"baseline":baseline,"checks":geometry.counts,"issues":issues,"metrics":metrics,"thresholds":thresholds}
	if not write(folder.path_join("index.html"),page) or not write(folder.path_join("result.json"),JSON.stringify(result,"\t")):
		return false
	return issues.is_empty()
