extends RefCounted
## The diagnostic viewport belongs to the capture, never to a saved scene.
const NAMES=["Beauty","Base","Roughness","Wetness","Moss","Contact","Material","Part","Normal",
	"AO","Lighting","Wireframe","Overdraw","Collision","Canopy LOD","Object"]
const VIEWPORT={10:Viewport.DEBUG_DRAW_LIGHTING,11:Viewport.DEBUG_DRAW_WIREFRAME,12:Viewport.DEBUG_DRAW_OVERDRAW}

static func apply(tree,scene,mode:int):
	if mode in VIEWPORT:
		tree.root.debug_draw=VIEWPORT[mode]
	elif mode==14:
		var levels=[]
		for tint in ["20b6af","97ca68","f39d3c","ba7bb7"]:
			var overlay=StandardMaterial3D.new()
			overlay.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			overlay.albedo_color=Color(tint)
			levels.append(overlay)
		for model in scene.hillside.forest._trees:
			model.material_override=levels[model.get_meta("level")]
	elif mode==15:
		var count=1
		var paths={}
		for node in scene.find_children("*","GeometryInstance3D",true,false):
			if not (node is MeshInstance3D or node is MultiMeshInstance3D):continue
			if not node.is_visible_in_tree():continue
			var overlay=StandardMaterial3D.new()
			overlay.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			overlay.albedo_color=Color.from_hsv(fposmod(count*.61803399,1.),.76,.63+.35*(count%7)/6.)
			node.material_override=overlay
			paths[str(count)]={"node":str(node.get_path()),"colour":overlay.albedo_color.to_html(false)}
			count+=1
		return paths
	return {}
