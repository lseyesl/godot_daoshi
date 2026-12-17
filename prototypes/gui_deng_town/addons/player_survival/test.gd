extends SceneTree
const Fires=preload("fires.gd")
func _initialize():
	var s=Fires.new()
	assert(not s.answer("a",true,1.))
	assert(not s.answer("b",true,2.))
	assert(not s.answer("b",true,3.))
	for i in 3:
		s.answer("",false,.1)
		assert(s.answer("a",true,2.))
		assert(not s.answer("a",true,5.))
		assert(s.count==2-i)
	assert(not s.danger(true,true,6.))
	assert(not s.danger(true,true,2.))
	assert(not s.danger(false,true,1.))
	assert(s.danger(true,true,2.6))
	var data=s.snapshot()
	assert(s.ward() and not s.ward() and s.count==3)
	assert(s.restore(data) and s.count==0)
	data.fires=-1
	assert(not s.restore(data) and s.count==0)
	s.cleanse()
	s.enabled=false
	s.answer("",false,.1)
	assert(not s.answer("a",true,20.) and s.charm)
	print("PASS three fires")
	quit()
