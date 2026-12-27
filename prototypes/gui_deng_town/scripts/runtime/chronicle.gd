extends RefCounted
## Dedicated player slots. The game owns the active world, never test scenes.
const Save=preload("res://story/save.gd")
const AUTO="user://town-auto.bin"
const MANUAL="user://town-manual.bin"
var previous:Dictionary={}
var elapsed:=0.
var idle:=0.
var dirty:=false
var damaged:Dictionary={}

func stable(t)->bool:
	if Save.busy(t):return false
	if t.survival and (t.survival.fires.count<=0 or t.survival.fires.held>0.):return false
	if t.has_method("can_wait"):
		if t.encounter.active or t.pending_exchange or t.exchange.active or t.book.visible:return false
		if t.umbrella.moving or t.umbrella.beat!=t.umbrella.Beat.IDLE:return false
	return not t.has_meta("director_session")

func stamp(t)->Dictionary:
	var data=t.state.snapshot()
	data["progress"]=Save.milestones(t)
	data["night"]=t.clock.is_night()
	if t.survival:data["fire"]=t.survival.fires.snapshot()
	return data

func write(t,path:=AUTO)->Error:
	if not stable(t):return ERR_BUSY
	var err=_rotate(t,path)
	if err==OK and path==AUTO:_mark_saved(stamp(t))
	return err

func _mark_saved(data:Dictionary):
	previous=data
	dirty=false
	idle=0.

func _rotate(t,path:String)->Error:
	var err=t.save_game(path+".next")
	if err!=OK:return err
	# Do not promote a damaged primary over the only usable copy, even if
	# moving it aside failed (e.g. the quarantine name is a directory).
	var rotated=FileAccess.file_exists(path) and not damaged.has(path)
	if rotated:
		err=DirAccess.rename_absolute(path,path+".bak")
		if err!=OK:return err
	err=DirAccess.rename_absolute(path+".next",path)
	if err!=OK:
		if rotated:DirAccess.rename_absolute(path+".bak",path)
		return err
	damaged.erase(path)
	return OK

func resume(t,path:=AUTO)->bool:
	for file in [path,path+".bak"]:
		if FileAccess.file_exists(file) and t.load_game(file):
			_mark_saved(stamp(t))
			elapsed=0.
			dirty=file!=path or path!=AUTO
			damaged.erase(path)
			if file!=path and FileAccess.file_exists(path):
				if DirAccess.rename_absolute(path,path+".damaged")!=OK:damaged[path]=true
			if file!=path and t.survival:t.survival.tell("原档损坏，已恢复上一份存档")
			return true
	return false

func tick(t,delta:float,path:=AUTO):
	elapsed+=delta
	idle+=delta
	if elapsed<1.:return
	elapsed=0.
	if not stable(t):return
	var now=stamp(t)
	if not dirty and now==previous and idle<90.:return
	# The caller may override the automatic path. A manual write must never
	# acknowledge pending automatic changes, even if it uses a custom slot.
	if _rotate(t,path)==OK:
		_mark_saved(now)
	elif t.survival:
		t.survival.tell("存档失败，请检查磁盘空间")
