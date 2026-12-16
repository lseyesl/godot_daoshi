@tool
extends Resource

const Homes=preload("res://scenes/interiors/residents.gd")
const PHASES=["不限时辰","白天","夜间"]
const EFFECTS=["保持原状","灯火摇曳","青色冷光","红烛返照"]
const GHOSTS={"":"无","PaperArtisan":"纸扎女匠","FerryWorker":"渡口船工","TempleKeeper":"旧寺守殿人","InnkeeperSpawn":"桥头掌柜"}
@export var stories:Array=[]

static func step(lot:int,homes)->Dictionary:
	return {"lot":lot,"asset":Homes.asset_id(homes.row(lot)[0]),"phase":0,"ghost":"","effect":0,"text":""}

static func line_ok(value,limit:int)->bool:
	return value is String and value.strip_edges()!="" and value.length()<=limit and not ("\n" in value or "\r" in value)

static func validate(list:Array,homes)->String:
	var ids={}
	var occupied={}
	for item in list:
		if not item is Dictionary or not item.has_all(["id","title","enabled","steps","ending"]):return "故事字段缺失"
		if not item.enabled is bool or not Homes.valid_info({"tags":"","story":item.id,"mode":1}):return "请填写剧情 ID，仅可用小写英文、数字、点、横线和下划线"
		if ids.has(item.id):return "剧情 ID 重复  "+item.id
		ids[item.id]=true
		if not line_ok(item.title,20) or not line_ok(item.ending,40):return item.id+"  请填写标题和结局（最多 20 / 40 字）"
		if not item.steps is Array or item.steps.is_empty():return item.id+" 缺少调查步骤"
		for i in item.steps.size():
			var s=item.steps[i]
			var prefix="%s · 第 %d 步  "%[item.title,i+1]
			if not s is Dictionary or not s.has_all(["lot","asset","phase","effect","ghost","text"]):return prefix+"缺少字段"
			if not s.lot is int or not Homes.LOTS.has(s.lot):return prefix+"住宅不可调查"
			if not s.phase is int or s.phase<0 or s.phase>=PHASES.size() or not s.effect is int or s.effect<0 or s.effect>=EFFECTS.size():return prefix+"时辰或环境无效"
			if not s.ghost is String or not GHOSTS.has(s.ghost) or (s.ghost!="" and s.phase!=2):return prefix+"显灵需要夜间"
			if not line_ok(s.text,40):return prefix+"请填写线索（最多 40 字）"
			if item.enabled and s.asset!=Homes.asset_id(homes.row(s.lot)[0]):return prefix+"物件已变化，请重新选择住宅"
			if not item.enabled:continue
			var cfg=homes.info(Homes.home_id(s.lot))
			if cfg.mode and cfg.story!=item.id:return prefix+"该户已有入口 "+cfg.story
			if cfg.mode>=2 and s.phase!=cfg.mode-1:return prefix+"与住户入口时段不符"
			for phase in [1,2]:
				if s.phase and s.phase!=phase:continue
				var key=Vector2i(s.lot,phase)
				if occupied.has(key) and occupied[key]!=item.id:return prefix+"与已启用故事冲突 "+occupied[key]
				occupied[key]=item.id
	return ""

# A changed route must not silently turn an old checkpoint into a different ending.
static func signature(item:Dictionary)->String:
	return JSON.stringify(item.steps,"",true).sha256_text()
