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
	check(panel.list.item_count==47,"initial list")
	check(a.find(1,"").size()==12 and a.find(2,"").size()==9,"groups")
	check(a.find(0,"安神散").size()==1 and a.find(3,"木桶").size()==1,"search")
	check(22 in a.related(a.houses[9]),"connection")
	check(a.refs.has("res://scenes/parts/ledger.tscn"),"references")
	check(Catalog.depends("res://scenes/inn_quarter.tscn","res://scenes/parts/ledger.tscn",{}),"nested reference")
	for key in Catalog.Records.TYPES:
		var item=Catalog.visual(key)
		check(item.mesh.get_surface_count()>0,key)
		item.free()
	var live=Catalog.new()
	var args=OS.get_cmdline_user_args()
	var csv=args[0] if args.size() else path+".csv"
	check(live.export_csv(csv,live.items)==OK,"export")
	var reader=FileAccess.open(csv,FileAccess.READ)
	for i in live.items.size()+1:check(reader.get_csv_line().size()==8,"csv format")
	reader.close()
	if not args.size():DirAccess.remove_absolute(csv)
	panel.group.select(6)
	panel.filter_list()
	for i in panel.filtered.size():
		panel.select(i)
		check(panel.stage.subject.get_child_count()>0 and panel.stage.measured.length()>0,"preview "+panel.current.label)
	panel.group.select(0)
	panel.filter_list(9)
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
	panel.search.text="no_such_asset_999"
	panel.filter_list()
	check(panel.current.is_empty(),"empty results")
	panel.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	print("Catalog entries ",a.items.size()," errors ",errors)
	quit(int(errors>0))
