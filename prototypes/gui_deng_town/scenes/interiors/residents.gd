@tool
extends Resource
## Stable plot IDs. Each recollection stands alone, regardless of visiting order.
const LAYOUT_SETTINGS=preload("layout_settings.tres")
const LOTS={
	2:["watch","更牌","五道更牌，末一道刻着一扇关紧的门。","第五更背面多了一行字：去封门铺，别留门。"],
	4:["dye","染架","靛布底下缝着戏台的班号。","湿布滴下的水，在地上描出半张戏脸。"],
	5:["mill","石磨","磨眼里塞着一张义庄收条。","磨盘没转。收条上却又积了一层白粉。"],
	6:["paper","纸灯","灯里没装灯芯，纸上画着九扇窗。","九扇窗中有一扇亮了。窗里也有人在看灯。"],
	7:["shrine","神主","族谱末页挖去了一个照字。","空着的神主上，有人用指头写了个沈字。"],
	8:["net","浮子","浮子上刻着渡口的船号。","浮子碰了三下，像船挨上了岸。"],
	9:["herbs","药屉","安神散的方子，落款是西巷的绣娘。","药纸内侧缠着一根湿漉漉的红丝。"],
	10:["cradle","摇篮","襁褓里只剩一枚铜铃。","铃舌裹着棉絮，响声却从门外传来。"],
	11:["meal","碗筷","两副碗筷，一副朝着墙。","靠墙的那只碗，底下还有余温。"],
	12:["silk","线轴","线轴压着一张褪色的嫁衣样。","样纸上写着：新娘从水磨那边来。"],
	13:["meal","粗瓷碗","碗底刻着客栈的店号。","碗里映着客栈的房梁，抬头却是自家的屋顶。"],
	14:["cradle","襁褓","布角绣着一个小小的桃字。","桃字被拆了，线头还在往外抽。"],
	15:["stage","戏面","戏单上只写了半出《送女》。","戏面背后写着下半出戏名，《迎魂》。"],
	16:["herbs","药签","每张药签都要用井水煎服。","最后一张改了方子，要用井底的泥。"],
	17:["paper","纸灯","灯骨上缠着旧戏台的票根。","透过灯纸，能看见一排坐满的戏凳。"],
	18:["silk","绣架","针脚停在一只没绣眼的鸳鸯上。","鸳鸯睁开了眼。另一只不见了。"],
	19:["meal","饭碗","碗沿缺了一小块，补过两回。","缺口恰好能拼上门槛下那片瓷。"],
	20:["herbs","药柜","抽屉贴着高巷各家的姓氏。","最下一格是空的，标签却写着我的名。"],
	21:["cradle","摇篮","木栏上留着一排细牙印。","牙印一直延到横梁上。"],
	22:["silk","红线","剪断的红线头打了个死结。","结的另一头从隔壁的药屉里穿出来。"],
	23:["net","旧网","网眼里夹着染坊的蓝布。","蓝布上浮出一句话：别往下游找。"],
	24:["paper","白灯","灯纸是渡口的旧船票糊的。","每一张票，都盖着今日的戳。"],
	25:["herbs","药屉","只有装朱砂的格子上了锁。","锁眼里落出一小撮香灰。"],
	26:["meal","木箸","两根筷子长短差了半寸。","短的那根末端，又多出一圈齿印。"],
	27:["cradle","童被","童被的内衬缝着平安符。","符上写着：若来寻我，莫应第二声。"],
	28:["silk","织架","经线上串着半截井绳。","井绳是湿的，有人还在底下拽。"],
	29:["paper","纸灯","灯罩上贴着一张寻人帖。","寻人帖上画的是我刚进镇时的道袍。"],
	31:["mortuary","引魂牌","牌上记着九名领棺人，没记死者。","九个名字都被划去，只留下封门铺三个字。"],
	32:["stage","旧戏面","面具边写着替角二字。","闻见油彩味了。有人在耳边催我上场。"],
	33:["meal","空碗","碗里留着一圈干透的茶渍。","茶渍倒映出祠堂的长明灯。"],
	34:["herbs","药柜","抽屉的铜环磨得发亮。","隔着木板，有人从里面拉了拉铜环。"],
	35:["net","鱼网","坠子是用碎铜钱串成的。","铜钱上全是背面，一张人脸也照不出。"],
	36:["cradle","木摇篮","有人把更牌藏在摇篮底下。","牌上只剩四道刻痕。第五道去哪了？"],
	37:["paper","路灯","灯上画了一条通往旧寺的路。","那条路转了三次弯，终点还是这扇门。"],
	38:["mill","磨盘","磨盘上的刻槽全朝着河的方向。","槽里渗出水，逆着刻痕往高处走。"],
	39:["net","沉网","网底压着一片旧木牌。","水痕退去，木牌上露出义庄的印记。"],
	40:["meal","小饭桌","桌面留着三只碗的旧印。","少的那只碗，在桌底轻轻磕了一下。"],
	41:["dye","蓝布","布上缝了七个相同的袖口。","每只袖口里，都别着一张返乡的船票。"],
	42:["shrine","小祠","供桌上摆的全是无名牌。","从侧面看，每块牌都刻着同一个日子。"],
	43:["paper","引路灯","灯下压着客栈的房单，写着十三。","纸上显出一行小字：房门在墙后。"],
	44:["silk","织机","木梭上缠着一截白麻。","麻线穿过墙去，另一头系在神主上。"],
	45:["herbs","药屉","里面存着退热的薄荷叶。","叶片下有一张孩子画的桥。桥下站满了人。"],
	46:["watch","更牌","木牌背面刻着上坡的石级。","石级尽头多了一道门，门后还是石级。"],
	47:["net","渔网","网绳勒着一把水磨的钥匙。","钥匙孔里传来水轮转动的声音。"],
	48:["net","补网梭","竹梭上还绕着半圈麻线，网眼只补了一半。","梭子轻轻一跳，湿麻线从桌沿垂到地上。"],
	49:["meal","粗瓷碗","碗底压着一张渡船的旧票。","碗里浮着半张船票，桌上却是干的。"],
	50:["meal","凉茶","茶碗扣在桌上，碗底朝着镇口。","茶碗已翻了过来，水里映着一个背着包袱的人。"],
}

