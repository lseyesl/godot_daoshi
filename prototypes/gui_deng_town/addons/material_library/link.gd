@tool
extends Node
## Each slot leases one entry. Never remove a reference that was already present.
@export_storage var slot:String
@export_storage var field_path:NodePath:
	set(value):
		if field_path==value:return
		release()
		field_path=value
		if is_inside_tree():connect_field.call_deferred()

static var leases:={}
var field:Node
var material:ShaderMaterial

func _enter_tree():
	connect_field.call_deferred()

func _exit_tree():
	release()

func _notification(what):
	if what==NOTIFICATION_EDITOR_PRE_SAVE:release()
	if what==NOTIFICATION_EDITOR_POST_SAVE:connect_field.call_deferred()

static func clear_maps(mat:ShaderMaterial):
	for prop in ["zones","pools","field_inverse","weather_data","extent","mode","surface_water","rainfall"]:
		mat.set_shader_parameter(prop,null)

func connect_field():
	if not is_inside_tree() or material:return
	var target=get_parent()
	var mat=target.get_surface_override_material(int(slot)) if slot.is_valid_int() else target.get(slot)
	if not mat is ShaderMaterial or not mat.has_meta("ml_id"):return
	var next=get_node_or_null(field_path)
	if not next or not next.has_signal("baked") or not "materials" in next:
		clear_maps(mat)
		return
	field=next
	material=mat
	var id=[field.get_instance_id(),material.get_instance_id()]
	if not leases.has(id):
		var owned:bool=not field.materials.has(mat)
		leases[id]=[0,owned]
		if owned:
			field.materials.append(mat)
			if field.has_method("_bind") and field.get("mask"):field.call("_bind")
			elif field.has_method("_schedule"):field.call("_schedule")
	leases[id][0]+=1
	field.tree_exiting.connect(release)

func release():
	if not material:return
	if is_instance_valid(field):
		if field.tree_exiting.is_connected(release):field.tree_exiting.disconnect(release)
		var id=[field.get_instance_id(),material.get_instance_id()]
		leases[id][0]-=1
		if leases[id][0]==0:
			if leases[id][1]:
				field.materials.erase(material)
				clear_maps(material)
			leases.erase(id)
	material=null
	field=null
