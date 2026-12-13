extends "res://scripts/landscape.gd"

const WAGES=[60,100,100,180,180,180]
const CITY_ACTIONS={
	"ride":"Сесть на мопед","bankdesk":"Банк   /   Оплатить аренду",
	"lift":"Ехать на лифте","reception":"Ресепшен","deed":"Прочитать договор",
	"rival":"Магазин   /   Цены и покупка","boss":"Сесть за стол директора",
	"scale":"Проверить вес образца","to_store":"Вернуться в магазин","desk":"Кабинет директора"}
const POINT_NAMES=["Мой магазин","Банк","Башня «Север»","Кабинет","Мопед"]
var quest_panel
var tasks
var bearing
var ride_tip
var show_tasks=true
var first_day={}
var movie_text
var lost_reason=""
var town_clock=0.

func setup_tasks():
	quest_panel=panel(hud,30,207,335,194,"102e2dec",16)
	txt(quest_panel,16,6,310,31,"ДЕЛА   /   C   Карта   •   H   Скрыть",15,MINT)
	tasks=txt(quest_panel,16,39,310,102,"",16,PAPER)
	panel(quest_panel,16,146,301,1,"49756e",0)
	bearing=txt(quest_panel,16,150,310,36,"",16,LIME)
	ride_tip=panel(hud,410,633,620,64,"102e2df5",13)
	movie_text=txt(ride_tip,10,0,600,64,"",19,LIME,1)
	ride_tip.hide()

func workers():
	var ids=[]
	for i in crew_size(): ids.append(i)
	for i in 3:
		if cashier_hired(i): ids.append(i+3)
	return ids

func salary(id):
	return town.payroll.get(id,0)+(0 if id in town.paid else WAGES[id])

func payroll_due():
	var total_due=0
	for id in workers(): total_due+=salary(id)
	return total_due

func lease_today():
	var total_due=120+60*wing_count()+(150 if town.get("company",{}).get("deputy",false) else 0)
	for site in town.sites:
		if site.owned: total_due+=65
	return total_due

func bank_due():
	return town.arrears+maxi(0,lease_today()-town.bank_paid)

func rent():
	return bank_due()+payroll_due() if not town.is_empty() else 120

func destination(id):
	match id:
		0: return Vector3(Plan.ENTRANCE.x,0,6.1)
		1: return BANK+district.position+Vector3(0,0,6.6)
		2: return TOWER+district.position+Vector3(0,0,7.8)
		3: return Vector3(office_side*4.95,0,-10)
		4: return scooter.position
		14: return HOME+district.position+Vector3(0,0,6)
		15: return HQ+district.position+Vector3(0,0,5.8)
	return LOTS[id-5]+district.position+Vector3(0,0,5.75)

func place_name(id):
	if id==14: return "Дом"
	if id==15: return "Офис"
	if id<5: return POINT_NAMES[id]
	return NAMES[id-5]

