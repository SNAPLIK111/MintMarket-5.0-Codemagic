extends "res://scripts/mobile.gd"

var footsteps=0.0
var save_clock=0.0
var hud_clock=0.0
var light_clock=0.0
const FIELDS=["custom_poses","shift","funds","sales","expenses","sold","rejected","lifetime","debt","financing","market","recycling",
	"prices","stock","upgrades","crates","held","speed","timer","clock_time","opened",
	"closing","report","scanned","total","change","paid","bank","volume","sensitivity",
	"auto_clock","auto_stock","dispatch_timer","person_id","equipment","rating","complaints","cleaned","rush","rush_cooldown","mop_equipped","bag_count"]

func _ready():
	setup_assets()
	make_shop()
	make_district()
	terrain()
	boulevard()
	city_cars()
	apartment()
	headquarters()
	office_entrance()
	door_sign.queue_free()
	refresh_facade()
	motor=loop_player("engine")
	inside_audio=loop_player("roomtone")
	outside_audio=loop_player("street")
	setup_ui()
	setup_tasks()
	network_init()
	restore_identity()
	setup_touch()
	company_start()
	for key in FIELDS: first_day[key]=var_to_bytes(get(key))
	settings_init()
	light_day()
	if test_mode:
		session_active=true
		resume()
	else:
		title_screen()

func _notification(what):
	if not hud or test_mode or not session_active: return
	if what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:
		save_game()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and menu=="":
		reset_touch()
		pause_menu()

func save_game():
	if coop_guest(): return true
	if not session_active: return false
	store_lane()
	var data={}
	data.lanes=[]
	data.active_lane=lane
	data.dirt=[]
	for mess in messes: data.dirt.append([mess.node.position,mess.kind])
	for key in FIELDS: data[key]=get(key)
	data.town=town
	data.pos=film_start if movie!="" else (Vector3(2.51,.01,-10.65) if seated else body.position)
	if chair_hq and seated: data.pos=HQ+district.position+Vector3(2.85,.01,-1.7)
	data.yaw=body.rotation.y
	data.pitch=camera.rotation.x
	data.crew=[]
	for worker in crew:
		data.crew.append({"position":worker.model.position,"yaw":worker.model.rotation.y,
			"item":worker.item,"placed":worker.placed,"unload":worker.unload})
	data.people=[]
	for customer in customers:
		var record=customer.duplicate()
		record.erase("model")
		record.position=customer.model.position
		record.yaw=customer.model.rotation.y
		data.people.append(record)
	data.line=[]
	for customer in queue: data.line.append(customers.find(customer))
	for state in lanes:
		var record=state.duplicate()
		record.line=[]
		for customer in state.line: record.line.append(customers.find(customer))
		data.lanes.append(record)
	var temp=save_path+".tmp"
	var file=slot_file(temp,FileAccess.WRITE)
	if not file: return false
	file.store_var(data)
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	if not ok: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(save_path))==OK

