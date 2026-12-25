extends RefCounted
## One press authorizes at most one answer, even across target changes.
const HOLD=2.
const GRACE=6.
var enabled:=true
var count:=3
var loans:Array=[]
var charm:=true
var bond:=""
var grace:=0.
var contact:=0.
var held:=0.
var latched:=false
var pending:=""

func snapshot()->Dictionary:
	return {"fires":count,"charm":charm,"bond":bond,"loans":loans.duplicate()}

static func valid(data)->bool:
	if not data is Dictionary or not data.has_all(["fires","charm","bond"]):return false
	var entries=data.get("loans",[])
	if not entries is Array or entries.size()>3:return false
	for id in entries:
		if not id is String or id.is_empty() or id.length()>64 or entries.count(id)!=1:return false
	return data.fires is int and data.fires>=0 and data.fires<=3-entries.size() and data.charm is bool \
		and data.bond is String and data.bond.length()<=64 and (data.fires==3)==data.bond.is_empty()

func restore(data:Dictionary)->bool:
	if not valid(data):return false
	loans=data.get("loans",[]).duplicate()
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

func answer(id:String,down:bool,delta:float,lend:=false)->bool:
	if loans.has(id) or not enabled or not down or id.is_empty() or count==0 or (pending!="" and id!=pending):
		cancel(down)
		return false
	if latched:return false
	pending=id
	held+=delta
	if held+0.000001<HOLD:return false
	cancel(true)
	if lend:loans.append(id)
	count-=1
	bond=id
	if count==0:grace=GRACE
	return true

func missing()->int:
	return 3-count-loans.size()

func recall():
	count+=loans.size()
	loans.clear()
	if count==3:bond=""
	contact=0.
	cancel(true)

func cleanse(refill:=true):
	loans.clear()
	rekindle(refill)

func rekindle(refill:=false):
	count=3-loans.size()
	if refill:charm=true
	bond="" if loans.is_empty() else loans.back()
	contact=0.
	grace=0.
	cancel(true)

func ward()->bool:
	if not charm or missing()==0:return false
	rekindle()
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

# Spend only held fire. Replenishment and loan recall remain independent.
func spend_for_sigil()->bool:
	if not enabled or count<=1 or held>0.:return false
	count-=1
	bond="sigil"
	cancel(true)
	return true
