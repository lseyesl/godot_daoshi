@tool
extends Resource
class_name MLMaterialPreset

@export var id: String
@export var title: String
@export var category: String = "自定义"
@export var tags: String
@export var source: String
@export var albedo: Texture2D
@export var normal_gl: Texture2D
@export var roughness: Texture2D
@export var parameters: Dictionary

func channels() -> String:
	if parameters.get("kind")==3:return "程序化青瓦 · 无外部贴图"
	var result:=PackedStringArray()
	for key in ["albedo","normal_gl","roughness"]:
		var tex:Texture2D=get(key)
		var label:String={"albedo":"基础色","normal_gl":"GL 法线","roughness":"粗糙度"}[key]
		var fallback:String={"albedo":"色调","normal_gl":"平面法线","roughness":"标量"}[key]
		result.append(label+(" %d×%d"%[tex.get_width(),tex.get_height()] if tex else " 缺失 → "+fallback))
	return "  /  ".join(result)