func restore():
	var data=available if not available.is_empty() else read_slot()
	if data.is_empty(): return
	for key in FIELDS:
		if data.has(key): set(key,data[key])
	while stock.size()<GOODS.size():
		prices.append(RETAIL[stock.size()])
		market.append(RETAIL[stock.size()])
		stock.append(0)
	if data.has("town"):
		var sites=town.sites
		town=data.town
		while town.sites.size()<LOTS.size(): town.sites.append(sites[town.sites.size()])
		refresh_facade()
	else:
		town.deed=shift+2
		town.fake=true
		# Older builds deducted everything automatically on the summary screen.
		if not report.is_empty():
			town.bank_paid=lease_today()
			town.paid=workers()
			town.paid_today=sales-expenses+report.bonus+financing+recycling-report.net
	update_town()
	company_start()
	body.position=data.pos
	body.rotation.y=data.yaw
	camera.rotation.x=data.pitch
	while equipment.size()<12: equipment.append(false)
	while upgrades.size()<5: upgrades.append(false)
	# Old saves had a single paid stocker. Keep their parcel in transit.
	var saved_crew=data.get("crew",[])
	if not data.has("crew") and data.has("clerk_position"):
		saved_crew=[{"position":data.clerk_position,"yaw":data.get("clerk_yaw",-.83),"item":data.get("carried_goods",-1)}]
	for i in mini(crew.size(),saved_crew.size()):
		var worker=crew[i]
		var record=saved_crew[i]
		worker.model.position=record.position
		worker.model.rotation.y=record.yaw
		worker.item=record.item
		worker.placed=record.get("placed",0)
		worker.unload=record.get("unload",0.)
		if worker.item>=0: carton(worker.model.get_node("Parcel"),worker.item)
	for customer in data.people:
		customer.model=person(customer.id)
		customer.model.position=customer.position
		customer.model.rotation.y=customer.yaw
		customers.append(customer)
	if data.has("lanes"):
		for i in 3:
			var state=data.lanes[i]
			lanes[i]=state.duplicate()
			lanes[i].line=[]
			for id in state.line: lanes[i].line.append(customers[id])
	else:
		for i in data.line: queue.append(customers[i])
		store_lane()
		if upgrades[2]: launch_rush()
	for i in 3:
		select_lane(i,false)
		update_belt()
	select_lane(data.get("active_lane",0),false)
	for customer in customers: fill_basket(customer)
	for entry in data.get("dirt",[]): add_mess(entry[0],entry[1])
	refresh_all()
	refresh_routes()
	light_day()
	settings_init_after_load()

func _input(event):
	if not hud or sleeping: return
	if menu=="account":
		if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE: exit_auth()
		return
	if touch_mode and touch_input(event): return
	if network_input(event): return
	if movie!="":
		if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_SPACE,KEY_ESCAPE]:
			advance_film(4.)
		return
	if menu=="checkout" and belt_label and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var index=hovered_item()
		if index>=0:
			get_viewport().set_input_as_handled()
			scan(index)
			return
	if event is InputEventMouseMotion and menu=="" and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		body.rotate_y(-event.relative.x*.0022*sensitivity)
		camera.rotation.x=clampf(camera.rotation.x-event.relative.y*.0022*sensitivity,-1.47,1.42)
	if event is InputEventMouseButton and event.pressed and menu=="":
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index==MOUSE_BUTTON_LEFT: interact()
		if event.button_index==MOUSE_BUTTON_RIGHT and not (riding or town.lost or seated): take_box()
		get_viewport().set_input_as_handled()
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key=event.physical_keycode
	if key==KEY_F11:
		var fullscreen=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if menu in ["preferences","help","confirm_new","title"]:
		if key==KEY_ESCAPE and menu!="title": back_from_options()
		return
	if menu=="plan":
		match key:
			KEY_ESCAPE,KEY_B: cancel_plan()
			KEY_R: plan_view.rotate_piece()
			KEY_Z: plan_view.undo()
			KEY_ENTER,KEY_KP_ENTER: apply_plan()
		get_viewport().set_input_as_handled()
		return
	if key==KEY_P and menu in ["","phone"] and not town.lost:
		if menu=="phone": resume()
		else: phone()
		return
	if menu=="" and key==KEY_C:
		if seated: stand_up()
		map_screen()
		return
	if key==KEY_H and menu=="":
		show_tasks=not show_tasks
		return
	if key==KEY_V and menu=="" and not seated:
		bike_toggle()
		return
	if seated and key==KEY_TAB and menu=="":
		desktop()
		return
	if (town.lost or riding or seated) and key not in [KEY_ESCAPE,KEY_E,KEY_F5,KEY_F]: return
	if key==KEY_B and menu in ["","supply","grow","build","team","stats"]:
		open_plan()
		get_viewport().set_input_as_handled()
		return
	if key==KEY_F5: toast("Сохранено" if save_game() else "Ошибка сохранения")
	if menu=="summary":
		if key==KEY_ENTER: after_work()
		return
	if key==KEY_ESCAPE:
		if menu=="": pause_menu()
		elif menu=="bulk": tablet()
		elif menu=="salary": resume()
		else: resume()
		return
	if menu=="checkout":
		if key==KEY_SPACE: scan()
		if key in [KEY_ENTER,KEY_KP_ENTER]: pay()
		if key==KEY_R: resume()
		return
	if key==KEY_TAB and menu not in ["salary","risk","loss"]:
		if menu=="": tablet()
		else: resume()
		get_viewport().set_input_as_handled()
		return
	if menu!="": return
	match key:
		KEY_O: toggle()
		KEY_E: interact()
		KEY_Q: take_box()
		KEY_R: open_register()
		KEY_M: toggle_mop()
		KEY_G: discard()
		KEY_F:
			speed=3.0 if speed==1.0 else 1.0
			sound("tap")

