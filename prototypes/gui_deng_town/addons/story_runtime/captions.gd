extends RefCounted
var label:Label
var entries:={}

func show(owner:String,content:String,rank:int):
	entries[owner]=[rank,content]
	refresh()

func clear(owner:String):
	entries.erase(owner)
	refresh()

func reset():
	entries.clear()
	refresh()

func refresh():
	var highest:=-1
	label.text=""
	for value in entries.values():
		if value[0]>=highest:
			highest=value[0]
			label.text=value[1]
