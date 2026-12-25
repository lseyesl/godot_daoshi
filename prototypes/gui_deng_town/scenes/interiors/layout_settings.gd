@tool
extends Resource
## Keys are lot numbers. Lock positions are local (x,z) centres in metres.
@export var styles:Dictionary[int,String]={}
@export var locks:Dictionary[int,Dictionary]={}