func _physics_process(dt):
	if menu!="" or test_mode or movie!="": return
	var sideways=int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var forward=int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	if touch_mode and axis!=Vector2.ZERO:
		sideways=axis.x
		forward=axis.y
	if riding:
		drive(dt,sideways,forward)
		return
	if seated:
		if sideways or forward: stand_up()
		return
	var fast=Input.is_physical_key_pressed(KEY_SHIFT) or axis.length()>.87
	var dir=body.basis*Vector3(sideways,0,forward).limit_length()*(5.75 if fast else 3.48)
	if fast and corp.coffee==shift: dir*=1.15
	body.velocity=body.velocity.move_toward(dir,dt*32)
	body.velocity.y=-.3
	body.move_and_slide()
	var walking=body.get_real_velocity().length()>.8
	if walking:
		var old=footsteps
		footsteps+=dt*(12.4 if fast else 8.6)
		if int(old/PI)!=int(footsteps/PI): sound("step",-14)
	camera.position.y=lerpf(camera.position.y,1.62+(.024*sin(footsteps*2) if walking else 0.),minf(1,dt*14))
	aim()

func aim():
	var origin=camera.global_position
	var ray=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*3.23,3,[body.get_rid()])
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	target=""
	target_id=-1
	if hit:
		target=hit.collider.get_meta("act","")
		target_id=hit.collider.get_meta("idx",-1)

func interact():
	aim()
	if coop_guest(): return assist_target()
	if life_interact() or town_interaction() or town.lost: return
	match target:
		"open": toggle()
		"pay":
			if lanes[target_id].line.size(): choose_lane(target_id)
			else: toast("Касса свободна")
		"mop": toggle_mop()
		"bin": discard()
		"trash","spill": clean_mess(target_id)
		"desk","supply": tablet()
		"pickup":
			if crates.size() or held>=0: take_box()
			else: tablet()
		"stock":
			if locked(target_id): tablet("grow")
			elif held>=0: place(target_id)
			else: price_menu(target_id)
		_: toast("Подойдите ближе и наведите точку на предмет")

func take_box():
	if mop_equipped: toggle_mop()
	if held>=0:
		crates.push_front(held)
		held=-1
		toast("Коробка возвращена в фургон")
	elif crates.size():
		held=crates.pop_back()
		toast("В руках   •   "+GOODS[held]+"  × 8")
	else:
		tablet()
		return
	sound("tap")
	refresh_delivery()

func place(i):
	if i!=held: return toast("Найдите полку «"+GOODS[held]+"»",true)
	if stock[i]+8>capacity(i): return toast("Недостаточно места",true)
	stock[i]+=8
	held=-1
	refresh(i)
	refresh_delivery()
	toast(GOODS[i]+"    •    На полке "+str(stock[i])+" шт.")
	sound("stock")

func request_shift(): toggle()

