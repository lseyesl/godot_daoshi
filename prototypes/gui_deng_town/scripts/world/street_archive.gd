extends RefCounted
## A catalog owns only the common skyline and wall occluder. Near meshes live
## in separate resources, referenced by path so loading a proxy never pins them.
const ROOT := "res://assets/street_runtime"
const VERSION := 1
const INPUTS := [
	"scripts/world/lantern_walk.gd", "scripts/world/inn_influence.gd",
	"scenes/parts/joinery/opera_stage.gd", "scenes/parts/joinery/yard_work.gd",
	"scenes/parts/props/awning.res", "scenes/parts/props/awning.tscn",
	"scripts/world/paving_contacts.gd", "scripts/world/old_streets.gd", "scripts/world/landscape_builder.gd",
	"scripts/world/valley.gd", "scripts/world/street_profile.gd", "scripts/world/baked_roads.gd",
	"scripts/runtime/town_setup.gd", "scripts/runtime/baked_static.gd",
	"addons/environment_materials/weather.gd", "addons/procedural_paths/street.gd",
	"scenes/world/town/inn_quarter.tscn", "scenes/world/temple/ruined_temple.tscn",
	"scenes/interiors/footprint.gd", "scenes/parts/joinery/street_roof.gd",
	"scenes/parts/joinery/timber.gd", "scenes/parts/joinery/frontage.gd",
	"scenes/parts/joinery/door.gd", "scenes/parts/joinery/window.gd",
	"scenes/parts/joinery/door.tscn", "scenes/parts/joinery/window.tscn",
	"terrain/plan.gd", "terrain/terraces.gd", "terrain/landform.gd", "terrain/north_lake.gd",
	"terrain/foothills.gd", "terrain/foothills.tscn",
]

static func folder(terrain:bool)->String:
	return ROOT+("/terrain" if terrain else "/fallback")

static func fingerprint()->String:
	# Editor and CI have the source files. A release contains compiled scripts
	# and converted scenes, so check their sources before creating the pack.
	var files:=PackedStringArray(INPUTS)
	for dir in ["terrain/regions","scenes/parts/structure","scenes/parts/roofing","scenes/temple_parts"]:
		for name in DirAccess.get_files_at("res://"+dir):
			if name.get_extension() in ["tscn","res"]:files.append(dir+"/"+name)
	var checks:=PackedStringArray()
	for path in files:
		var digest:=FileAccess.get_sha256("res://"+path)
		if digest.is_empty():return ""
		checks.append(digest)
	return "".join(checks).sha256_text()

static func read(terrain:bool,compact:bool)->Dictionary:
	var path:=folder(terrain)+"/catalog.res"
	if "--procedural-town" in OS.get_cmdline_user_args() or not ResourceLoader.exists(path):return {}
	var archive:=ResourceLoader.load(path,"Resource")
	if not archive:return {}
	var data:Dictionary=archive.get_meta("street",{})
	if data.get("version")!=VERSION or data.get("terrain")!=terrain:return {}
	if FileAccess.file_exists("res://terrain/plan.gd") and data.get("source")!=fingerprint():
		push_warning("Street sources changed. Rebuild with tools/bake_streets.gd. Using live geometry.")
		return {}
	if not data.get("walls") is ArrayOccluder3D or data.get("cells",[]).is_empty():return {}
	if data.get("approaches",{}).size()!=47 or data.get("aged",{}).size()!=48:return {}
	for cell in data.cells:
		if not cell.proxy is ArrayMesh:return {}
		var near:String=cell.xr if compact else cell.full
		if not near.is_empty() and not ResourceLoader.exists(near):
			push_warning("Missing street detail "+near+"; using live geometry.")
			return {}
	return data

static func mount(quarter,compact:bool):
	var blocker:=OccluderInstance3D.new()
	blocker.name="SolidWalls"
	blocker.occluder=quarter.baked.walls
	quarter.add_child(blocker)
	for cell in quarter.baked.cells:
		var part:=MeshInstance3D.new()
		part.name=cell.name
		part.mesh=cell.proxy
		part.custom_aabb=cell.xr_bounds if compact else cell.bounds
		part.set_meta("distant_tiles",cell.proxy)
		var near:String=cell.xr if compact else cell.full
		if near.is_empty():part.set_meta("full_tiles",cell.proxy)
		else:part.set_meta("full_path",near)
		if cell.roof:quarter.add_shadow(part,cell.proxy)
		quarter.add_child(part)
