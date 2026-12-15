@tool
extends Resource
class_name DayNightPanorama
## File paths keep unused 2K images off the GPU.
@export_file("*.hdr","*.exr") var path:String
@export_range(0.,24.,.01) var time:=12.
@export_range(-180.,180.) var rotation:=0.
@export_range(-12.,8.,.05) var ev:=0.
@export_range(0.,1.) var weight:=1.

func tuning():
	return Vector3(rotation/360.,pow(2.,ev),weight)

func available():
	return weight>0. and not path.is_empty() and ResourceLoader.exists(path,"Texture2D")