func update_hud():
	super()
	if not tasks: return
	quest_panel.visible=show_tasks and movie==""
	var lines=[]
	tasks.add_theme_color_override("font_color",Color(PAPER))
	if town.get("company",{}).get("night",false):
		lines=["Смена завершена","Дом   •   5 этаж","Лягте спать в спальне","C   Карта    /    V   Мопед"]
	elif town.lost:
		lines=["Магазин потерян","Найдите новое помещение","Подойдите к кассе конкурента","Аренда от 400 ₽"]
	elif seated:
		lines=["Приём сотрудников","Осталось выдать   "+money(payroll_due()),"E   Рабочий стол","Встать   •   WASD"]
	else:
		lines.append("Банк   •   "+(money(bank_due()) if bank_due() else "аренда оплачена"))
		lines.append("Кабинет   •   "+(money(payroll_due()) if payroll_due() else "зарплаты выданы"))
		lines.append("Башня   •   договор до дня "+str(town.deed))
		var urgent=town.arrears>0 or not town.payroll.is_empty() or shift>=town.deed
		lines.append("Риск потери к концу дня!" if urgent else ("Взвесьте образец в кабинете" if town.sample.size() else "E   Действие   /   V   Мопед"))
		tasks.add_theme_color_override("font_color",Color(ORANGE if urgent else PAPER))
	tasks.text="\n".join(lines)
	var id=town.goal
	var dir=destination(id)-body.position
	dir.y=0
	beacon.visible=show_tasks and movie=="" and body.position.y<3 and dir.length()<36 and dir.length()>2.9 and (id!=0 or body.position.z>6)
	beacon.position=destination(id)+Vector3.UP*(2.28+.09*sin(town_clock*3))
	beacon.text=place_name(id)+"   ↓"
	beacon.pixel_size=clampf(dir.length()*.018,.16,.53)/84.
	var local=body.basis.inverse()*dir
	var pointer=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(local.x,-local.z)*4/PI),8)]
	bearing.text=pointer+"   "+place_name(id)+"   •   "+str(roundi(dir.length()))+" м"
	if body.position.y>20: bearing.text="12 этаж   /   Кабинет 1201"
	if id==3 and absf(body.position.x)<5 and absf(body.position.z)<5: bearing.text="E у компьютера   /   В кабинет"
	if target in CITY_ACTIONS:
		widgets.prompt.visible=true
		widgets.action.text="[ E ]   "+CITY_ACTIONS[target]
	if riding or seated or movie!="":
		widgets.prompt.visible=false
	ride_tip.visible=riding or movie!="" or seated
	if movie=="":
		if riding: movie_text.text="W / S   Газ и тормоз    •    A / D   Руль    •    V   Сойти    "+str(roundi(absf(ride_speed)*3.6))+" км/ч"
		elif seated: movie_text.text="E   Рабочий стол    •    WASD   Встать из-за стола"
	if town.get("company",{}).get("night",false):
		widgets.key.text="C"
		widgets.hint_line.text="Путь домой"
	elif not opened and not closing and not town.lost:
		widgets.key.text="P"
		widgets.hint_line.text="Телефон    /    Начать смену"
	if town.get("deadline",false):
		widgets.key.text="O"
		widgets.hint_line.text="Перейти к отчёту"
	if town.lost:
		widgets.key.text="C"
		widgets.hint_line.text="Найти новое помещение"

func map_screen():
	var a=overlay("city",1110,724)
	heading(a,1110,"Северный район","Выберите место. Стрелка слева покажет направление и расстояние.")
	var map_box=panel(a,30,126,625,564,"dae8d9",17)
	var scale=2.025
	var origin=Vector2(310,266)
	for z in [-68,-20,13,55]:
		panel(map_box,1,origin.y+z*scale-13,623,26,"afc3b9",0)
	for x in [-102,-77,-24,24,77,102]:
		panel(map_box,origin.x+x*scale-13,1,26,562,"afc3b9",0)
	for park in [Vector2(0,34),Vector2(-48,0)]:
		var mid=origin+park*scale
		panel(map_box,mid.x-55,mid.y-37,110,74,"98cb86",12)
		panel(map_box,mid.x-14,mid.y-14,28,28,"70c5cb",14)
	var y=125
	for i in [0,1,2,3,4,14,15,5,6,7,8,9,10,11,12,13]:
		if i>=5 and i==5+town.home: continue
		var point=destination(i)-district.position
		var p=origin+Vector2(point.x,point.z)*scale
		var title=place_name(i)
		var bg=INK
		if i>=5 and i<14:
			var site=town.sites[i-5]
			title+="   /   "+("Аренда" if town.lost else ("Филиал" if site.owned else "Ур. "+str(site.level)))
			bg=BRANDS[i-5]
		if i in [0,1,2] or i>=5:
			button(map_box,p.x-42,p.y-14,84,29,"Башня" if i==2 else ("Мята" if i==0 else place_name(i)),set_goal.bind(i),bg,PAPER,13)
		var dist=roundi(body.position.distance_to(destination(i)))
		button(a,677,y,400,31,title+"   •   "+str(dist)+" м",set_goal.bind(i),MINT if town.goal==i else WHITE,INK,16)
		y+=34
	var player=body.position-district.position
	var px=origin+Vector2(player.x,player.z)*scale
	px=px.clamp(Vector2(9,9),Vector2(614,553))
	panel(map_box,px.x-9,px.y-9,18,18,WHITE,9)
	panel(map_box,px.x-6,px.y-6,12,12,"2263df",6)
	txt(a,35,656,602,29,"Синяя точка — вы. Выберите здание для навигации.",15,MUTED,1)
	button(a,677,641,400,46,"Вернуть мопед к магазину",recall_bike,SOFT)

func set_goal(i):
	town.goal=i
	show_tasks=true
	resume()

func recall_bike():
	if riding: bike_toggle()
	town.bike=SCOOT
	town.yaw=-PI/2
	update_town()
	set_goal(4)

func jump(pos,yaw=0.,pitch=-.045):
	body.position=pos+Vector3.UP*.009
	body.velocity=Vector3.ZERO
	body.rotation.y=yaw
	camera.position.y=1.62
	camera.rotation.x=pitch
	target=""

