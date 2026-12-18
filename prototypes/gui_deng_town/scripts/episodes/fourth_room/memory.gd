extends RefCounted
## Only knowledge survives. No quest inventory, temporary location or actor state.
enum { UNKNOWN, INVITED, DOOR, ACCOUNT, PROMISE }
const KEY="fourth_room"
const NEXT={UNKNOWN:"keeper",INVITED:"pane",DOOR:"book",ACCOUNT:"promise"}

static func valid(memory:Dictionary)->bool:
	var value=memory.get(KEY,UNKNOWN)
	return value is int and value>=UNKNOWN and value<=PROMISE

static func stage(memory:Dictionary)->int:
	return memory.get(KEY,UNKNOWN)

static func learn(memory:Dictionary,source:String)->bool:
	var value=stage(memory)
	if not NEXT.has(value) or NEXT[value]!=source:return false
	memory[KEY]=value+1
	return true
