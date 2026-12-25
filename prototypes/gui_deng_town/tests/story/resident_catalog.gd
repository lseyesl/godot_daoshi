extends SceneTree
const Catalog=preload("res://addons/resident_catalog/catalog.gd")
var errors=0
func check(condition,message):
	if not condition:
		push_error(message)
		errors+=1
func _initialize():call_deferred("run")

func run():
	var path="user://catalog-%s.tres"%OS.get_process_id()
	check(ResourceSaver.save(Catalog.Records.new(),path)==OK,"create test file")
	var a=Catalog.new(path)
	for key in Catalog.Modules.FOLDERS:
		check(a.index.get("parts/"+key,{}).get("source")==Catalog.Modules.path(key),"module ID "+key)
	for key in ["door","window"]:
		check(a.index.has("parts/joinery/"+key),"joinery ID "+key)
	var b=Catalog.new(path)
	var changed=["silk","旧梭","线断了。","线又接上了。"]
	check(a.save(9,changed)=="","write")
	check(Catalog.new(path).data.row(9)==changed,"reopen")
	check(a.data.row(10)==a.data.LOTS[10],"scope")
	check(not b.save(9,changed).is_empty(),"stale edit rejected")
	check(not a.save(3,changed).is_empty(),"protected shop")
	check(not a.save(9,["unknown","a","b","c"]).is_empty(),"invalid model")
	check(not a.save(9,["net","a","","c"]).is_empty(),"empty line")
	check(a.save(9,Catalog.Records.LOTS[9])=="" and a.data.edits.is_empty(),"restore")
	var panel=preload("res://addons/resident_catalog/panel.gd").new()
	panel.db=a
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	check(panel.list.item_count==50,"initial list")
	check(a.find(1,"").size()==12 and a.find(2,"").size()==9,"groups")
	check(a.find(0,"安神散").size()==1 and a.find(3,"木桶").size()==1,"search")
	check(22 in a.related(a.houses[9]),"connection")
	check(a.refs.has("res://scenes/parts/props/ledger.tscn"),"references")
	check(Catalog.depends("res://scenes/world/town/inn_quarter.tscn","res://scenes/parts/props/ledger.tscn",{}),"nested reference")
	for key in Catalog.Records.TYPES:
		var item=Catalog.visual(key)
		check(item.mesh.get_surface_count()>0,key)
		item.free()
	var live=Catalog.new()
	var args=OS.get_cmdline_user_args()
	var csv=args[0] if args.size() else path+".csv"
	check(live.export_csv(csv,live.items)==OK,"export")
	var reader=FileAccess.open(csv,FileAccess.READ)
	for i in live.items.size()+1:check(reader.get_csv_line().size()==14,"csv format")
	reader.close()
	if not args.size():DirAccess.remove_absolute(csv)
	panel.group.select(6)
	panel.filter_list()
	for i in panel.filtered.size():
		panel.select(i)
		check(panel.stage.subject.get_child_count()>0 and panel.stage.measured.length()>0,"preview "+panel.current.label)
	panel.group.select(0)
	panel.shot.select(2)
	var pilots=preload("res://scenes/interiors/household_layout.gd").PILOTS
	for lot in pilots:
		panel.filter_list(lot)
		check(panel.stage.cutaway and panel.stage.layout_style==pilots[lot],"cutaway %d"%lot)
		check(panel.stage.eye.projection==Camera3D.PROJECTION_ORTHOGONAL,"orthographic plan")
		check(panel.stage.subject.find_children("*","CollisionObject3D",true,false).is_empty(),"preview physics %d"%lot)
	panel.shot.select(0)
	panel.filter_list(9)
	check(panel.stage.eye.projection==Camera3D.PROJECTION_PERSPECTIVE,"restore close view")
	panel.day.text="未存的新线索"
	panel.changed()
	panel.filter_list(11)
	panel.filter_list(9)
	check(panel.day.text=="未存的新线索","draft")
	panel.save_row()
	check(Catalog.new(path).data.row(9)[2]=="未存的新线索","panel save")
	panel.defaults()
	panel.save_row()
	check(Catalog.new(path).data.edits.is_empty(),"initial")
	check(a.index.size()==a.items.size(),"unique IDs")
	check("res://scenes/world/town/inn_quarter.tscn#Props/ledger" in a.locations(a.index["parts/ledger"]),"node path")
	check(a.find(6,"住宅可用").size()==26,"assignable")
	for key in Catalog.Records.PROPS:
		panel.kind.select(a.models.keys().find(key))
		panel.change_type(panel.kind.selected)
		var prop=panel.stage.subject.find_child("DisplayProp",true,false)
		check(prop!=null and prop.mesh!=null and prop.layers & (1<<16),"prop "+key)
		check(panel.stage.subject.find_children("*","CollisionObject3D",true,false).is_empty(),"no duplicate collision")
	panel.discard()
	panel.group.select(3)
	panel.search.text="木桶"
	panel.filter_list()
	panel.story.text="ferry.return"
	panel.tags.text="渡口、遗物"
	panel.changed()
	panel.save_row()
	check(a.find(3,"渡口、遗物").size()==1,"saved tags")
	panel.target.select(panel.target.get_item_index(9))
	panel.assign_to_lot()
	check(panel.current.uid=="home/09" and panel.title.text=="木桶" and panel.story.text=="ferry.return","assignment")
	check(a.data.row(9)[0]!="barrel","only draft")
	panel.trigger.select(3)
	panel.story.text=""
	panel.changed()
	panel.save_row()
	check(panel.drafts.has("home/09"),"empty trigger blocked")
	panel.story.text="ferry.return"
	panel.changed()
	panel.save_row()
	var again=Catalog.new(path)
	check(again.data.row(9)[0]=="barrel" and again.find(6,"ferry.return").size()==2,"reopen assignment")
	check(9 in again.uses(again.index["parts/barrel"]),"use graph")
	for mode in 4:
		again.data.metadata_by_id["home/09"].mode=mode
		for seen in 4:
			for dark in [false,true]:
				var expected=[false,seen==0,not dark and seen in [0,2],dark and seen in [0,1]][mode]
				check((again.data.entry(9,seen,dark)=="ferry.return")==expected,"phase")
	panel.defaults()
	panel.save_row()
	check(not a.data.metadata_by_id.has("home/09") and a.data.edits.is_empty(),"restore entry")
	panel.search.text="no_such_asset_999"
	panel.filter_list()
	check(panel.current.is_empty(),"empty results")
	panel.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	print("Catalog entries ",a.items.size()," errors ",errors)
	quit(int(errors>0))
