extends RefCounted
## Only permanent world signs. Preserve the authored reading direction,
## label bounds, lighting and visibility rules. No HUD or clue substitution.
const FACES={
	"ink":preload("res://assets/type/boards/ink.ttf"),
	"stage":preload("res://assets/type/boards/stage.ttf"),
	"shop":preload("res://assets/type/boards/shop.ttf"),
	"hand":preload("res://assets/type/boards/hand.ttf"),
	"stone":preload("res://assets/type/boards/stone.otf"),
}
# [face, ink or gilding, scale relative to the original lettering]
const BOARDS={
	"歸 燈 鎮":["stone","e1be78",1.02],
	"歸\n燈\n鎮":["stone","403c36",1.0],
	"歸 燈 客 棧":["ink","f1c67d",1.0],
	"旧戏台":["stage","ffd487",1.14],
	"出将":["stage","efc680",1.08],
	"入相":["stage","efc680",1.08],
	"纸扎铺":["hand","e3d6bc",1.15],
	"渡口":["hand","e2c996",1.12],
	"水磨坊":["stage","e8c78c",1.04],
	"沈氏祠":["stone","d8ae69",1.0],
	"义庄":["stone","cec8b1",1.0],
	"药材铺":["shop","e5d8a2",1.04],
	"戏衣铺":["shop","f0b999",1.05],
	"山\n神":["ink","d4b277",1.04],
	"閣 經 藏":["stone","cfa965",1.0],
	"岸 是 頭 回":["ink","d9b778",1.08],
	"邊 無 海 苦":["ink","d9b778",1.08],
}

static func dress(host:Node):
	for label:Label3D in host.find_children("*","Label3D",true,false):
		if not BOARDS.has(label.text):continue
		var style=BOARDS[label.text]
		label.font=FACES[style[0]]
		label.modulate=Color(style[1])
		label.font_size=roundi(label.font_size*style[2])
		if label.text=="歸 燈 客 棧":
			# A lacquer insert covers the old prop's raised imitation strokes.
			var inset=MeshInstance3D.new()
			var panel=BoxMesh.new()
			panel.size=Vector3(1.24,.26,.026)
			var lacquer=StandardMaterial3D.new()
			lacquer.albedo_color=Color("38231e")
			panel.material=lacquer
			inset.mesh=panel
			label.add_child(inset)
			inset.position=Vector3(0,0,-.022)
