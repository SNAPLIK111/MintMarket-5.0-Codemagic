extends "res://scripts/business.gd"

var corp:Dictionary
var sms_view
var sms_queue=[]
var sms_motion:Tween
var chair_hq=false
var chair_tween:Tween
var sleeping=false
var on_phone=false
const LIFE_ACTIONS={"bed":"Лечь спать","rest":"Отдохнуть на диване","home_lift":"Лифт   /   Квартира 5","reception_home":"Консьерж","company":"Офис компании","kitchen":"Приготовить завтрак"}
const APPS=["Магазин","Резюме","Отчёты","Входящие","Договоры","Компания","Входы","Партнёры"]
const BADGES=["М","Р","↗","@","Д","К","⇄","%"]
const TINTS=["25966d","5c65ae","2183ba","356eee","b2693f","087c81","7450b4","b54567"]

func company_start():
	if not town.has("company"):
		town.company={"hq":false,"deputy":false,"mail":[],"history":[],"due":0,"late":-1,"night":false,"ad":0,"partner":false,"signed":0,"coffee":0,"notice":0,"invite":false,"merger":false,"lastcall":0,"placed":0,"approved":false}
	corp=town.company
	for actor in lobby_people: actor.visible=corp.hq
	if corp.mail.is_empty():
		message("Мята","P открывает телефон. Работа начинается у магазина. Компьютер и приём сотрудников — за столом директора.",false)
	if not sms_view:
		sms_view=Control.new()
		root_ui.add_child(sms_view)
		sms_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sms_view.hide()

func message(sender,words,alert=true):
	if corp.is_empty(): return
	var letter=[sender,words,shift]
	corp.mail.push_front(letter)
	if corp.mail.size()>45: corp.mail.pop_back()
	if alert: sms_queue.append(letter)

func phone_shell(parent,x,y):
	var shell=panel(parent,x,y,350,658,"090e19",46)
	panel(shell,5,5,340,648,"394454",43)
	var screen=panel(shell,10,10,330,638,"0d1d39",40)
	screen.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	var bg=icon(screen,0,0,330,638,"phone")
	bg.stretch_mode=TextureRect.STRETCH_SCALE
	panel(screen,106,11,118,29,"050b13",18)
	panel(screen,199,21,9,9,"20344b",6)
	var mins=int(clock_time*3)+480
	txt(screen,20,10,80,30,"%02d:%02d"%[mins/60,mins%60],15,WHITE)
	txt(screen,229,10,75,30,"5G   86%",13,WHITE,2)
	panel(screen,107,619,116,5,WHITE,3)
	return screen