func toggle():
	if corp.night: return toast("Пора домой. Поднимитесь на 5 этаж и лягте спать.")
	if town.get("deadline",false):
		closing=true
		return
	if closing: return toast("Обслужите оставшихся покупателей")
	if not opened:
		if absf(body.position.x)>17 or absf(body.position.z)>11 or body.position.y>2:
			town.goal=0
			return toast("Сначала доберитесь до магазина")
		staff_today()
		opened=true
		timer=.12
		door_sign.text="ОТКРЫТО"
		sound("door")
		toast("Магазин открыт до 20:00")
	else:
		var dialog=overlay("close",660,279)
		heading(dialog,660,"Закончить смену?",debt_warning())
		button(dialog,36,151,280,69,"Продолжить",resume,SOFT)
		button(dialog,341,151,280,69,"Закрыть",end_shift)

func end_shift():
	resume()
	opened=false
	closing=true
	door_sign.text="ЗАКРЫТО"
	toast("Закрываемся. Обслужите всех, кто в зале.")

func light_day():
	var evening=clampf((clock_time-148)/92.,0,1)
	sky.background_color=Color("acdff5").lerp(Color("445179"),evening)
	sun.light_energy=(.93-.838*evening) if graphics>=1 else (.44-.32*evening)
	sky_mat.sky_top_color=Color("2468b2").lerp(Color("16203a"),evening)
	sky_mat.sky_horizon_color=Color("cfdfec").lerp(Color("ce8067"),evening)
	sky.ambient_light_color=Color("f7f6f1").lerp(Color("a2afd7"),evening)
	sky.ambient_light_energy=.55-evening*.19
	sky.fog_light_color=Color("c0daee").lerp(Color("565876"),evening)
	sun.light_color=Color("ffebc5").lerp(Color("ff9750"),evening)
	sun.rotation_degrees.y=29-clock_time*.29

func finish_lights(): light_day()

func next_day():
	super()
	light_day()

func _process(dt):
	if profile_thread: auth_poll()
	if touch_mode and hud: touch_frame()
	if room: network_frame(dt)
	if test_mode or not hud: return
	mix_city()
	sms_step()
	if menu=="title": title_tick(dt)
	if menu=="checkout" and belt_label: hover_item()
	if toast_time>0:
		widgets.note.position.y=119 if menu=="" else 4
		toast_time-=dt
		widgets.note.visible=toast_time>0
	if menu!="": return
	if movie!="":
		advance_film(dt)
		return
	if coop_guest():
		animate_street(dt)
		return
	town_tick(dt)
	if menu!="" or movie!="": return
	for i in 3:
		staff[i].visible=has_cashier(i) and staff[i].position.distance_to(body.position)>.84
	save_clock+=dt
	if save_clock>30:
		save_clock=0
		if not save_game(): toast("Ошибка автосохранения",true)
	tick(minf(.1,dt)*speed)
	hud_clock+=dt
	if hud_clock>.066:
		hud_clock=0.
		update_hud()