func bike_toggle():
	if riding:
		riding=false
		bike_sensor.collision_layer=2
		ride_speed=0.
		camera.position.y=1.62
		scooter.visible=true
		toast("Мопед припаркован")
		return
	if body.position.distance_to(scooter.position)>2.7:
		town.goal=4
		show_tasks=true
		return toast("Подойдите к мопеду   •   C — карта")
	if held>=0: return toast("Сначала верните коробку")
	if mop_equipped: toggle_mop()
	riding=true
	bike_sensor.collision_layer=0
	jump(scooter.position,scooter.rotation.y,-.145)
	sound("door")

func drive(dt,side,gas):
	body.rotate_y(-side*dt*1.94)
	ride_speed=move_toward(ride_speed,-gas*(19. if town.changes[4] else 14.) if gas<=0 else -4.,dt*(9. if gas else 15.))
	body.velocity=-body.basis.z*ride_speed+Vector3.DOWN*.3
	var old=body.position
	body.move_and_slide()
	var p=body.position
	var world=p-district.position
	var inside=absf(p.x)<16.5 and p.z<5.96 and p.z> -5.65 and absf(p.x)<6.2+5.2*(int(equipment[5 if p.x<0 else 0])+int(equipment[11 if p.x<0 else 10]))
	for center in LOTS:
		if absf(world.x-center.x)<6.2 and absf(world.z-center.z)<5.35: inside=true
	if absf(world.x-TOWER.x)<8.1 and absf(world.z-TOWER.z)<7.3: inside=true
	for center in [HQ,HOME]:
		if absf(world.x-center.x)<7.8 and absf(world.z-center.z)<5.96: inside=true
	if absf(world.x-BANK.x)<7.1 and absf(world.z-BANK.z)<6.3: inside=true
	if absf(p.x)<4.8 and absf(p.z+10)<4.2: inside=true
	if inside:
		body.position=old
		ride_speed=0.
		toast("V   •   Припаркуйте мопед у входа")
	camera.position.y=1.48
	scooter.position=Vector3(body.position.x,0,body.position.z)
	scooter.rotation.y=body.rotation.y
	town.bike=scooter.position
	town.yaw=scooter.rotation.y

func film(kind):
	movie=kind
	beacon.hide()
	film_time=0.
	film_start=body.position
	film_yaw=body.rotation.y
	film_pitch=camera.rotation.x
	body.velocity=Vector3.ZERO
	widgets.prompt.hide()
	quest_panel.hide()
	ride_tip.show()
	if kind=="tower":
		town.cinema=true
		ride_speed=0.
		movie_text.text="СЕВЕР   /   Деловой центр     •     Пробел   Пропустить"
	elif kind=="lift":
		lift_dir=1 if body.position.y<10 else -1
		lift_cage.show()
		sound("door")
		movie_text.text="ЛИФТ"
	elif kind=="weigh":
		movie_text.text="Контрольное взвешивание"
		wipe(sample_prop)
		product(sample_prop,Vector3.ZERO,town.sample.item)
		sample_prop.show()
		jump(SCALE_POS+Vector3(0,0,1.31),0,-.26)

func advance_film(dt):
	film_time+=dt
	var t=clampf(film_time/3.2,0.,1.)
	if movie=="tower":
		var u=smoothstep(0.,.48,t)*(1.-smoothstep(.59,1.,t))
		var delta=body.position-TOWER-district.position
		body.rotation.y=lerp_angle(film_yaw,atan2(delta.x,delta.z),u)
		camera.rotation.x=lerpf(film_pitch,atan2(37.,Vector2(delta.x,delta.z).length()),u)
	elif movie=="lift":
		var u=smoothstep(.04,.93,t)
		var k=u if lift_dir==1 else 1.-u
		# Glass lift on the rear facade.
		camera.global_position=district.position+TOWER+Vector3(0,1.63+33.*k,-7.42)
		body.rotation.y=0
		camera.rotation.x=-.23
		movie_text.text="СЕВЕР    •    Этаж  %02d   "%(1+roundi(k*11))+("↑" if lift_dir==1 else "↓")
	elif movie=="weigh":
		sample_prop.position.y=1.33+.46*(1.-smoothstep(0.,.56,t))
		sample_prop.rotation.y=sin(t*PI)*.87
		var weight=roundi(town.sample.real*smoothstep(.46,.79,t))
		movie_text.text="ВЕСЫ   •   "+str(weight)+" г"
		camera.position.z=-.49*sin(t*PI)
	if t<1: return
	var finished=movie
	movie=""
	camera.position=Vector3(0,1.62,0)
	ride_tip.hide()
	if finished=="lift":
		lift_cage.hide()
		jump(district.position+TOWER+Vector3(0,33 if lift_dir==1 else 0,-3.15),PI)
		sound("door")
		toast("12 этаж   •   Кабинет 1201" if lift_dir==1 else "1 этаж   •   Выход")
	elif finished=="weigh":
		sample_prop.hide()
		weight_result()
	else:
		body.rotation.y=film_yaw
		camera.rotation.x=film_pitch