const TYPES={"watch":"更牌","dye":"染架","mill":"石磨","paper":"纸灯","shrine":"神主","net":"渔网","herbs":"药柜","cradle":"摇篮","meal":"饭桌","silk":"织架","stage":"戏面","mortuary":"引魂牌"}
const LINKS=[[2,36,46,3],[4,15,17,32,41],[5,31,39,47],[9,22,12,18,44],[7,42,33],[6,29,43,1],[8,23,24,35]]
@export var edits:Dictionary={}

static func valid(value)->bool:
	if not value is Array or value.size()!=4:return false
	for field in value:
		if not field is String or field.strip_edges().is_empty() or "\n" in field or "\r" in field:return false
	return (TYPES.has(value[0]) or value[0] in PROPS) and value[1].length()<=16 and value[2].length()<=40 and value[3].length()<=40

func row(id:int)->Array:
	if not LOTS.has(id):return []
	var result=edits.get(id)
	return (result if valid(result) else LOTS[id]).duplicate()

# Only single-mesh props audited for the existing rear-right interaction slot.
const PROPS=["barrel","crate","ledger","letter","vase","lantern","stool",
	"prop_bamboo_fish_trap","prop_ceramic_jar","prop_grain_sack","prop_incense_burner",
	"prop_oil_lamp","prop_wash_basin","prop_woven_basket"]
const MODES=["仅察看","首次察看","白天首次","夜间首次"]
@export var metadata_by_id:Dictionary={}

static func home_id(lot:int)->String:
	return "home/%02d"%lot

static func asset_id(key:String)->String:
	return ("trace/" if TYPES.has(key) else "parts/")+key

func info(uid:String)->Dictionary:
	var value=metadata_by_id.get(uid)
	if value is Dictionary and valid_info(value):return value.duplicate()
	return {"tags":"","story":"","mode":0}

static func valid_info(value:Dictionary)->bool:
	if value.size()!=3 or not value.get("tags") is String or not value.get("story") is String:return false
	if not value.get("mode") is int or value.mode<0 or value.mode>=MODES.size():return false
	if value.tags.length()>96 or "\n" in value.tags or "\r" in value.tags:return false
	if value.story.is_empty():return value.mode==0
	if value.story.length()>48:return false
	for c in value.story:
		if not "abcdefghijklmnopqrstuvwxyz0123456789_-.".contains(c):return false
	return true

func entry(lot:int,seen:int,night:bool)->String:
	var cfg=info(home_id(lot))
	if not valid_info(cfg):return ""
	match cfg.mode:
		1:if seen==0:return cfg.story
		2:if not night and not (seen & 1):return cfg.story
		3:if night and not (seen & 2):return cfg.story
	return ""
