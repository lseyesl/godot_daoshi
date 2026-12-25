extends RefCounted
## Dedicated player slots. The game owns the active world, never test scenes.
const AUTO="user://town-auto.bin"
const MANUAL="user://town-manual.bin"
var previous:Dictionary={}
var elapsed:=0.
var idle:=0.
var dirty:=false

func stable(t)->bool:
	if t.inner.age>=0. or t.inner.lowering>0. or t.exploration.rite.active():return false
	if t.survival and (t.survival.fires.count<=0 or t.survival.fires.held>0.):return false
	if t.has_method("can_wait"):
		if t.encounter.active or t.pending_exchange or t.exchange.active or t.book.visible:return false
		if t.umbrella.moving or t.umbrella.beat!=t.umbrella.Beat.IDLE:return false
	return not t.has_meta("director_session")

func stamp(t)->Dictionary:
	var data=t.state.snapshot()
	data["facts"]=t.facts()
	data["imprint"]=t.inner.imprint
	data["night"]=t.clock.is_night()
	if t.survival:data["fire"]=t.survival.fires.snapshot()
	return data

func write(t,path:=AUTO)->Error:
	if not stable(t):return ERR_BUSY
	var err=t.save_game(path+".next")
	if err!=OK:return err
	if FileAccess.file_exists(path):
		err=DirAccess.rename_absolute(path,path+".bak")
		if err!=OK:return err
	err=DirAccess.rename_absolute(path+".next",path)
	if err!=OK:
		if FileAccess.file_exists(path+".bak"):DirAccess.rename_absolute(path+".bak",path)
		return err
	if path==AUTO:
		previous=stamp(t)
		dirty=false
		idle=0.
	return OK

func resume(t,path:=AUTO)->bool:
	for file in [path,path+".bak"]:
		if FileAccess.file_exists(file) and t.load_game(file):
			previous=stamp(t)
			dirty=file!=path or path!=AUTO
			if file!=path and FileAccess.file_exists(path):DirAccess.rename_absolute(path,path+".damaged")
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
	if write(t,path)!=OK and t.survival:t.survival.tell("存档失败，请检查磁盘空间")
