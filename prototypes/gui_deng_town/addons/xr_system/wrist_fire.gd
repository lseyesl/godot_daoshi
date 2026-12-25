extends MeshInstance3D
## One transparent draw, anchored to the actual wrist rather than the aim ray.
var state:=Vector2i(-1,-1)
var ink:=ShaderMaterial.new()

func _init():
	name="WristFire"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var strip=QuadMesh.new()
	strip.size=Vector2(.081,.0405)
	mesh=strip
	extra_cull_margin=.08
	ink.shader=preload("yang_fire.gdshader")
	ink.set_shader_parameter("glyph",preload("yang_fire.svg"))
	material_override=ink
	hide()

func display(fires,anchor:Vector3):
	visible=fires.enabled
	if not visible:return
	if position!=anchor:position=anchor
	var next=Vector2i(fires.count,fires.loans.size())
	if state==next:return
	state=next
	ink.set_shader_parameter("lit",state.x)
	ink.set_shader_parameter("lent",state.y)
