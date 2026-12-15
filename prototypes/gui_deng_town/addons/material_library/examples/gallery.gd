extends "../studio.gd"
const Collection=preload("../library.gd")
var library=Collection.new()

func _ready():
	super._ready()
	camera.size=5.95
	orbit(0.)
	var title_font:=SystemFont.new()
	title_font.font_names=PackedStringArray(["Noto Serif CJK SC","Songti SC","SimSun"])
	for i in 8:
		var p=library.presets[Lib.BUILTINS[i]]
		var at:=Vector3((i%4-1.5)*2.32,1.74-3.*floorf(i/4.),0)
		model(library.get_material(p.id),0,at)
		for line in 2:
			var label:=Label3D.new()
			label.font=title_font
			label.text=p.title if not line else p.id
			label.position=at+Vector3.DOWN*(1.22+line*.24)
			label.pixel_size=.005
			label.font_size=41 if not line else 29
			label.modulate=Color("f4daaa") if not line else Color("c8cdcb")
			label.outline_size=2
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			add_child(label)