func town_tick(dt):
	town_clock+=dt
	var rel=body.position-district.position-TOWER
	if not town.cinema and absf(rel.x)<10 and rel.z>7.5 and rel.z<20 and rel.y<3 and not seated:
		film("tower")
	for j in visitors.size():
		var actor=visitors[j]
		var side=1 if j%2 else -1
		actor.position=Vector3(side*wrapf(town_clock*1.37+17.29*j,-74.,74.),0,[-25.,18.5,60.3][j%3])
		actor.rotation.y=side*PI2
		actor.visible=actor.global_position.distance_squared_to(body.position)<2600
		if actor.visible:
			for leg in [-1,1]: actor.get_node("Foot"+str(leg)).rotation.x=.34*sin(town_clock*7+j)*leg
	for i in kiosks.size():
		if i==town.home or (LOTS[i]+district.position).distance_to(body.position)>25: continue
		var walker=kiosks[i].shopper
		var path=[Vector3(0,0,4.7),Vector3(-2,0,2.4),Vector3(-2,0,-2.8),Vector3(-2,0,-2.8),Vector3(-1.2,0,2.37),Vector3(2.36,0,2.25),Vector3(2.36,0,2.25),Vector3(0,0,4.7)]
		var phase=fmod(town_clock*.36+float(i),7.)
		var j=int(phase)
		walker.position=path[j].lerp(path[j+1],phase-j)
		var heading=path[j+1]-path[j]
		walker.rotation.y=lerp_angle(walker.rotation.y,atan2(heading.x,heading.z) if heading.length()>.1 else PI,minf(1,dt*6))
		for s in [-1,1]:
			walker.get_node("Foot"+str(s)).rotation.x=.34*sin(town_clock*8)*s if heading.length()>.1 else 0.
	if seated and visitor_id>=0:
		var goal=Vector3(.22+office_side*1.96,0,-9.74)
		guest.position=guest.position.move_toward(goal,dt*1.56)
		var dist=guest.position.distance_to(goal)
		var look=body.position-guest.position
		guest.rotation.y=lerp_angle(guest.rotation.y,atan2(look.x,look.z) if dist<.68 else -office_side*PI2,minf(1,dt*6))
		body.rotation.y=lerp_angle(body.rotation.y,atan2(look.x,look.z),minf(1,dt*5))
		camera.rotation.x=lerpf(camera.rotation.x,-.075,minf(1,dt*5))
		for leg in [-1,1]:
			var stride=.39*sin(town_clock*8)*leg*minf(1,dist*3.)
			guest.get_node("Foot"+str(leg)).rotation.x=stride
			guest.get_node("Arm"+str(leg)).rotation.x=-stride*.76
		if dist<.04: visitor_dialog()

func town_interaction():
	if riding:
		bike_toggle()
		return true
	if seated:
		if visitor_id<0: call_visitor()
		return true
	if target not in CITY_ACTIONS: return false
	if town.lost and target not in ["rival","ride","lift","reception"]:
		toast("Сначала арендуйте новое помещение")
		return true
	match target:
		"ride": bike_toggle()
		"lift": film("lift")
		"reception":
			var a=overlay("reception",718,348)
			heading(a,718,"Добро пожаловать в «Север»","Регистрация и сопровождение бизнеса")
			txt(a,36,125,647,112,"Пройдите по зелёной дорожке к лифту и нажмите E.\nНа 12-м этаже идите прямо в кабинет 1201.\nВ договоре проверьте владельца и право на магазин.",19,INK)
			button(a,35,266,648,55,"К лифту",resume)
		"bankdesk": bank_screen()
		"deed": document()
		"rival": competitor(target_id)
		"boss": sit_down()
		"scale":
			if town.sample.is_empty(): toast("Купите образец в магазине конкурента")
			else: film("weigh")
		"desk":
			var a=overlay("desk",655,275)
			heading(a,655,"Управление магазином","Кабинет находится за торговым залом.")
			button(a,32,144,279,72,"Компьютер   /   Tab",tablet,SOFT)
			button(a,323,144,300,72,"В кабинет",go_office)
		"to_store":
			jump(Vector3(Plan.ENTRANCE.x,0,4.52))
	return true