func tick(dt):
	if layout_changed: refresh_routes()
	animate_street(dt)
	dispatch_timer=maxf(0.,dispatch_timer-dt)
	for index in crew_size():
		if index not in town.leave: move_stocker(crew[index],dt)
	if opened:
		clock_time=minf(240,clock_time+dt)
		staff_updates()
		light_clock+=dt
		if light_clock>.4:
			light_day()
			light_clock=0.
		rush=maxf(0,rush-dt)
		rush_cooldown=maxf(0,rush_cooldown-dt)
		timer-=dt
		var limit=16 if rush>0 else (11 if upgrades[2] else 6)
		if clock_time>=240: end_shift()
		elif timer<=0 and customers.size()<limit:
			spawn_customer()
			var ad_multiplier=1.8 if upgrades[2] else 1.0
			if town.changes[5]: ad_multiplier*=1.2
			if corp.ad==shift: ad_multiplier*=1.25
			ad_multiplier*=competition_factor()
			var level_multiplier=1.0+mini(int(lifetime/10),6)*.06
			var popularity=.58+.47*rating/100.
			timer=randf_range(7.,10.)/(ad_multiplier*level_multiplier*popularity)
			if rush>0: timer=randf_range(.85,1.45)
	for customer in customers.duplicate(): walk(customer,dt)
	for index in 3:
		if has_cashier(index) and lanes[index].line.size():
			if lanes[index].line.front().model.position.distance_to(queue_position(index,0))>.35: continue
			if index!=lane: select_lane(index)
			auto_clock+=dt
			cashier.get_node("Arm-1").rotation.x=-.37-.49*sin(auto_clock*PI)
			if auto_clock>(.58 if town.changes[2] else .87):
				auto_clock=0
				if scanned<queue[0].bag.size():
					total+=queue[0].costs[scanned]
					scanned+=1
					sound("scan",-5)
					update_belt()
				else: finish_sale()
	if closing and customers.is_empty() and report.is_empty() and in_transit()==0:
		if seated: stand_up()
		if riding: bike_toggle()
		if day_risk()!="":
			town.deadline=true
			var a=overlay("deadline",794,354)
			heading(a,794,"Последнее предупреждение",day_risk())
			txt(a,35,122,718,121,"Закончите дела до перехода на следующий день.\nМагазин уже закрыт, время остановлено. Вернитесь\nк отчёту через O, когда всё будет готово.",19)
			closing=false
			button(a,34,267,356,57,"Уладить дела",resume)
			button(a,405,267,354,57,"Отдать бизнес",lose_business.bind(day_risk()),RED,WHITE)
			return
		town.deadline=false
		trade_sites()
		var bonus=350 if sold>=goal() else 0
		report={"bonus":bonus,"net":sales+town.branch_income-expenses-town.paid_today+bonus+financing+recycling}
		funds+=bonus
		daily_letter()
		show_report()
		if not save_game(): toast("Ошибка автосохранения",true)

func spawn_customer():
	var model=person()
	model.position=Vector3(7.0,0,7.36)
	model.rotation.y=PI
	var choices=[]
	for i in GOODS.size():
		if not locked(i) and (stock[i]>0 or randf()<.14): choices.append(i)
	choices.shuffle()
	var count=mini(choices.size(),randi_range(2,5))
	var list=choices.slice(0,count)
	list.sort()
	var customer={
		"lane":0,"patience":0.0,"angry":false,"dropped":false,
		"model":model, "id":person_id, "mode":"entry", "bag":[], "costs":[], "list":list,
		"route":[Vector3(Plan.ENTRANCE.x-.38,0,7.36),Vector3(Plan.ENTRANCE.x-.55,0,5.55),Plan.ENTRANCE],
		"wait":0.0, "stride":0.0, "item":-1, "card":person_id==1 or (person_id>2 and randf()>.48)
	}
	customers.append(customer)
	sound("door",-7)

func plan(customer):
	if customer.list.is_empty():
		customer.mode="checkout"
		customer.route=[]
		return
	customer.item=customer.list.pop_front()
	customer.mode="shop"
	customer.route=to_shelf(customer.model.position,customer.item)

func to_shelf(start,item):
	var id=product_fixture(item)
	var point=floorplan.places[id]
	return floorplan.path(start,point)

func store_route(start,item):
	var path=[]
	if start.z>5.1:
		if start.z>6.48: path.append(Vector3(Plan.ENTRANCE.x-.3,0,6.45))
		path.append(Plan.ENTRANCE)
		start=Plan.ENTRANCE
	path.append_array(to_shelf(start,item))
	return path

func refresh_routes():
	layout_changed=false
	move_to_aisle(body)
	for c in customers:
		move_to_aisle(c.model)
		var pos=c.model.position
		match c.mode:
			"entry":
				if pos.z>5.4:
					c.route=[Vector3(Plan.ENTRANCE.x-.38,0,7.36),Vector3(Plan.ENTRANCE.x-.55,0,5.55),Plan.ENTRANCE] if pos.z>6.6 else [Plan.ENTRANCE]
				else: c.route=[]
			"shop":
				c.wait=0.
				c.route=to_shelf(pos,c.item)
			"checkout": c.route=[]
			"line":
				c.erase("spot")
				c.route=[]
			"exit": c.route=floorplan.exit_path(pos)
	for i in crew_size():
		var worker=crew[i]
		move_to_aisle(worker.model)
		var pos=worker.model.position
		if worker.item>=0:
			worker.route=store_route(pos,worker.item)
		elif pos.distance_to(worker.home)>.05:
			worker.route=floorplan.to_door(pos)
			worker.route.append(worker.home)

