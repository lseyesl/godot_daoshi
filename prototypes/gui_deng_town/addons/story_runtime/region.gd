extends RefCounted
## One local volume, shared by camera, sound, lights and story entrances.
var anchor:Node3D
var bounds:AABB
var followers:={}
var grade:Array=[]
var grade_center:Vector3
var grade_extent:Vector3
var previous:Transform3D

func _init(node:Node3D,box:AABB):
	anchor=node
	bounds=box

func contains(world:Vector3) -> bool:
	return bounds.has_point(anchor.to_local(world))

func follow(node:Node3D,local:Transform3D):
	followers[node]=local
	node.global_transform=anchor.global_transform*local

func bind_grade(zone:Array,center:Vector3):
	grade=zone
	grade_center=center
	grade_extent=zone[1]
	refresh(true)

func refresh(force:=false):
	if not force and previous==anchor.global_transform:return
	previous=anchor.global_transform
	for node in followers.keys():
		if is_instance_valid(node):node.global_transform=previous*followers[node]
		else:followers.erase(node)
	if not grade.is_empty():
		grade[0]=previous*grade_center
		grade[1]=(Transform3D(previous.basis,Vector3.ZERO)*AABB(-grade_extent,2.*grade_extent)).size*.5