func go_office():
	if mop_equipped: toggle_mop()
	resume()
	jump(Vector3(.34,0,-7.24),0,-.17)
	toast("E у стола   •   Приём сотрудников")

func record(message):
	resume()
	sound("cash")
	if not save_game(): toast("Не удалось сохранить",true)
	else: toast(message)

func bank_screen():
	var due=bank_due()
	var a=overlay("bankdesk",780,540)
	heading(a,780,"Банк «Север»","Платёжное поручение   /   День "+str(shift))
	var card=panel(a,32,123,716,249,WHITE)
	var labels=["Получатель","Помещение","Аренда за смену","Оплачено сегодня","Долг прошлой смены"]
	var vals=["Городская недвижимость",NAMES[town.home],money(lease_today()),money(town.bank_paid),money(town.arrears)]
	for i in 5:
		txt(card,22,10+46*i,316,44,labels[i],18,MUTED)
		txt(card,324,10+46*i,366,44,vals[i],19,INK,2)
	txt(a,35,383,707,46,"Подпись подтверждает перевод только за аренду. Баланс "+money(funds),16,MUTED)
	if due: button(a,32,452,716,59,"Подписать и заплатить   "+money(due),pay_bank)
	else: button(a,32,452,716,59,"Оплачено   /   Забрать квитанцию",resume)

func pay_bank():
	var due=bank_due()
	if due<=0: return
	if funds<due: return toast("Недостаточно денег",true)
	funds-=due
	town.paid_today+=due
	town.goal=3 if payroll_due() else (2 if shift>=town.deed else 0)
	town.bank_paid=lease_today()
	town.arrears=0
	record("Аренда оплачена   •   "+money(due))

func document():
	if town.signed>0 and town.deed-shift>0:
		return toast("Всё подписано. Следующий срок — день "+str(town.deed))
	var fake=town.fake
	var fee=160 if town.cycle%2 else 0
	var a=overlay("deed",838,639)
	heading(a,838,"Кабинет 1201","Виктор Сергеевич   /   «Нужно подписать документы для вашего бизнеса».")
	var paper=panel(a,33,125,772,343,WHITE)
	txt(paper,25,11,721,54,"СОГЛАШЕНИЕ   №  "+str(870+town.cycle)+"   /   «МЯТА»",23)
	panel(paper,24,70,724,1,SOFT)
	txt(paper,24,81,731,51,"1. Объект договора   •   "+NAMES[town.home]+" и сеть торговых точек.",18)
	var line="2. После подписания управление и имущество переходят\n   в собственность ООО «Север Плюс» без компенсации." if fake else "2. После подписания все торговые точки и имущество\n   остаются в собственности владельца «Мяты»."
	txt(paper,24,134,731,70,line,18,INK,0,false)
	txt(paper,24,210,731,53,"3. Регистрационный сбор при подписании   •   "+money(fee),18)
	txt(paper,24,278,716,42,"Срок подачи   /   до конца дня "+str(town.deed),17,MUTED)
	txt(a,34,473,774,59,"Сверьте пункт 2. Правильный договор сохраняет за вами право собственности.",17,MUTED)
	button(a,33,547,371,60,"Вернуть на проверку",reject_deed,SOFT)
	button(a,416,547,389,60,"Подписать",sign_deed)

func reject_deed():
	if town.fake:
		town.fake=false
		save_game()
		document()
		toast("Подмена выявлена. Выдан новый экземпляр")
	else: toast("Ошибок нет. Проверьте владельца в пункте 2")

func sign_deed():
	if town.fake:
		var a=overlay("risk",743,336)
		heading(a,743,"Передача собственности","По пункту 2 вы передаёте все магазины другой компании.")
		txt(a,36,121,678,86,"Вы потеряете помещения, товар и команду.\nЧтобы сохранить бизнес, откажитесь от передачи.",20,RED)
		button(a,33,234,329,65,"Отказаться",reject_deed,MINT)
		button(a,375,234,335,65,"Передать бизнес",lose_business.bind("Подписана передача собственности"),RED,WHITE)
		return
	var fee=160 if town.cycle%2 else 0
	if funds<fee: return toast("Не хватает денег на сбор",true)
	funds-=fee
	town.paid_today+=fee
	town.cycle+=1
	town.goal=1 if bank_due() else (3 if payroll_due() else 0)
	town.signed=shift
	town.deed=shift+3
	town.fake=randi()%2==1
	record("Регистрация продлена до дня "+str(town.deed))