func move_to_aisle(actor):
	var p=actor.position
	if p.z>5.1 or p.z< -5.5 or p.y>2 or p.x<floorplan.walls.position.x or p.x>floorplan.walls.end.x: return
	var id=floorplan.cell(p)
	if floorplan.is_free(id) and floorplan.accessible(floorplan.cell(Plan.ENTRANCE),id): return
	var safe=floorplan.nearest(p)
	if not floorplan.accessible(floorplan.cell(Plan.ENTRANCE),safe):
		safe=floorplan.cell(Plan.ENTRANCE)
	actor.position=floorplan.world(safe)+Vector3.UP*p.y

func choose_item(customer):
	var i=customer.item
	var probability=clampf(1.0-(float(prices[i])/market[i]-1.0)*2.,0,1)
	if stock[i] and randf()<probability:
		stock[i]-=1
		customer.bag.append(i)
		customer.costs.append(prices[i])
		refresh(i)
		fill_basket(customer)
	elif stock[i]==0:
		complain(customer,"Пустая полка  •  "+GOODS[i])
	else:
		complain(customer,"Слишком дорого  •  "+GOODS[i])
	if not customer.get("dropped",false):
		customer.dropped=true
		if messes.size()>=4 and randf()<.55: complain(customer,"В магазине грязно")
		if messes.size()<10 and (customer.id%4==1 or (customer.get("angry",false) and randf()<.65)):
			var point=customer.model.position+Vector3(.32,.019,.32)
			if not floorplan.is_free(floorplan.cell(point)): point=customer.model.position+Vector3.UP*.019
			add_mess(point,"spill" if customer.id%8==5 else "trash")
	plan(customer)

func fill_basket(customer):
	var basket=customer.model.get_node("Basket")
	var contents=basket.get_node_or_null("Products")
	if not contents:
		contents=group(basket)
		contents.name="Products"
	wipe(contents)
	var line=lanes[customer.get("lane",0)].line
	if customer.mode=="exit" or (line.size()>0 and customer==line.front()): return
	for j in mini(customer.bag.size(),4):
		var pos=Vector3(.07*(2*(j%2)-1),.065,.095*(2*(j/2)-1))
		var pack=product(contents,pos,customer.bag[j],j*.25)
		pack.scale=Vector3.ONE*.62

func load_belt():
	super()
	if not queue.is_empty(): fill_basket(queue.front())

