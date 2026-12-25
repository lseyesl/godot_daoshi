extends Resource
## Each goal names its prerequisites and a fact produced by gameplay.
@export var goals:Array[Dictionary] = []
@export var items:Dictionary = {}
@export var required_items:PackedStringArray
@export var optional_goals:PackedStringArray

func tally(owned:Dictionary) -> int:
	var count:=0
	for id in required_items:
		if owned.has(id):count+=1
	return count

func ready(owned:Dictionary) -> bool:
	return tally(owned)==required_items.size()

func can_start(id:String,facts:Dictionary) -> bool:
	for goal in goals:
		if goal.id!=id:continue
		for key in goal.get("needs",[]):
			if not facts.get(key,false) and not optional_goals.has(key):return false
		return not facts.get(id,false)
	return false

func objective(facts:Dictionary) -> String:
	for goal in goals:
		if can_start(goal.id,facts):return goal.text
	return ""

func issues() -> PackedStringArray:
	var errors:=PackedStringArray()
	var ids:={}
	for id in required_items:
		if not items.has(id) or ids.has(id):errors.append("Invalid required item "+id)
		ids[id]=true
	for id in items:
		if not items[id] is Dictionary or not items[id].has_all(["name","note","sound"]):
			errors.append("Incomplete item "+str(id))
	var reachable:={}
	var seen:={}
	for goal in goals:
		if not goal.get("needs",[]) is Array:
			errors.append("Invalid prerequisite list")
			return errors
		if not goal.has_all(["id","text"]) or seen.has(goal.get("id","")) or str(goal.get("id","")).is_empty():
			errors.append("Invalid or duplicate goal")
			continue
		seen[goal.id]=true
	for id in optional_goals:
		if not seen.has(id):errors.append("Unknown optional goal "+id)
	for i in goals.size():
		for goal in goals:
			if goal.has("id") and reachable.has_all(goal.get("needs",[])):reachable[goal.id]=true
	for id in seen:
		if not reachable.has(id):errors.append("Missing prerequisite or cycle at "+id)
	return errors