func sit_down():
	seated=true
	jump(Vector3(.22,0,-12.16),PI,-.13)
	camera.position.y=1.38
	call_visitor()

func stand_up():
	seated=false
	visitor_id=-1
	guest.hide()
	jump(Vector3(2.51,0,-10.65),PI2)

func call_visitor():
	for id in workers():
		if salary(id)>0 and id!=town.get("company",{}).get("late",-1):
			visitor_id=id
			guest.queue_free()
			guest=person([9,16,5,2,9,16][id])
			guest.get_node("Basket").hide()
			shape(guest,Vector3(0,1.055,.15),Vector3(.36,.49,.055),UNIFORMS[id] if id<3 else INK)
			label3(guest,Vector3(0,1.16,.183),JOBS[id],.059,LIME)
			guest.position=Vector3(office_side*5.13,0,-9.6)
			guest.rotation.y=-PI2*office_side
			toast("На приём идёт "+JOBS[id])
			return
	town.goal=1 if bank_due() else (2 if shift>=town.deed else 0)
	toast("Все зарплаты выданы   •   WASD встать" if payroll_due()==0 else "Сотрудник ещё в пути")

func visitor_dialog():
	var id=visitor_id
	var request=(id+shift)%3==1 and id not in town.asked
	var a=overlay("salary",742,323)
	a.position.y=448
	a.get_parent().get_child(0).modulate.a=.38
	heading(a,742,JOBS[id]+"   /   "+money(salary(id)),"Выдайте, пожалуйста, зарплату. Баланс магазина "+money(funds))
	if request:
		txt(a,35,119,679,64,"Можно мне сегодня уйти пораньше?\nЕсли отпустите, до следующей смены я работать не смогу.",17)
		button(a,32,220,330,66,"Выдать и отпустить",pay_worker.bind(true))
		button(a,376,220,334,66,"Выдать без отгула",pay_worker.bind(false),SOFT)
	else:
		txt(a,35,121,679,64,"В сумму включены долги за прошлую смену.",18)
		button(a,32,220,678,66,"Выдать   "+money(salary(id)),pay_worker.bind(false))

func pay_worker(leave):
	var id=visitor_id
	if id<0 or salary(id)==0: return
	var cost=salary(id)
	if funds<cost: return toast("Недостаточно денег",true)
	funds-=cost
	town.paid_today+=cost
	town.payroll.erase(id)
	town.paid.append(id)
	town.asked.append(id)
	if leave:
		town.leave.append(id)
		rating=mini(100,rating+2)
		if id<3:
			var worker=crew[id]
			if worker.item>=0: crates.push_front(worker.item)
			wipe(worker.model.get_node("Parcel"))
			worker.item=-1
			worker.route=[]
			worker.unload=0.
			worker.model.position=worker.home
			worker.model.hide()
			refresh_delivery()
		else: staff[id-3].hide()
	visitor_id=-1
	guest.hide()
	record("Зарплата выдана")
	if seated: sit_down()

func competitor(i):
	var site=town.sites[i]
	var a=overlay("rival",829,630)
	if town.lost:
		heading(a,829,"Аренда   /   "+NAMES[i],"Освободившееся помещение. Новый старт с базовой мебелью.")
		txt(a,36,151,758,240,"Залог   "+money(400+i*100)+"\nВаш резерв   "+money(funds)+"\n\nПонадобится заново нанять команду и расширять зал.\nНачальный запас и первая витрина уже внутри.",20)
		button(a,35,503,755,70,"Открыть новый магазин здесь",lease_site.bind(i))
		return
	heading(a,829,NAMES[i]+"   /   Уровень "+str(site.level),("Ваш филиал" if site.owned else "Магазин конкурента")+"   •   Продано "+str(site.sales)+"   •   Осталось "+str(site.stock))
	for j in 4:
		var id=site_item(i,j)
		var row=panel(a,33,122+j*77,761,69,WHITE)
		icon(row,12,6,43,56,id)
		txt(row,67,0,228,67,GOODS[id],20)
		txt(row,303,0,175,67,"У нас  "+money(prices[id]),16,MUTED)
		button(row,489,9,253,50,"Купить   "+money(other_price(i,id)),sample_buy.bind(i,id),SOFT,INK,18)
	txt(a,35,442,754,57,"Образец можно проверить на весах в кабинете. Баланс "+money(funds),17,MUTED)
	if site.owned:
		button(a,33,526,362,65,"Выручка   "+money(site.till),collect_site.bind(i))
		if site.level<3: button(a,407,526,388,65,"Улучшить   1 200 ₽",upgrade_site.bind(i),INK,PAPER)
		else: txt(a,408,526,380,65,"Максимальный уровень",18,MUTED,1)
	else:
		button(a,33,526,761,65,"Предложить выкуп   "+money(site_value(i)),offer.bind(i))