func walk(c,dt):
	var model=c.model
	var moving=false
	var yaw=model.rotation.y
	if c.mode=="line":
		var lane_index=c.get("lane",0)
		var index=lanes[lane_index].line.find(c)
		var pos=queue_position(lane_index,index)
		c.patience=c.get("patience",0.)+dt
		if c.patience>26 and not c.get("angry",false): complain(c,"Очередь движется слишком медленно")
		if not c.has("spot") or c.spot!=pos:
			c.spot=pos
			c.route=floorplan.path(model.position,pos)
		if c.route.size():
			var next_point=c.route.front()
			var delta=next_point-model.position
			moving=delta.length()>.01
			if moving:
				model.position=model.position.move_toward(next_point,dt*2.15)
				yaw=atan2(delta.x,delta.z)
			if model.position.distance_to(next_point)<.02: c.route.pop_front()
		else:
			var look=Plan.at(floorplan.poses[lane_index+10]) if index==0 else queue_position(lane_index,index-1)
			yaw=atan2(look.x-model.position.x,look.z-model.position.z)
	elif c.wait>0:
		c.wait-=dt
		var face=Plan.facing(product_fixture(c.item),floorplan.poses[product_fixture(c.item)])
		yaw=atan2(-face.x,-face.y)
		if c.wait<=0: choose_item(c)
	elif c.route.size():
		var dest=c.route.front()
		var dir=dest-model.position
		if dir.length()>.01:
			yaw=atan2(dir.x,dir.z)
			model.position=model.position.move_toward(dest,dt*1.73)
			moving=true
		else: c.route.pop_front()
	else:
		match c.mode:
			"entry": plan(c)
			"shop": c.wait=randf_range(.8,1.49)
			"checkout":
				if c.bag.is_empty():
					rejected+=1
					c.mode="exit"
					c.route=floorplan.exit_path(model.position)
				else:
					if not c.has("heading_to"): c.heading_to=shortest_lane()
					var chosen=c.heading_to
					var line=lanes[chosen].line
					var spot=queue_position(chosen,line.size())
					if model.position.distance_to(spot)>.05:
						c.route=floorplan.path(model.position,spot)
					else:
						c.mode="line"
						c.lane=chosen
						line.append(c)
						if line.size()==1:
							select_lane(chosen)
							load_belt()
			"exit":
				customers.erase(c)
				model.queue_free()
				return
	model.rotation.y=lerp_angle(model.rotation.y,yaw,minf(1,dt*9))
	if moving: c.stride+=dt*8
	for side in [-1,1]:
		var swing=.39*sin(c.stride)*side if moving else 0.0
		model.get_node("Foot"+str(side)).rotation.x=swing
		var reach=-.94 if c.wait>0 else -swing
		model.get_node("Arm"+str(side)).rotation.x=reach if side==-1 else -.12
	model.get_node("Basket").position.y=.63+.025*abs(sin(c.stride))


func move_stocker(worker,dt):
	var model=worker.model
	var parcel=model.get_node("Parcel")
	var swing=0.
	var lifting=0.
	if worker.route.is_empty():
		if worker.item>=0:
			var id=worker.item
			var rack=product_fixture(id)
			var face=Plan.facing(rack,floorplan.poses[rack])
			model.rotation.y=lerp_angle(model.rotation.y,atan2(-face.x,-face.y),minf(1,dt*10))
			worker.unload+=dt
			lifting=sin(minf(1.,worker.unload/.8)*PI)
			if worker.unload>=.8:
				stock[id]+=8
				worker.placed+=1
				refresh(id)
				wipe(parcel)
				worker.item=-1
				worker.unload=0.
				sound("stock",-9)
				worker.route=floorplan.to_door(model.position)
				worker.route.append(worker.home)
		elif auto_stock and not crates.is_empty() and dispatch_timer<=0.:
			# One worker claims one box. Refill the emptiest shelf first.
			var chosen=0
			for i in crates.size():
				if stock[crates[i]]<stock[crates[chosen]]: chosen=i
			worker.item=crates.pop_at(chosen)
			dispatch_timer=.65
			carton(parcel,worker.item)
			refresh_delivery()
			worker.route=store_route(model.position,worker.item)
		else:
			model.rotation.y=lerp_angle(model.rotation.y,-.83,minf(1,dt*7))
	elif worker.route.size():
		var dest=worker.route.front()
		var direction=dest-model.position
		model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),minf(1,dt*10))
		model.position=model.position.move_toward(dest,dt*(3.51 if town.changes[3] else 2.7))
		worker.stride+=dt*10.4
		swing=.41*sin(worker.stride)
		if model.position.distance_to(dest)<.02: worker.route.pop_front()
	parcel.position=Vector3(0,.88+.19*lifting,.385+.14*lifting)
	for side in [-1,1]:
		model.get_node("Foot"+str(side)).rotation.x=swing*side
		model.get_node("Arm"+str(side)).rotation.x=-1.05-.38*lifting if worker.item>=0 else -swing*side

