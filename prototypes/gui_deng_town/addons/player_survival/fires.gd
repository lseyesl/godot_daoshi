extends RefCounted
## One press authorizes at most one answer, even across target changes.
const HOLD=2.
const GRACE=6.
var enabled:=true
var count:=3
var charm:=true
var bond:=""
var grace:=0.
var contact:=0.
var held:=0.
var latched:=false
var pending:=""

func snapshot()->Dictionary:
	return {"fires":count,"charm":charm,"bond":bond}

static func valid(data)->bool:
	return data is Dictionary and data.has_all(["fires","charm","bond"]) \
		and data.fires is int and data.fires>=0 and data.fires<=3 and data.charm is bool \
		and data.bond is String and data.bond.length()<=64 and (data.fires==3)==data.bond.is_empty()

func restore(data:Dictionary)->bool:
	if not valid(data):return false
	count=data.fires
	charm=data.charm
	bond=data.bond
	contact=0.
	grace=GRACE if count==0 else 0.
	cancel(true)
	return true

func cancel(down:bool):
	held=0.
	pending=""
	latched=down

func answer(id:String,down:bool,delta:float)->bool:
	if not enabled or not down or id.is_empty() or count==0 or (pending!="" and id!=pending):
		cancel(down)
		return false
	if latched:return false
	pending=id
	held+=delta
	if held<HOLD:return false
	cancel(true)
	count-=1
	bond=id
	if count==0:grace=GRACE
	return true

func cleanse(refill:=true):
	count=3
	if refill:charm=true
	bond=""
	contact=0.
	grace=0.
	cancel(true)

func ward()->bool:
	if not charm or count==3:return false
	cleanse(false)
	charm=false
	return true

func danger(active:bool,touching:bool,dt:float)->bool:
	if not enabled or not active or count>0:
		contact=0.
		return false
	if grace>0.:
		grace=maxf(0.,grace-dt)
		contact=0.
		return false
	contact=contact+dt if touching else 0.
	return contact>=2.5