func site_value(i): return 3200+town.sites[i].level*1250
func other_price(i,id): return roundi(RETAIL[id]*(.82+.045*((i*7+id+shift)%8)))

func offer(i):
	var a=overlay("offer",733,354)
	heading(a,733,"Выкуп   /   "+NAMES[i],"Стоимость "+money(site_value(i))+"   •   Баланс "+money(funds))
	txt(a,35,121,663,120,"Управляющий сам ведёт продажи и пополняет товар.\nАренда вырастет на 65 ₽ в день. Забрать выручку\nи улучшить филиал можно у его кассы.",19)
	button(a,33,268,668,55,"Подписать договор и купить",buy_site.bind(i))

func buy_site(i):
	var site=town.sites[i]
	if site.owned or i==town.home: return
	if funds<site_value(i): return toast("Не хватает денег на выкуп",true)
	funds-=site_value(i)
	expenses+=site_value(i)
	site.owned=true
	site.till=0
	update_town()
	record("Открыт филиал   •   "+NAMES[i])

func upgrade_site(i):
	var site=town.sites[i]
	if not site.owned or site.level>=3: return
	if funds<1200: return toast("Недостаточно денег",true)
	funds-=1200
	expenses+=1200
	site.level+=1
	update_town()
	record("Филиал улучшен")

func collect_site(i):
	var site=town.sites[i]
	if not site.owned or site.till<=0: return toast("Касса пока пуста")
	funds+=site.till
	town.branch_income+=site.till
	site.till=0
	record("Выручка получена")

func trade_sites():
	for i in LOTS.size():
		if i==town.home: continue
		var site=town.sites[i]
		var count=mini(site.stock,4+site.level*3+randi_range(0,3))
		site.sales+=count
		site.till+=count*(19+site.level*7)
		site.stock=14+site.level*6
		if not site.owned:
			site.growth+=count
			if site.growth>=14 and site.level<3:
				site.level+=1
				site.growth=0
	update_town()

func competition_factor():
	var pressure=0.
	for i in LOTS.size():
		var site=town.sites[i]
		if i!=town.home and not site.owned:
			pressure+=.012*(site.level-1)
	return 1.-pressure

func sample_buy(i,id):
	if town.sample.size(): return toast("Сначала взвесьте предыдущий образец")
	var price=other_price(i,id)
	var site=town.sites[i]
	if site.stock<=0: return toast("Поставка будет завтра")
	if funds<price: return toast("Недостаточно денег",true)
	var weights=[[300,450,1000,700],[400,120,180,250],[200,180,250,300],[120,90,200,100],[180,160,240,140],[250,80,350,150],[320,400,800,430],[450,200,400,100],[300,450,1000,700]]
	var grams=weights[i][id-site_item(i,0)]
	funds-=price
	expenses+=price
	site.sales+=1
	site.stock-=1
	if site.owned: site.till+=int(price*.22)
	town.sample={"item":id,"grams":grams,"real":grams+randi_range(-12,5),"from":i,"price":price}
	town.goal=3
	update_town()
	record("Образец куплен   •   Весы в кабинете")

func weight_result():
	var sample=town.sample
	var diff=sample.real-sample.grams
	var a=overlay("weight",715,414)
	heading(a,715,"Контрольная закупка",NAMES[sample.from]+"   /   "+GOODS[sample.item]+"   •   "+money(sample.price))
	icon(a,48,140,130,176,sample.item)
	txt(a,212,129,472,147,"На упаковке    %d г\nНа весах         %d г\nРазница         %+d г"%[sample.grams,sample.real,diff],22)
	txt(a,212,276,473,39,"Недовес" if diff<0 else "Вес соответствует заявленному",17,RED if diff<0 else MUTED)
	button(a,34,341,648,49,"Завершить проверку",resume)
	town.sample={}
	save_game()

func debt_warning():
	if town.arrears or not town.payroll.is_empty() or shift>=town.deed:
		return "Если закончить день сейчас, вы потеряете бизнес!"
	return "Оплатите аренду и зарплаты. Долг переносится на одну смену."

func day_risk():
	if town.arrears>0: return "Долг за аренду прошлой смены"
	if not town.payroll.is_empty(): return "Не погашен долг по зарплате"
	if shift>=town.deed: return "Истёк срок договора"
	return ""