func shortest_lane():
	var best=0
	var best_score=INF
	for i in 3:
		if not has_lane(i): continue
		var score=lanes[i].line.size()
		for other in customers:
			if other.mode=="checkout" and other.get("heading_to",-1)==i: score+=1
		if has_cashier(i): score-=.3
		if score<best_score:
			best=i
			best_score=score
	return best

func queue_position(index,place):
	var spots=floorplan.line_spots[index]
	return spots[clampi(place,0,spots.size()-1)]

func complain(customer,reason):
	if customer.get("angry",false): return
	customer.angry=true
	rating=maxi(0,rating-4)
	complaints+=1
	var bubble=label3(customer.model,Vector3(0,2.13,0),"!",.18,"ffba79")
	bubble.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	bubble.outline_size=18
	bubble.outline_modulate=Color(DARK)
	bubble.double_sided=true
	var tween=bubble.create_tween()
	tween.tween_property(bubble,"position:y",2.32,2.8)
	tween.tween_callback(bubble.queue_free)
	toast(reason+"    •    Рейтинг −4",true)

func add_mess(point,kind):
	mess_id+=1
	var n=group(self,point,randf_range(-.65,.65))
	var sensor=solid(point+Vector3(0,.085,0),Vector3(.81,.23,.74),kind,mess_id,true)
	if kind=="spill":
		for j in 4:
			shape(n,Vector3(sin(j*2.4)*.17,.003+j*.001,cos(j*2.4)*.15),Vector3(.53,.012,.39),"ba6635",1)
		shape(n,Vector3(.16,.014,.08),Vector3(.17,.007,.048),"fba951",2)
		shape(n,Vector3(-.12,.014,-.18),Vector3(.14,.007,.048),"fba951",2)
	else:
		shadow(n,Vector3.ZERO,.76,.56)
		shape(n,Vector3(0,.072,0),Vector3(.137,.25,.137),"ef5752",1,Vector3(0,0,PI2))
		for s in [-1,1]:
			shape(n,Vector3(s*.121,.072,0),Vector3(.139,.021,.139),"c6d5d9",1,Vector3(0,0,PI2))
		shape(n,Vector3(.16,.012,.13),Vector3(.15,.021,.09),PAPER,0,Vector3(0,.32,0))
	var marker=label3(n,Vector3(0,.54,0),"Лужа" if kind=="spill" else "Мусор",.113,LIME)
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.outline_size=18
	marker.outline_modulate=Color(DARK)
	marker.visible=mop_equipped
	messes.append({"id":mess_id,"kind":kind,"node":n,"sensor":sensor,"marker":marker})

func toggle_mop():
	if held>=0: take_box()
	mop_equipped=not mop_equipped
	mop.visible=mop_equipped
	mop_stand.visible=not mop_equipped
	for mess in messes: mess.marker.visible=mop_equipped
	sound("tap")
	if mop_equipped:
		play_meme()
		toast("Наведите на лужу и нажмите E")

func clean_mess(id):
	for mess in messes:
		if mess.id!=id: continue
		if mess.kind=="spill":
			if not mop_equipped: return toast("Нажмите M, чтобы взять швабру")
			var swing=mop.create_tween()
			swing.tween_property(mop,"position:x",-.17,.13)
			swing.tween_property(mop,"position:x",.28,.19)
			rating=mini(100,rating+2)
			toast("Пол чистый    •    Рейтинг +2")
		else:
			if held>=0: return toast("Сначала верните коробку клавишей Q")
			bag_count+=1
			toast("В пакете "+str(bag_count)+"    •    Урна у левой стены")
		mess.sensor.queue_free()
		mess.node.queue_free()
		messes.erase(mess)
		cleaned+=1
		sound("stock")
		return

func discard():
	if body.position.distance_to(bin.global_position)>3.2: return toast("Урна у левой стены под вывеской «Уборка»")
	if bag_count==0: return toast("Пакет пуст")
	rating=mini(100,rating+bag_count*2)
	funds+=bag_count*10
	recycling+=bag_count*10
	toast("Бонус за переработку   +"+money(bag_count*10))
	bag_count=0
	sound("cash")