func sms_step():
	if sms_queue.is_empty() or sms_view.visible or movie!="" or menu!="" or sleeping or not session_active: return
	if meme.is_playing(): return
	var letter=sms_queue.pop_front()
	wipe(sms_view)
	sms_view.show()
	sms_view.position=Vector2(1045,876)
	sms_view.rotation=.159
	var face=phone_shell(sms_view,0,0)
	txt(face,18,57,294,53,"Сообщения",27,WHITE)
	var card=panel(face,13,121,304,193,"f2f6f7fa",21)
	txt(card,15,12,270,33,letter[0],17,INK)
	var words=txt(card,15,47,274,127,"",16,INK,0,false)
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words.clip_text=true
	words.text=letter[1]
	words.size=Vector2(274,127)
	txt(face,18,333,290,43,"Телефон   /   Сообщения" if touch_mode else "P   Открыть телефон",16,WHITE,1)
	sound("sms",-5)
	sms_motion=create_tween()
	sms_motion.set_parallel(true)
	sms_motion.tween_property(sms_view,"position",Vector2(1045,278),.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	sms_motion.tween_property(sms_view,"rotation",-.025,.51)
	sms_motion.chain().tween_property(sms_view,"position:y",864.,.38).set_delay(4.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	sms_motion.chain().tween_callback(sms_view.hide)

func hide_sms():
	if sms_view and sms_view.visible:
		if sms_motion: sms_motion.kill()
		sms_view.hide()

func overlay(key,w=866,h=583):
	hide_sms()
	return super(key,w,h)

func phone():
	hide_sms()
	sound("tap")
	menu="phone"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	wipe(modal)
	panel(modal,-3000,-3000,7200,7200,"03132055",0)
	var mount=Control.new()
	modal.add_child(mount)
	mount.position=Vector2(979,865)
	mount.rotation=.107
	var face=phone_shell(mount,0,0)
	var motion=mount.create_tween().set_parallel(true)
	motion.tween_property(mount,"position:y",68.,.31).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(mount,"rotation",0.,.31)
	txt(face,19,53,300,49,"Мой день",30,WHITE)
	txt(face,21,104,300,27,"День "+str(shift)+"    •    "+money(funds),16,PAPER)
	var actions=["Объявить начало смены","Сообщения","Переговоры","Карта города","Команда","Сетевая игра","Убрать телефон"]
	if opened: actions[0]="Закрыть смену"
	elif town.get("deadline",false): actions[0]="Завершить отчёт"
	elif corp.night: actions[0]="Маршрут домой"
	elif closing: actions[0]="Закрываем магазин"
	for i in actions.size():
		var col=[LIME,"203c5a","203c5a","203c5a","203c5a","203c5a","142636"][i]
		button(face,16,154+64*i,298,55,actions[i],phone_action.bind(i),col,DARK if i==0 else WHITE,17)
	if not test_mode: get_viewport().set_input_as_handled()

func phone_action(id):
	match id:
		0:
			resume()
			if corp.night: set_goal(14)
			else: request_shift()
		1: mail_screen()
		2: negotiate()
		3: map_screen()
		4:
			if corp.late>=0: late_screen()
			else: tablet("team")
		5: session_screen()
		6: resume()

func late_screen():
	var id=corp.late
	if id<0: return tablet("team")
	var a=overlay("late",788,405)
	heading(a,788,"Опоздание   /   "+JOBS[id],"До прибытия около "+str(ceili((corp.due-clock_time)*3))+" игровых минут")
	txt(a,35,131,710,72,"Дождаться сотрудника или оплатить поездку на такси?\nТакси доставит сотрудника за три игровые минуты.",18)
	button(a,34,232,349,61,"Подождать",resume,SOFT)
	button(a,401,232,352,61,"Вызвать такси   /   70 ₽",staff_taxi)
	button(a,34,314,719,54,"Открыть команду",tablet.bind("team"),SOFT)

func staff_taxi():
	if corp.late<0 or corp.due-clock_time<=1.: return toast("Сотрудник уже подходит")
	if funds<70: return toast("Недостаточно денег")
	funds-=70
	expenses+=70
	corp.due=clock_time+1.
	message(JOBS[corp.late],"Спасибо за такси! Скоро буду.")
	resume()

func request_shift(): pass
func session_screen(): pass

func desktop():
	sound("keys")
	var a=overlay("desktop",1224,695)
	var bg=icon(a,0,0,1224,695,"desktop")
	bg.stretch_mode=TextureRect.STRETCH_SCALE
	for i in 8:
		var col=int(i/4)
		var y=35+(i%4)*143
		var x=25+col*151
		button(a,x+34,y,72,72,BADGES[i],open_app.bind(i),TINTS[i],WHITE,31)
		txt(a,x,y+78,140,41,APPS[i],17,WHITE,1)
	var feed=panel(a,767,37,418,508,"0d2539da",24)
	txt(feed,23,19,358,43,"Мята    /    День "+str(shift),24,WHITE)
	txt(feed,23,66,368,40,"Почта руководителя",18,MINT)
	for i in mini(corp.mail.size(),3):
		var letter=corp.mail[i]
		var y=120+i*118
		txt(feed,23,y,367,32,letter[0],17,LIME)
		var row=txt(feed,23,y+32,368,72,"",15,WHITE,0,false)
		row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		row.clip_text=true
		row.text=letter[1]
		row.size=Vector2(368,72)
		row.max_lines_visible=3
	panel(a,0,622,1224,73,"0b1429ee",0)
	icon(a,22,629,57,57,"logo")
	txt(a,91,633,386,48,"МЯТА    •    Рабочий стол",18,WHITE)
	button(a,469,633,246,49,"Приём сотрудников",invite_staff,MINT,INK,17)
	button(a,732,633,175,49,"Телефон",phone,"254262",WHITE,17)
	button(a,927,633,266,49,"Закрыть    /    Esc",resume,"254262",WHITE,17)

func open_app(i):
	match i:
		0: tablet()
		1: resumes()
		2: reports()
		3: mail_screen()
		4: paperwork()
		5: company_screen()
		6: entrance_screen()
		7: negotiate()

func sheet(title,sub):
	var a=overlay("work",937,697)
	heading(a,937,title,sub)
	button(a,34,617,422,56,"Рабочий стол",desktop,SOFT)
	button(a,471,617,430,56,"Закрыть",resume)
	return a

func mail_screen(offset=0):
	var a=sheet("Сообщения","Архив компании   /   "+str(corp.mail.size())+" сообщений")
	for i in mini(4,corp.mail.size()-offset):
		var letter=corp.mail[offset+i]
		var row=panel(a,33,121+105*i,870,97,WHITE)
		txt(row,15,5,267,36,letter[0]+"   •   "+str(letter[2]),17,INK)
		var line=txt(row,15,40,832,49,"",16,MUTED,0,false)
		line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		line.clip_text=true
		line.text=letter[1]
		line.size=Vector2(832,49)
	if offset>0: button(a,38,546,204,53,"Новее",mail_screen.bind(offset-4),SOFT)
	if offset+4<corp.mail.size(): button(a,701,546,193,53,"Старее",mail_screen.bind(offset+4),SOFT)

func resumes():
	var a=sheet("Резюме","Найм в основной магазин. Вкладка «Команда» управляет автоматической выкладкой.")
	for i in 5:
		var row=panel(a,32,122+i*94,871,82,WHITE)
		txt(row,16,5,620,37,["Максим   /   Выкладка","Лера   /   Выкладка","Егор   /   Кассир","Марина   /   Заместитель","Группа снабжения"][i],21)
		txt(row,16,41,620,31,["Пополняет полки. 100 ₽ за смену.","Помогает с доставкой. 100 ₽ за смену.","Обслуживает первую кассу. 180 ₽ за смену.","Зарплаты и контроль филиалов. 150 ₽ за смену.","Аня уже работает. Настройте режим выкладки."][i],16,MUTED)
		var hired=[upgrades[3],upgrades[4],upgrades[1],corp.deputy,false][i]
		if hired: txt(row,630,11,220,58,"Принят",17,INK,1)
		else: button(row,631,13,221,55,["1 400 ₽","2 100 ₽","1 800 ₽","3 000 ₽","Команда"][i],hire.bind(i))

func hire(id):
	if id==4: return tablet("team")
	if id==3:
		if corp.deputy: return
		if funds<3000: return toast("Недостаточно денег",true)
		funds-=3000
		expenses+=3000
		corp.deputy=true
		message("Марина","Я принята. Мне можно поручить выдачу зарплат и сбор доходов филиалов в разделе «Компания».")
		save_game()
	else:
		var index=[3,4,1][id]
		if id==1 and not upgrades[3]: return toast("Сначала наймите Максима")
		buy_upgrade(index)
		if not upgrades[index]: return
		message("Кадры","В команду принят новый сотрудник.")
	resumes()

func reports():
	var a=sheet("Отчёты","Данные текущей смены и последние закрытые смены")
	for i in crew_size():
		var row=panel(a,33,123+65*i,870,57,WHITE)
		txt(row,15,4,250,49,JOBS[i]+"   /   Выкладка",18)
		txt(row,326,4,510,49,"Выложено коробок   "+str(crew[i].placed),17,MUTED,2)
	txt(a,35,327,813,52,"Чеков   "+str(sold)+"     •     Уборка   "+str(cleaned)+"     •     Филиалы   "+money(town.branch_income),19)
	for i in mini(3,corp.history.size()): txt(a,36,389+i*44,846,42,corp.history[i],17,MUTED)
	button(a,36,537,859,52,"Финансы и кредит",tablet.bind("stats"),SOFT)

func company_screen():
	var count=0
	var revenue=0
	for site in town.sites:
		if site.owned:
			count+=1
			revenue+=site.till
	var a=sheet("Компания","У вас магазинов   "+str(count+1)+"     •     Доход в кассах филиалов    "+money(revenue))
	txt(a,34,122,850,42,"Офис    /    Северная набережная",23)
	txt(a,34,168,863,59,"Для покупки откройте хотя бы одно крыло или приобретите филиал.\nВ офисе работают менеджеры, а вы можете управлять всеми магазинами.",17,MUTED)
	button(a,34,247,864,59,"Маршрут в офис" if corp.hq else "Купить офис   •   5 500 ₽",buy_hq)
	txt(a,35,327,849,39,"Заместитель   /   Марина",22)
	if corp.deputy:
		button(a,35,389,420,59,"Выдать зарплаты   "+money(payroll_due()),delegate_pay,SOFT)
		button(a,471,389,426,59,"Собрать доходы",delegate_collect,SOFT)
	else: button(a,35,389,862,59,"Открыть резюме",resumes,SOFT)
	txt(a,35,468,861,56,"Филиалы обслуживаются управляющими. Ставка заместителя входит в расчёт\nс банком. Для приёма одного сотрудника нажмите кнопку ниже.",16,MUTED)
	button(a,35,538,861,51,"Пригласить сотрудника",invite_staff,INK,WHITE)

func buy_hq():
	if corp.hq: return set_goal(15)
	if not wing_count() and not town.sites.any(func(s):return s.owned): return toast("Нужно крыло магазина или филиал",true)
	if funds<5500: return toast("Недостаточно денег",true)
	corp.hq=true
	funds-=5500
	expenses+=5500
	town.goal=15
	for actor in lobby_people: actor.show()
	message("Офис","Сделка закрыта. Команда ждёт вас в центральном офисе.")
	record("Офис куплен    •    C — карта")

func delegate_pay():
	if not corp.deputy: return
	var amount=payroll_due()
	if amount>funds: return toast("Недостаточно денег",true)
	if amount==0: return toast("Всем уже заплатили")
	funds-=amount
	town.paid_today+=amount
	town.paid=workers()
	town.payroll={}
	message("Марина","Зарплата перечислена всей команде. Общая сумма "+money(amount)+".")
	record("Зарплата перечислена")

func delegate_collect():
	if not corp.deputy: return
	var amount=0
	for site in town.sites:
		if site.owned:
			amount+=site.till
			site.till=0
	if amount==0: return toast("Кассы пока пусты")
	funds+=amount
	town.branch_income+=amount
	message("Марина","Перевела из филиалов "+money(amount)+".")
	record("Доходы собраны")

func invite_staff():
	if not seated or chair_hq: return toast("Сядьте за стол в кабинете магазина")
	if visitor_id>=0: return toast("Сотрудник уже идёт")
	resume()
	call_visitor()

func paperwork():
	var a=sheet("Договоры и акты","Проверка служебных документов   /   День "+str(shift))
	var card=panel(a,34,126,867,250,WHITE)
	txt(card,22,10,810,46,"Акт сверки № "+str(300+shift),22)
	txt(card,22,62,807,83,"Выложено коробок   "+str(town_count())+"\nАренда за смену   "+money(lease_today())+"      •      Выручка   "+money(sales),19,MUTED)
	if corp.signed!=shift:
		txt(card,22,157,376,68,"Укажите число коробок",17)
		var amount=SpinBox.new()
		card.add_child(amount)
		amount.position=Vector2(346,167)
		amount.size=Vector2(135,51)
		amount.max_value=999
		amount.add_theme_font_size_override("font_size",19)
		button(card,513,166,330,55,"Подписать акт",sign_check.bind(amount))
	else: txt(card,22,154,801,69,"Акт подписан    •    Рейтинг +1",18,INK)
	txt(a,35,391,866,82,"Регистрация компании в башне «Север» действует до дня "+str(town.deed)+".\nПрава на бизнес проверяйте лично в кабинете 1201.",18,MUTED)
	button(a,35,497,420,58,"Маршрут к башне",set_goal.bind(2),SOFT)
	button(a,470,497,429,58,"Переговоры",negotiate,SOFT)

func town_count():
	var n=0
	for worker in crew: n+=worker.placed
	return n

func sign_check(field):
	field.apply()
	if int(field.value)!=town_count(): return toast("Количество не совпадает с отчётом",true)
	if corp.signed==shift: return
	corp.signed=shift
	rating=mini(100,rating+1)
	sound("paper")
	message("Бухгалтерия","Акт сверки принят. Указано коробок — "+str(town_count())+".",false)
	save_game()
	paperwork()

func negotiate():
	var a=sheet("Переговоры","Предложения компаний   /   "+money(funds))
	for i in 3:
		var row=panel(a,34,126+i*154,865,141,WHITE)
		txt(row,18,8,583,43,["Радио «Мост»","Союз поставщиков","Объединение с партнёром"][i],21)
		txt(row,18,50,584,80,["Реклама на одну смену. +25% к потоку гостей.\nОплатите до открытия, чтобы получить весь эффект.","Оптовая программа. Снижение себестоимости\nновых заказов на 10% до конца игры.","Компания входит в сеть с готовым магазином.\nПереходят выручка и обязательства по аренде."][i],16,MUTED)
		var done=[corp.ad==shift,corp.partner,corp.merger][i]
		if done: txt(row,622,38,227,56,"Согласовано",17,INK,1)
		else: button(row,615,40,233,58,"Обсудить",offer_dialog.bind(i))

func offer_dialog(i):
	var a=sheet("Условия соглашения","Прочитайте обязательства до подписания")
	var target_site=-1
	for j in LOTS.size():
		if j!=town.home and not town.sites[j].owned and not network_lot(j):
			target_site=j
			break
	var price=[320,1900,6200][i]
	txt(a,34,137,857,64,["Рекламное размещение","Оптовое снабжение","Объединение компаний"][i],26)
	var details=["Радио продвигает вашу компанию до конца текущего дня.\nНовые покупатели будут приходить чаще.","Поставщик предоставляет скидку 10% на новые поставки.\nРанее оплаченные коробки остаются по прежней цене.","Партнёр передаёт вам магазин «"+NAMES[target_site]+"».\nАренда увеличится на 65 ₽ в день."][i]
	if i==2 and target_site<0: details="Нет свободной компании для объединения."
	txt(a,34,226,848,96,details,19,MUTED)
	txt(a,34,342,848,90,"Единовременная оплата    "+money(price)+"\nПрава на сеть остаются у вас.",20)
	if i!=2 or target_site>=0: button(a,34,474,864,66,"Принять условия и подписать",agree.bind(i,target_site))

func network_lot(_i): return false

func agree(i,site):
	var price=[320,1900,6200][i]
	if [corp.ad==shift,corp.partner,corp.merger][i]: return
	if price>funds: return toast("Недостаточно денег",true)
	if i==2 and (site<0 or network_lot(site) or town.sites[site].owned): return
	funds-=price
	expenses+=price
	if i==0: corp.ad=shift
	if i==1: corp.partner=true
	if i==2:
		corp.merger=true
		town.sites[site].owned=true
		update_town()
	sound("paper")
	message("Переговоры",["Реклама в эфире.","Скидка поставщика активна.","Объединение зарегистрировано."][i])
	record("Договор подписан")

func entrance_screen():
	var a=sheet("Входы","Положение дверей сохраняется вместе с расстановкой мебели.")
	txt(a,35,132,845,58,"Главный вход",25)
	txt(a,36,201,840,51,"Если проход занят, передвиньте мебель на плане зала клавишей B.",17,MUTED)
	for j in 3:
		var x=(j-1)*1.8
		button(a,35+j*292,269,278,59,["Левее","По центру","Правее"][j],move_door.bind(x),MINT if absf(Plan.ENTRANCE.x-x)<.05 else SOFT)
	txt(a,35,357,847,48,"Вход в кабинет за магазином",24)
	for i in 2:
		var side=2*i-1
		button(a,35+i*439,439,425,59,["Западная стена","Восточная стена"][i],side_door.bind(side),MINT if side==office_side else SOFT)
	txt(a,35,521,834,61,"В кабинет также можно пройти через компьютер в торговом зале.",18,MUTED)

func side_door(side):
	town.side=side
	refresh_facade()
	save_game()
	entrance_screen()

func move_door(x):
	var prev=Plan.ENTRANCE.x
	Plan.set_entry(x)
	var preview=Plan.new()
	if not preview.build(current_layout(),equipment):
		Plan.set_entry(prev)
		return toast(preview.fault,true)
	town.door=x
	refresh_facade()
	apply_layout()
	refresh_routes()
	save_game()
	entrance_screen()

func life_interact():
	if riding: return false
	if seated:
		desktop()
		return true
	if town.lost: return false
	match target:
		"company":
			if not corp.hq: company_screen()
			else: sit_at(true)
		"rest":
			if corp.night: toast("Ночевать лучше дома   •   C — карта")
			else: toast("Перерыв   •   P — проверить сообщения")
		"home_lift":
			var up=body.position.y<5
			sound("ding")
			jump((FLAT if up else HOME)+district.position+Vector3(0,0,-3.47),PI)
			toast("Этаж 5   •   Спальня слева" if up else "Этаж 1   •   Выход")
		"reception_home": toast("Ваша квартира на 5 этаже. Лифт прямо по коридору.")
		"kitchen":
			if corp.coffee==shift: toast("Кофе уже готов")
			else:
				corp.coffee=shift
				sound("chime")
				toast("Завтрак   •   Бег быстрее на 15%")
		"bed":
			if not corp.night: toast("Вернитесь после закрытия магазина")
			else: bedtime()
		_: return false
	return true

func sit_down():
	sit_at(false)

func sit_at(head):
	seated=true
	chair_hq=head
	var pos=Vector3(.22,.009,-12.16) if not head else HQ+district.position+Vector3(0,.009,-3.74)
	if chair_tween: chair_tween.kill()
	body.velocity=Vector3.ZERO
	chair_tween=create_tween().set_parallel(true)
	chair_tween.tween_property(body,"position",pos,.54).set_trans(Tween.TRANS_SINE)
	chair_tween.tween_property(body,"rotation:y",body.rotation.y+wrapf(PI-body.rotation.y,-PI,PI),.6)
	chair_tween.tween_property(camera,"rotation:x",-.109,.54)
	chair_tween.tween_property(camera,"position:y",1.469,.56)
	toast("E   •   Рабочий стол    /    WASD   Встать")

func stand_up():
	if chair_tween: chair_tween.kill()
	super()
	if chair_hq: jump(HQ+district.position+Vector3(2.85,0,-1.7),PI2)
	chair_hq=false

func after_work():
	corp.night=true
	town.goal=14
	clock_time=240
	closing=false
	report={}
	finish_lights()
	message("Дом","Рабочий день окончен. Вернитесь домой, поднимитесь на пятый этаж и лягте спать.")
	resume()
	save_game()

func finish_lights(): pass
func bedtime():
	if sleeping: return
	sleeping=true
	menu="sleep"
	hud.hide()
	hide_sms()
	wipe(modal)
	var curtain=panel(modal,-2000,-2000,5300,4800,"081320",0)
	curtain.modulate.a=0
	var title=txt(modal,0,350,1440,100,"Утро   •   День "+str(shift+1),42,PAPER,1)
	title.modulate.a=0
	var t=create_tween()
	t.tween_property(camera,"rotation:z",-.72,.7)
	t.parallel().tween_property(camera,"position:y",.93,.74)
	t.parallel().tween_property(curtain,"modulate:a",1.,.85)
	t.tween_property(title,"modulate:a",1.,.36)
	t.tween_interval(.75)
	t.tween_callback(wake)

func wake():
	camera.rotation.z=0.
	sleeping=false
	jump(FLAT+district.position+Vector3(4.38,0,.47),PI)
	corp.night=false
	corp.late=-1
	corp.due=0
	corp.invite=false
	day_rollover()
	next_day()
	town.goal=0
	sound("chime")
	message("Утро","Доброе утро! Доберитесь до магазина и сообщите о начале смены через P.")
	save_game()

func staff_today():
	if workers().size()>1 and (shift%2==0 or randf()<.33):
		var staff_ids=workers()
		corp.late=staff_ids[1+randi()%(staff_ids.size()-1)]
		corp.due=12.+randi()%14
		town.leave.append(corp.late)
		if corp.late<3:
			var w=crew[corp.late]
			if w.item>=0: crates.append(w.item)
			wipe(w.model.get_node("Parcel"))
			w.item=-1
			w.route=[]
			w.model.position=w.home
			w.model.hide()
			refresh_delivery()
		message(JOBS[corp.late],"Опаздываю. Буду через "+str(int(corp.due)*3)+" мин. по часам магазина.")
	else: message("Команда","Смена началась, все на месте.")
	corp.invite=true

func staff_updates():
	if corp.late>=0 and clock_time>=corp.due:
		var id=corp.late
		corp.late=-1
		town.leave.erase(id)
		if id<3: crew[id].model.show()
		message(JOBS[id],"Уже на месте, приступаю к работе.")
	if clock_time>152 and corp.invite:
		corp.invite=false
		if payroll_due()>0: message("Персонал","Хотим обсудить зарплату. Пригласите нас на приём через рабочий стол или поручите выплаты заместителю.")

func daily_letter():
	var msg="День "+str(shift)+"    •    Чеков "+str(sold)+"    /    Коробок "+str(town_count())+"    /    Итог "+money(report.net)
	corp.history.push_front(msg)
	if corp.history.size()>14: corp.history.pop_back()
	message("Отчёт команды",msg,false)
	for i in crew_size():
		message(JOBS[i],"За смену выложено коробок — "+str(crew[i].placed)+".",false)
	if corp.deputy: message("Марина","Филиалы отчитались. Выручку можно запросить через раздел «Компания».",false)


func update_hud():
	super()
	if not hud: return
	if target in LIFE_ACTIONS and not seated and not riding:
		widgets.prompt.visible=true
		widgets.action.text="[ E ]   "+LIFE_ACTIONS[target]