func day_rollover():
	town.arrears=bank_due()
	town.bank_paid=0
	for id in workers():
		if salary(id)>0: town.payroll[id]=salary(id)
	town.paid=[]
	town.leave=[]
	town.asked=[]
	town.paid_today=0
	town.branch_income=0
	town.goal=1 if town.arrears>0 else (3 if town.payroll.size() else 2)
	for i in crew_size(): crew[i].model.show()

func lose_business(reason):
	lost_reason=reason
	# Reset the retail simulation as a unit. The other locations keep trading.
	for c in customers: c.model.queue_free()
	customers.clear()
	for mess in messes:
		mess.sensor.queue_free()
		mess.node.queue_free()
	messes.clear()
	for state in lanes:
		state.line=[]
		for field in ["scanned","total","change","paid","auto_clock"]: state[field]=0
		state.bank=false
	for w in crew:
		w.item=-1
		w.route=[]
		w.unload=0.
		w.placed=0
		w.model.position=w.home
		wipe(w.model.get_node("Parcel"))
	for key in first_day:
		set(key,bytes_to_var(first_day[key]))
	for i in 3:
		select_lane(i,false)
		update_belt()
	select_lane(0,false)
	var home=town.home
	var sites=town.sites
	start_town()
	company_start()
	refresh_facade()
	town.home=home
	town.sites=sites
	for site in sites:
		site.owned=false
		site.till=0
	town.lost=true
	town.goal=5+((home+1)%5)
	town.reason=reason
	funds=2200
	guest.hide()
	seated=false
	visitor_id=-1
	riding=false
	bike_sensor.collision_layer=2
	mop.hide()
	mop_stand.show()
	update_town()
	refresh_all()
	jump(Vector3(0,0,7.44))
	save_game()
	loss_screen()

func loss_screen():
	var a=overlay("loss",750,415)
	heading(a,750,"Бизнес потерян",town.get("reason","Истёк срок договора"))
	txt(a,35,125,688,184,"Торговые точки, товар и оборудование перешли кредиторам.\nЛичный резерв   •   2 200 ₽\n\nНажмите C, выберите помещение и подойдите к кассе\nв этом магазине, чтобы заключить новый договор.",19)
	button(a,34,329,679,55,"Искать помещение",map_screen)

func lease_site(i):
	if not town.lost or i==town.home: return
	town.bike=SCOOT
	town.yaw=-PI2
	town.home=i
	town.lost=false
	town.goal=0
	funds-=400+i*100
	update_town()
	jump(Vector3(0,0,3.8))
	refresh_all()
	record("Новое помещение   •   "+NAMES[i])


func resume():
	if menu=="salary" and visitor_id>=0: stand_up()
	super()

func toggle_mop(): pass
func company_start(): pass
const EXTRA_NAMES=["Кофе с собой","Уличная пекарня","Быстрые сканеры","Тележки для команды","Двигатель мопеда","Клуб покупателей"]
const EXTRA_INFO=["Киоск справа от входа. За каждый чек +9 ₽.","Киоск слева от входа. Каждый третий чек +42 ₽.","Кассиры сканируют товар за 0,58 с вместо 0,87 с.","Скорость доставки коробок увеличится на 30%.","Скорость мопеда вырастет с 50 до 68 км/ч.","Покупатели приходят на 20% чаще."]
const EXTRA_COSTS=[1450,1900,1350,990,700,1750]

func extra_screen():
	var a=overlay("extras",927,707)
	heading(a,927,"Новые проекты","Баланс "+money(funds)+"   •   Для основного магазина")
	for j in 6:
		var row=panel(a,29,127+80*j,869,72,WHITE,11)
		txt(row,18,3,601,37,EXTRA_NAMES[j],20)
		txt(row,18,37,661,29,EXTRA_INFO[j],16,MUTED)
		if town.changes[j]: txt(row,649,10,193,52,"Работает",18,INK,1)
		else: button(row,649,10,193,52,money(EXTRA_COSTS[j]),buy_extra.bind(j))
	button(a,29,621,869,57,"К развитию магазина",tablet.bind("grow"),SOFT)

func buy_extra(i):
	if town.changes[i]: return
	if funds<EXTRA_COSTS[i]: return toast("Недостаточно денег",true)
	funds-=EXTRA_COSTS[i]
	expenses+=EXTRA_COSTS[i]
	town.changes[i]=true
	update_town()
	sound("cash")
	extra_screen()
	save_game()

