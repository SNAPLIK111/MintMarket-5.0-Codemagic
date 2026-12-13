extends "res://scripts/shop.gd"
const DARK="102e2d"
const SOFT="e4ede6"
const MUTED="54716d"
const ORANGE="ffbb75"
const WHITE="ffffff"
const LABEL="9ec5b7"
const RED="b5432c"
const FEATURES=["Отдел «К чаю»","Кассир 01","Реклама в районе","Выкладка товаров"]
const DETAILS=["Кофе, чай, печенье и шоколад. По 8 шт. в подарок.","Сам обслуживает очередь. Зарплата 180 ₽ за смену.","Постоянный приток гостей и наплыв на 45 секунд.","Первый работник уже в команде. Можно нанять ещё двоих."]
const FEES=[2200,1800,950,1400,2100]
const WING_PRICE=2450
const CATEGORIES=["Бакалея","Напитки","К чаю","Снеки","Ферма","Выпечка","Заморозка","Азия","Обеды","Для дома","Десерты"]
var outer_wings=false
var plan_view:Control
var meme_panel:Panel
var meme:VideoStreamPlayer
var hud:Control
var modal:Control
var root_ui:Control
var widgets={}
var menu=""
var page=0
var toast_time=0.0
var shift=1
var funds=1800
var sold=0
var sales=0
var expenses=0
var financing=0
var recycling=0
var market=RETAIL.duplicate()
var rejected=0
var timer=0.0
var clock_time=0.0
var closing=false
var belt_label:Label
var scanned=0
var change=0
var paid=0
var total=0
var bank=false
var speed=1.0
var target=""
var target_id=-1
var sensitivity=1.0
var lifetime=0
var debt=0
var report={}
var auto_clock=0.0

func style(bg,r=14):
	var a=StyleBoxFlat.new()
	a.bg_color=Color(bg)
	a.set_corner_radius_all(r)
	return a

func panel(n,x,y,w,h,bg=DARK,r=16):
	var a=Panel.new()
	n.add_child(a)
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.add_theme_stylebox_override("panel",style(bg,r))
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return a

func txt(n,x,y,w,h,t,sz=20,c=INK,align=0,heavy=true):
	var a=Label.new()
	n.add_child(a)
	a.add_theme_font_override("font",bold if heavy else regular)
	a.add_theme_font_size_override("font_size",sz)
	a.add_theme_color_override("font_color",Color(c))
	a.horizontal_alignment=align
	a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	a.text=t
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return a

func icon(n,x,y,w,h,key):
	var a=TextureRect.new()
	n.add_child(a)
	a.texture=load("res://art/"+str(key)+".png")
	a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	a.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return a

func button(n,x,y,w,h,t,fn,bg=MINT,fg=DARK,sz=19):
	var a=Button.new()
	n.add_child(a)
	if touch_mode:
		for suffix in ["    [ Esc ]","    [ Enter ]","    [ Пробел ]","     [ R ]","     [ ПКМ ]","    [ B ]","   /   Tab","   /   Esc"]:
			t=t.replace(suffix,"")
	a.text=t
	a.focus_mode=Control.FOCUS_NONE
	a.add_theme_font_override("font",bold)
	a.add_theme_font_size_override("font_size",sz)
	a.add_theme_stylebox_override("normal",style(bg,11))
	a.add_theme_stylebox_override("hover",style(Color(bg).lerp(Color("90c8a9"),.35).to_html(),11))
	a.add_theme_stylebox_override("pressed",style(Color(bg).darkened(.14).to_html(),11))
	for k in ["font_color","font_hover_color","font_pressed_color"]: a.add_theme_color_override(k,Color(fg))
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	a.pressed.connect(fn)
	return a

func money(v):
	var s=str(absi(v))
	if s.length()>3: s=s.insert(s.length()-3," ")
	return ("−" if v<0 else "")+s+" ₽"

var touch_mode=OS.has_feature("ios") or OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args()

func setup_ui():
	var layer=CanvasLayer.new()
	add_child(layer)
	root_ui=Control.new()
	layer.add_child(root_ui)
	root_ui.size=Vector2(1440,810)
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	hud=Control.new()
	root_ui.add_child(hud)
	var top=panel(hud,30,26,408,82,"102e2df5",19)
	icon(top,9,10,63,63,"logo")
	txt(top,80,10,120,23,"ДЕНЬ",14,LABEL)
	widgets.day=txt(top,80,30,110,42,"",28,PAPER)
	panel(top,164,18,1,46,"41625c",0)
	widgets.status=txt(top,190,10,188,23,"",15,MINT)
	widgets.time=txt(top,190,29,150,43,"",29,PAPER)
	widgets.rate=txt(top,314,31,76,44,"",18,LIME,2)
	var cash=panel(hud,1157,26,253,82,"102e2df5",19)
	txt(cash,20,10,170,23,"БАЛАНС",14,LABEL)
	widgets.cash=txt(cash,20,29,218,43,"",30,LIME)
	var task=panel(hud,448,26,308,82,"102e2df5",19)
	widgets.task=txt(task,18,7,275,28,"",18,PAPER)
	widgets.info=txt(task,18,32,275,26,"",16,LABEL,0,false)
	panel(task,18,64,272,5,"406760",3)
	widgets.bar=panel(task,18,64,1,5,MINT,3)
	widgets.dot=panel(hud,715,400,10,10,PAPER,5)
	widgets.dot.get_theme_stylebox("panel").set_border_width_all(2)
	widgets.dot.get_theme_stylebox("panel").border_color=Color(INK)
	widgets.prompt=panel(hud,461,461,518,54,"102e2df5",14)
	widgets.action=txt(widgets.prompt,10,0,498,54,"",19,PAPER,1)
	var strip=panel(hud,30,730,823,53,"102e2ded",14)
	strip.visible=not touch_mode
	for k in 5:
		var x=[13,193,338,504,659][k]
		panel(strip,x,11,54,31,"325650",7)
		txt(strip,x,11,54,31,["TAB","ESC","F","M","B"][k],15,MINT,1)
		txt(strip,x+64,10,100,32,["Компьютер","Меню","Скорость","Швабра","План"][k],16,PAPER)
	widgets.delivery=panel(hud,30,120,352,74,"102e2df5",15)
	widgets.cargo=txt(widgets.delivery,16,6,320,29,"",17,MINT)
	widgets.carrier=txt(widgets.delivery,16,35,320,30,"",16,PAPER)
	var condition=panel(hud,766,26,381,82,"102e2df5",19)
	widgets.rating=txt(condition,18,8,355,30,"",19,LIME)
	widgets.clean=txt(condition,18,38,355,32,"",16,PAPER)
	widgets.hint=panel(hud,920,722,490,61,"102e2df5",15)
	widgets.hint_key=panel(widgets.hint,12,11,72,39,LIME,9)
	widgets.key=txt(widgets.hint_key,0,0,72,39,"",17,INK,1)
	widgets.hint_line=txt(widgets.hint,99,0,380,61,"",18,PAPER)
	modal=Control.new()
	root_ui.add_child(modal)
	widgets.note=panel(root_ui,454,121,532,55,LIME,14)
	widgets.msg=txt(widgets.note,6,0,520,55,"",18,DARK,1)
	widgets.note.hide()
	setup_meme()

func toast(t,error=false):
	toast_time=2.65
	widgets.note.show()
	widgets.msg.text=t
	widgets.note.add_theme_stylebox_override("panel",style(ORANGE if error else LIME))
	if error: sound("bad")

func goal(): return 5+mini(shift-1,8)

func update_hud():
	var mins=int(clock_time*3)+480
	widgets.time.text="%02d:%02d" % [mins/60,mins%60]
	widgets.status.text="ЗАКРЫВАЕМСЯ" if closing else ("ОТКРЫТО" if opened else "ЗАКРЫТО")
	widgets.status.add_theme_color_override("font_color",Color(MINT if opened else ORANGE))
	widgets.day.text="%02d"%shift
	widgets.rate.text="×"+str(int(speed))
	widgets.cash.text=money(funds)
	widgets.task.text="Чеки за смену     %d / %d" % [sold,goal()]
	widgets.info.text="Премия 350 ₽  •  Уровень "+str(1+int(lifetime/10))
	widgets.bar.size.x=272*minf(1,float(sold)/goal())
	var pressure="Реклама  "+str(ceili(rush))+" с" if rush>0 else "Жалоб  "+str(complaints)
	widgets.rating.text="Рейтинг  "+str(rating)+"%     •     "+pressure
	widgets.clean.text="Мусор  "+str(messes.size())+"    /    В пакете  "+str(bag_count)+"    /    Касс  "+str(1+int(equipment[3])+int(equipment[8]))
	var carrying=in_transit()
	widgets.delivery.visible=carrying>0 or (auto_stock and not crates.is_empty())
	if widgets.delivery.visible:
		widgets.cargo.text="В пути  %d     /     В фургоне  %d"%[carrying,crates.size()]
		widgets.carrier.text="Все на отгуле   •   Q забрать" if all_off() else "Работники идут к фургону"
		for i in crew_size():
			var item=crew[i].item
			if item>=0:
				widgets.carrier.text=CREW_NAMES[i]+"   •   "+GOODS[item]+"  × 8"
				break
	var key="O"
	var line="Открыть магазин"
	if held>=0:
		key="E"
		line=GOODS[held]+"  × 8    •    К полке    /    Q вернуть"
	elif waiting_count()>0:
		key="R"
		line="Кассы    •    В очередях "+str(waiting_count())
	elif mop_equipped:
		key="E"
		line="Убрать пятно    /    M убрать швабру"
	elif bag_count>0:
		key="G"
		line="Урна у левой стены"
	elif closing:
		key="F"
		line="Завершаем выкладку" if customers.is_empty() else "Ждём последних покупателей"
	elif crates.size()>0 and (not auto_stock or all_off()):
		key="Q"
		line="Забрать из фургона   •   "+GOODS[crates.back()]
	elif opened:
		line="Закрыть смену    /    Покупателей "+str(customers.size())
	widgets.key.text=key
	widgets.hint_line.text=line
	var action=""
	match target:
		"pay": action="Касса %02d   •   "%(target_id+1)+("[ E ]   Обслужить" if lanes[target_id].line.size() else "Свободна")
		"bin": action="[ E ]   Выбросить мусор   × "+str(bag_count)
		"mop": action="[ M ]   Взять или вернуть швабру"
		"spill": action="[ E ]   Вымыть пол" if mop_equipped else "[ M ]   Взять швабру"
		"trash": action="[ E ]   Подобрать мусор"
		"desk","supply": action="[ E ]   Поставки и управление"
		"pickup":
			action="[ E ]   Заказать товар"
			if crates.size(): action="[ E ]   Забрать  "+GOODS[crates.back()]+"  × 8"
			if held>=0: action="[ E ]   Вернуть коробку"
		"open": action="[ E ]   "+("Закрыть смену" if opened else "Открыть магазин")
		"stock":
			var i=target_id
			if locked(i): action="[ E ]   Открыть отдел «К чаю»"
			elif held>=0: action="[ E ]   Выложить  "+GOODS[held]+"  × 8" if held==i else "Нужна полка «"+GOODS[held]+"»"
			else: action="[ E ]   "+GOODS[i]+"    •    "+str(stock[i])+" шт.    •    "+money(prices[i])+"    /    Цена"
	widgets.prompt.visible=action!=""
	widgets.action.text=action

func locked(i):
	if i>=34: return not equipment[10+int((i-34)/8)]
	if i>=18:
		var rack_index=int((i-18)/4)
		return not equipment[int(rack_index/2)*5+1+rack_index%2]
	return i>=12 and i<16 and not upgrades[0]

func all_off():
	for index in crew_size():
		if index not in town.leave: return false
	return true

func waiting_count():
	var count=0
	for state in lanes: count+=state.line.size()
	return count

func overlay(key,w=866,h=583):
	menu=key
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	hud.hide()
	wipe(modal)
	panel(modal,-5000,-5000,12000,12000,"081d21a6",0)
	var a=panel(modal,(1440-w)*.5,(810-h)*.5,w,h,"f5f6ef",24)
	return a

func resume():
	camera.make_current()
	packing.visible=true
	cashier.visible=has_cashier(lane) and cashier.position.distance_to(body.position)>.84
	belt_label=null
	menu=""
	wipe(modal)
	hud.show()
	if not test_mode and not touch_mode: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_hud()

func heading(n,w,t,sub=""):
	txt(n,35,23,w-129,50,t,33)
	txt(n,36,75,w-74,26,sub,17,MUTED,0,false)
	button(n,w-80,28,47,45,"×",resume,SOFT,INK,29)

func tablet(section="supply"):
	var a=overlay(section,1070,708)
	var top=panel(a,16,16,1038,81,INK,15)
	icon(top,8,7,68,68,"logo")
	for j in 5:
		var code=["supply","grow","build","team","stats"][j]
		button(top,78+j*138,15,133,51,["Товары","Развитие","Оборудование","Команда","Финансы"][j],tablet.bind(code),MINT if section==code else "28504a",DARK if section==code else WHITE,16)
	txt(top,761,9,180,63,money(funds),26,LIME,2)
	button(top,971,16,49,49,"×",resume,"2e554f",PAPER,29)
	if section=="team":
		team_screen(a)
	elif section=="build":
		equipment_screen(a)
	elif section=="grow":
		txt(a,39,119,700,48,"Развитие магазина",30)
		button(a,743,117,292,52,"Ещё 6 проектов",extra_screen,INK,WHITE)
		for j in 4:
			var row=panel(a,34,185+115*j,1002,101,WHITE,14)
			txt(row,22,10,660,38,FEATURES[j],23)
			txt(row,22,48,760,37,DETAILS[j],17,MUTED,0,false)
			if j==3: button(row,775,22,204,56,"Команда   "+str(crew_size())+" / 3",tablet.bind("team"))
			elif not upgrades[j]: button(row,775,22,204,56,money(FEES[j]),buy_upgrade.bind(j))
			elif j==2:
				if rush>0: txt(row,775,22,204,56,"Пик  "+str(ceili(rush))+" с",19,INK,1)
				elif rush_cooldown>0: txt(row,775,22,204,56,"Через "+str(ceili(rush_cooldown))+" с",19,MUTED,1)
				else: button(row,775,22,204,56,"Повторить  350 ₽",campaign)
			else: txt(row,775,22,204,56,"Куплено",19,MUTED,1)
		txt(a,38,647,920,36,"Зарплата — в кабинете директора. Аренда — в банке. Карта — C.",17,MUTED)
	elif section=="stats":
		txt(a,38,117,470,52,"Сегодня   /   День "+str(shift),29)
		for j in 7:
			var row=panel(a,35,182+64*j,566,56,WHITE,12)
			txt(row,19,4,295,47,["Выручка","Закупки и улучшения","Аренда и зарплата","Покупателей обслужено","Ушли без покупок","Чеков за всё время","Долг банку"][j],18)
			txt(row,322,4,223,47,[money(sales),money(expenses),money(rent()),str(sold),str(rejected),str(lifetime),money(debt)][j],21,INK,2)
		var b=panel(a,630,182,403,255,INK,17)
		txt(b,21,19,375,43,"Оборотный кредит",23,PAPER)
		txt(b,21,74,375,64,"Банк выдаёт 2 000 ₽.\nВернуть нужно 2 200 ₽.",19,LABEL)
		button(b,21,169,361,56,"Взять кредит" if not debt else "Погасить долг",credit)
		txt(a,638,475,383,120,"За "+str(goal())+" чеков за смену — премия 350 ₽.\nКаждые 10 чеков повышают\nуровень и приток покупателей.",18,MUTED)
	else:
		var categories=CATEGORIES
		for j in categories.size():
			button(a,33+j*92,114,87,43,categories[j],flip.bind(j),INK if page==j else SOFT,PAPER if page==j else INK,14)
		for j in 5: txt(a,[99,341,480,621,820][j],164,196,30,["ТОВАР","ПОЛКА","РЫНОК","ЦЕННИК","КОРОБКА  × 8"][j],14,MUTED)
		var items=category_items()
		for j in items.size():
			var i=items[j]
			var row=panel(a,33,199+73*j,1004,66,WHITE,12)
			icon(row,16,6,39,54,i)
			txt(row,67,0,218,66,GOODS[i],20)
			if locked(i):
				var title="Нужен отдел «К чаю»   /   Развитие"
				if i>=18: title=["Нужен стеллаж","Нужен холодильник"][(page-3)%2]+(" справа" if page<5 else " слева")+"   /   Оборудование"
				if i>=34: title="Расширьте "+("правое" if i<42 else "левое")+" крыло    /    Новые отделы"
				button(row,304,10,679,46,title,unlock_page.bind(i),SOFT,MUTED,17)
				continue
			var ordered=pending_boxes(i)*8
			txt(row,307,0,135,66,str(stock[i])+(" +"+str(ordered) if ordered else "")+" / "+str(capacity(i)),17,RED if stock[i]<4 and ordered==0 else INK)
			txt(row,447,0,133,66,money(market[i]),18,MUTED)
			button(row,572,9,139,48,money(prices[i]),price_menu.bind(i),SOFT,RED if prices[i]>market[i]*1.15 else INK)
			button(row,755,9,227,48,"Купить   "+money(unit_cost(i)*8),order.bind(i))
		var info="Закройте компьютер, чтобы начать выкладку." if auto_stock else "Q — взять коробку, E — поставить на полку."
		if all_off(): info="Сегодня все на отгуле. Вернутся завтра."
		txt(a,36,641,487,53,info,16,MUTED)
		button(a,521,645,200,46,"Команда   •   "+str(crew_size())+" из 3",tablet.bind("team"),SOFT,INK,17)
		button(a,733,645,304,46,"Быстрая закупка",quick_preview,INK,PAPER,17)
		if page>=3:
			var overview=panel(a,33,505,1004,115,SOFT)
			txt(overview,19,10,716,37,"Запасы отдела",20)
			txt(overview,19,52,730,40,"Быстрая закупка подберёт по коробке товаров с остатком 8 штук и меньше.",16,MUTED)
			var count=0
			var pending=0
			for i in items:
				count+=stock[i]
				pending+=pending_boxes(i)*8
			txt(overview,722,16,255,42,"На полках    "+str(count)+" / 96",18,INK,2)
			txt(overview,722,55,255,35,"Заказано    "+str(pending)+" шт.",16,MUTED,2)

func category_items():
	var first=page*6 if page<3 else 18+(page-3)*4
	return range(first,first+(6 if page<3 else 4))

func quick_items():
	var items=[]
	for i in category_items():
		if not locked(i) and stock[i]<=8 and pending_boxes(i)==0:
			items.append(i)
	return items

func quick_preview():
	var items=quick_items()
	if items.is_empty(): return toast("Нет позиций с остатком до 8 шт. без заказа")
	var h=234+items.size()*62
	var a=overlay("bulk",722,h)
	txt(a,30,18,666,46,"Быстрая закупка    /    "+CATEGORIES[page],26)
	txt(a,30,68,677,47,"По одной коробке товаров, которых осталось не больше 8 шт.\nТовары в пути и неоткрытые отделы пропускаем.",16,MUTED)
	var amount=0
	for j in items.size():
		var i=items[j]
		var cost=unit_cost(i)*8
		amount+=cost
		var row=panel(a,29,130+j*62,664,56,WHITE,10)
		icon(row,12,6,36,44,i)
		txt(row,62,0,254,56,GOODS[i],18)
		txt(row,320,0,155,56,str(stock[i])+"  →  "+str(stock[i]+8)+" шт.",17,MUTED)
		txt(row,485,0,156,56,money(cost),19,INK,2)
	button(a,29,h-82,219,54,"Назад    [ Esc ]",tablet,SOFT)
	button(a,261,h-82,432,54,"Купить за "+money(amount),quick_buy)

func quick_buy():
	if menu!="bulk": return
	var items=quick_items()
	var amount=0
	for i in items: amount+=unit_cost(i)*8
	if amount>funds: return toast("Недостаточно денег",true)
	funds-=amount
	expenses+=amount
	crates.append_array(items)
	refresh_delivery()
	sound("stock")
	tablet()
	toast("Заказ принят    •    Коробок   "+str(items.size()))

func flip(j):
	page=j
	tablet()

func capacity(i): return 48 if i in [16,17] else 24
func rent():
	var cost=120+100*(crew_size()-1)
	for j in 3:
		if has_cashier(j): cost+=180
	return cost+60*wing_count()
func unit_cost(i):
	return roundi(COST[i]*.9) if town.get("company",{}).get("partner",false) else COST[i]

func order(i):
	if locked(i): return
	var cost=unit_cost(i)*8
	if funds<cost: return toast("Недостаточно денег",true)
	var pending=pending_boxes(i)
	if stock[i]+8*(pending+1)>capacity(i): return toast("На полке нет места ещё для 8 шт.",true)
	funds-=cost
	expenses+=cost
	crates.append(i)
	refresh_delivery()
	sound("stock")
	tablet()
	toast(GOODS[i]+"   × 8    •    "+("Заказ передан команде" if auto_stock and not all_off() else "Фургон у входа    /    Q забрать"))
	
func buy_upgrade(i):
	if upgrades[i] or (i==4 and not upgrades[3]): return
	if funds<FEES[i]: return toast("Недостаточно денег",true)
	funds-=FEES[i]
	expenses+=FEES[i]
	upgrades[i]=true
	if i==2: launch_rush()
	if i==0:
		for j in range(12,16): stock[j]=8
	refresh_all()
	tablet("team" if i>=3 else "grow")
	sound("cash")
	if i>=3 and not save_game(): toast("Ошибка сохранения",true)

func credit():
	if debt:
		if funds<debt: return toast("Недостаточно денег",true)
		funds-=debt
		financing-=debt
		debt=0
	else:
		funds+=2000
		financing+=2000
		debt=2200
	tablet("stats")
	sound("cash")

func price_menu(i,delta=0):
	prices[i]=clampi(prices[i]+delta,unit_cost(i),RETAIL[i]*3)
	tags[i].text=money(prices[i])
	var a=overlay("price",670,415)
	heading(a,670,GOODS[i],"Закупка "+money(unit_cost(i))+"    /    Рыночная цена "+money(market[i]))
	icon(a,42,131,144,236,i)
	txt(a,206,117,419,72,money(prices[i]),42,INK,1)
	for j in 4:
		var val=[-10,-1,1,10][j]
		button(a,218+j*101,202,91,50,["−10","−1","+1","+10"][j],price_menu.bind(i,val),SOFT)
	txt(a,204,268,431,37,("Спрос падает" if prices[i]>market[i] else "Хороший спрос")+"    •    Маржа "+money(prices[i]-unit_cost(i)),18,MUTED,1)
	button(a,218,324,157,54,"К рынку",price_menu.bind(i,market[i]-prices[i]),SOFT)
	button(a,387,324,225,54,"Готово",resume)

func belt_view(customer):
	menu="checkout"
	till_camera.make_current()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	cashier.hide()
	packing.hide()
	hud.hide()
	wipe(modal)
	var receipt=panel(modal,29,25,325,125+scanned*39,"102e2df5",17)
	txt(receipt,18,11,190,37,"Касса  %02d"%(lane+1),22,PAPER)
	txt(receipt,175,11,129,37,"%d / %d" % [scanned,customer.bag.size()],18,LABEL,2)
	for j in scanned:
		txt(receipt,18,53+j*39,175,33,GOODS[customer.bag[j]],18,PAPER)
		txt(receipt,193,53+j*39,111,33,money(customer.costs[j]),18,PAPER,2)
	panel(receipt,18,57+scanned*39,286,1,"507268",0)
	txt(receipt,18,65+scanned*39,145,48,"Итого",18,LABEL)
	txt(receipt,135,65+scanned*39,169,48,money(total),25,LIME,2)
	button(modal,1225,26,185,51,"Выйти    [ Esc ]",resume,DARK,PAPER,17)
	var strip=panel(modal,276,713,888,70,"102e2df5",17)
	belt_label=txt(strip,19,0,515,70,"Выберите товар на ленте",20,PAPER)
	button(strip,545,10,332,50,"Сканировать    [ Пробел ]",scan)

func hovered_item():
	var cursor=get_viewport().get_mouse_position()
	var best_distance=INF
	var index=-1
	for node in counter_items.get_children():
		var center=till_camera.unproject_position(node.global_position+Vector3.UP*.14)
		var scale_factor=get_viewport().get_visible_rect().size.y/810.0
		var delta=(center-cursor)/scale_factor
		if absf(delta.x)<63 and absf(delta.y)<94 and delta.length()<best_distance:
			best_distance=delta.length()
			index=node.get_index()
	return index

func hover_item():
	var index=hovered_item()
	for item in counter_items.get_children():
		item.position.y=.045 if item.get_index()==index else 0.0
	if index<0:
		belt_label.text="Нажмите на товар, чтобы пробить его"
	else:
		var c=queue.front()
		belt_label.text=GOODS[c.bag[scanned+index]]+"    •    "+money(c.costs[scanned+index])

func checkout():
	if queue.is_empty(): return toast("Пока никто не подошёл к кассе")
	var c=queue[0]
	if scanned<c.bag.size():
		belt_view(c)
		return
	belt_label=null
	var a=overlay("checkout",914,570)
	heading(a,914, "Касса   /   %02d"%(lane+1),"В очереди "+str(queue.size())+"    •    "+("Оплата картой" if bank else "Наличные"))
	var b=panel(a,31,124,363,409,WHITE,17)
	txt(b,21,12,321,42,"Кассовый чек",23)
	for j in scanned:
		var y=67+j*51
		icon(b,19,y,30,43,c.bag[j])
		txt(b,63,y,179,43,GOODS[c.bag[j]],18)
		txt(b,237,y,105,43,money(c.costs[j]),18,INK,2)
	panel(b,20,325,323,2,SOFT)
	txt(b,20,335,130,60,"Итого",23)
	txt(b,147,335,196,60,money(total),26,INK,2)
	var d=panel(a,414,124,467,409,INK,17)
	if bank:
		txt(d,20,61,427,48,"Бесконтактная оплата",24,LABEL,1)
		txt(d,20,135,427,98,money(total),52,LIME,1)
		button(d,21,332,425,57,"Принять оплату    [ Enter ]",pay)
	else:
		txt(d,24,16,418,47,"Получено    "+money(paid),24,PAPER)
		txt(d,24,67,418,41,"Сдача    "+money(paid-total),21,LIME)
		txt(d,24,113,418,40,"Вы набрали    "+money(change),21,PAPER)
		for j in 6:
			var v=[100,50,10,5,2,1][j]
			button(d,21+145*(j%3),165+58*floor(j/3.0),134,49,"+"+money(v),give.bind(v),SOFT)
		button(d,21,282,425,40,"Сбросить",give.bind(0),"305852",PAPER,17)
		button(d,21,332,425,57,"Выдать сдачу    [ Enter ]",pay)

func scan(index=0):
	if queue.is_empty(): return
	var c=queue[0]
	if index<0 or scanned+index>=c.bag.size(): return
	if index>0:
		var item=c.bag.pop_at(scanned+index)
		var cost=c.costs.pop_at(scanned+index)
		c.bag.insert(scanned,item)
		c.costs.insert(scanned,cost)
	var pack=counter_items.get_child(index)
	pack.reparent(self)
	var motion=pack.create_tween()
	motion.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(pack,"position",Plan.at(floorplan.poses[10+lane],Vector3(.36,1.1,0)),.19)
	motion.tween_property(pack,"scale",Vector3.ZERO,.13)
	motion.tween_callback(pack.queue_free)
	total+=c.costs[scanned]
	scanned+=1
	sound("scan")
	update_belt()
	checkout()

func give(n):
	change=change+n if n else 0
	sound("tap")
	checkout()

func pay():
	if queue.is_empty() or scanned!=queue.front().bag.size(): return
	if not bank and paid-total!=change: return toast("Проверьте сумму сдачи",true)
	resume()
	finish_sale()

func update_belt():
	wipe(counter_items)
	register.text=money(total)
	if queue.is_empty(): return
	var bag=queue[0].bag
	for j in range(scanned,bag.size()):
		product(counter_items,Vector3(.263*(j-scanned),0,0),bag[j],-.13)

func load_belt():
	scanned=0
	total=0
	change=0
	auto_clock=0
	if not queue.is_empty():
		var c=queue.front()
		bank=c.card
		paid=int(ceil(c.costs.reduce(func(a,b):return a+b,0)/100.0))*100
		sound("door")
	update_belt()

func finish_sale():
	var c=queue.pop_front()
	var value=c.costs.reduce(func(a,b):return a+b,0)
	var vip_bonus=c.id%10==0 and not c.get("angry",false)
	if vip_bonus: value+=100
	if town.changes[0]: value+=9
	if town.changes[1] and (sold+1)%3==0: value+=42
	funds+=value
	sales+=value
	sold+=1
	if not c.get("angry",false): rating=mini(100,rating+1)
	lifetime+=1
	c.mode="exit"
	c.route=floorplan.exit_path(c.model.position)
	load_belt()
	if vip_bonus: toast("Золотая корзина!   •   Чаевые 100 ₽")
	else: toast("Продажа   +"+money(value)+"    •    Чек № "+str(sold))
	sound("cash")

func show_report():
	var a=overlay("summary",672,618)
	txt(a,35,26,602,62,"День "+str(shift)+" завершён",35)
	txt(a,36,89,602,38,"Чеков "+str(sold)+"   •   Ушли "+str(rejected)+"   •   Жалобы "+str(complaints)+"   •   Уборка "+str(cleaned),18,MUTED)
	var names=["Выручка","Закупки и улучшения","Аренда, сборы и зарплаты","Кредит и погашение","Премия и переработка","Изменение баланса"]
	var values=[sales+town.branch_income,-expenses,-town.paid_today,financing,report.bonus+recycling,report.net]
	for j in names.size():
		var y=143+59*j
		panel(a,32,y,608,52,WHITE)
		txt(a,47,y,375,52,names[j],18)
		txt(a,421,y,199,52,money(values[j]),21,INK,2)
	txt(a,35,497,608,43,"К оплате до конца следующего дня   "+money(rent()),16,RED if rent() else MUTED,1)
	button(a,32,547,608,53,"Закончить работу   /   Домой",after_work)

func after_work(): pass

func next_day():
	shift+=1
	for worker in crew: worker.placed=0
	clock_time=0
	sales=0
	sold=0
	expenses=0
	financing=0
	recycling=0
	for i in GOODS.size():
		market[i]=roundi(RETAIL[i]*randf_range(.86,1.18))
	rejected=0
	complaints=0
	cleaned=0
	report={}
	closing=false
	speed=1.0
	resume()
	if save_game(): toast("Рыночные цены изменились    •    Tab — проверить")
	else: toast("Ошибка автосохранения",true)

func save_game(): return false
func extra_screen(): pass
func entrance_screen(): pass


const BUILD_NAMES=["Расширение зала","Стеллаж","Холодильник","Касса","Кассир"]
const BUILD_COSTS=[850,590,790,990,1250]

func unlock_page(i):
	outer_wings=i>=34
	tablet("grow" if i<18 else "build")

func team_screen(a):
	txt(a,36,112,495,54,"Выкладка товаров",29)
	txt(a,504,118,528,45,"В фургоне  %d    /    В пути  %d    /    Выложено  %d"%[crates.size(),in_transit(),crew[0].placed+crew[1].placed+crew[2].placed],17,MUTED,2)
	var dispatch=panel(a,33,178,1004,110,INK)
	txt(dispatch,23,11,659,41,"Автоматическая выкладка" if auto_stock else "Ручная выкладка",23,LIME)
	var detail="Как только закроете компьютер, команда заберёт заказ из фургона." if auto_stock else "Работники донесут начатые коробки. Остальные можно забрать с Q."
	txt(dispatch,23,51,745,40,detail,17,PAPER,0,false)
	button(dispatch,764,24,218,61,"Перейти на ручную" if auto_stock else "Включить авто",toggle_stocking,MINT,INK,17)
	for i in 3:
		var worker=crew[i]
		var card=panel(a,33+339*i,306,326,279,WHITE)
		var active=i<crew_size()
		panel(card,20,20,56,56,UNIFORMS[i] if active else SOFT,28)
		txt(card,20,19,56,56,CREW_NAMES[i].left(1),26,WHITE if active else MUTED,1)
		txt(card,90,16,211,37,CREW_NAMES[i],22)
		txt(card,90,50,211,29,"В команде" if active else "Можно нанять",16,MUTED)
		panel(card,20,95,286,1,SOFT)
		if active:
			var status="У фургона" if worker.route.is_empty() else "Идёт за коробкой"
			if i in town.leave: status="Отгул до завтра"
			elif worker.item>=0: status="В пути   •   "+GOODS[worker.item]
			elif not auto_stock: status="Ручная выкладка"
			txt(card,20,109,290,38,status,18,INK)
			txt(card,20,146,290,36,"Коробок за смену   "+str(worker.placed),16,MUTED)
			panel(card,20,203,286,54,SOFT,11)
			txt(card,20,203,286,54,"60 ₽ за смену" if i==0 else "100 ₽ за смену",17,INK,1)
		else:
			txt(card,20,107,286,42,"Поможет с выкладкой",18)
			txt(card,20,146,286,36,"Зарплата 100 ₽ за смену",16,MUTED)
			if i==crew_size(): button(card,20,203,286,54,"Нанять    "+money(FEES[i+2]),buy_upgrade.bind(i+2))
			else: txt(card,20,203,286,54,"Сначала наймите Максима",16,MUTED,1)
	txt(a,38,603,965,39,"Сначала пополняем полки, на которых осталось меньше всего товара.",18,INK)
	txt(a,38,642,965,36,"Выдайте зарплату в кабинете директора. Нажмите E у компьютера, затем E у стола.",16,MUTED)

func toggle_stocking():
	auto_stock=not auto_stock
	tablet("team")
	if not save_game(): toast("Ошибка сохранения",true)

func wing_count():
	return int(equipment[0])+int(equipment[5])+int(equipment[10])+int(equipment[11])

func change_wings(outer):
	outer_wings=outer
	tablet("build")

func buy_wing(side):
	if not equipment[side*5] or equipment[10+side]: return
	if funds<WING_PRICE: return toast("Недостаточно денег",true)
	equipment[10+side]=true
	funds-=WING_PRICE
	expenses+=WING_PRICE
	for i in range(34+8*side,42+8*side): stock[i]=8
	refresh_all()
	refresh_routes()
	tablet("build")
	sound("cash")
	if not save_game(): toast("Ошибка сохранения",true)
	else: toast("Открыто ещё 57 м²    •    8 новых товаров")

func wing_cards(a):
	for side in 2:
		var card=panel(a,33+side*508,171,495,448,WHITE)
		var owned=equipment[10+side]
		var banner=panel(card,0,0,495,123,["8b4028","64476e"][side])
		txt(banner,21,12,315,38,["ПРАВОЕ КРЫЛО","ЛЕВОЕ КРЫЛО"][side],15,PAPER)
		txt(banner,21,46,417,56,["Кухни мира","Дом и десерты"][side],28,WHITE)
		txt(banner,319,17,150,62,"+57 м²",24,LIME,2)
		for j in 2:
			var i=34+8*side+j*4
			var y=134+j*96
			txt(card,20,y+3,192,42,Plan.NAMES[14+side*2+j],21)
			txt(card,20,y+40,196,31,"Стеллаж" if j==0 else "Холодильник",16,MUTED)
			for k in 4: icon(card,221+63*k,y+7,53,70,i+k)
			panel(card,21,y+87,453,1,SOFT)
		txt(card,22,321,452,42,"8 коробок в подарок    •    Аренда +60 ₽ за смену",16,MUTED)
		if owned: button(card,21,371,453,56,"Открыто    /    Расставить мебель",open_plan,SOFT,INK,18)
		elif not equipment[side*5]: button(card,21,371,453,56,"Сначала откройте крыло",change_wings.bind(false),SOFT,INK,18)
		else: button(card,21,371,453,56,"Расширить за "+money(WING_PRICE),buy_wing.bind(side))

func equipment_screen(a):
	txt(a,34,111,508,46,"Торговый зал    /    "+str(132+57*wing_count())+" м²",27)
	for j in 2:
		var selected=outer_wings==(j==1)
		button(a,577+233*j,111,227,46,["Первое расширение","Новые отделы"][j],change_wings.bind(j==1),INK if selected else SOFT,WHITE if selected else INK,17)

	button(a,693,632,336,52,"Расстановка мебели    [ B ]",open_plan,INK,WHITE)
	button(a,33,632,308,52,"Входы и двери",entrance_screen,SOFT)
	if outer_wings:
		wing_cards(a)
		return
	for side in 2:
		var col=panel(a,33+side*508,171,495,448,WHITE)
		var heading_text=["Правое крыло","Левое крыло"][side]
		txt(col,18,8,296,49,heading_text,23)
		txt(col,285,8,187,49,"Открыто" if equipment[side*5] else "+57 м²",17,MUTED,2)
		for slot in 5:
			var id=side*5+slot
			var y=63+slot*76
			panel(col,18,y,455,1,SOFT)
			var title=BUILD_NAMES[slot]
			if slot in [3,4]: title+="  0"+str(side+2)
			txt(col,18,y+6,258,33,title,19)
			var detail=["Аренда +60 ₽ за смену",["Снеки","Выпечка"][side],["Молочная ферма","Заморозка"][side],"Отдельная очередь","Зарплата 180 ₽ за смену"][slot]
			if slot in [1,2]: detail+="  •  4 товара"
			txt(col,18,y+37,275,29,detail,15,MUTED,0,false)
			if equipment[id]:
				txt(col,287,y+14,186,47,"Куплено",17,MUTED,1)
			elif slot>0 and not equipment[side*5]:
				txt(col,278,y+14,198,47,"Сначала расширьте",16,MUTED,1)
			elif slot==4 and not equipment[id-1]:
				txt(col,278,y+14,198,47,"Нужна касса",16,MUTED,1)
			else:
				button(col,287,y+14,186,47,money(BUILD_COSTS[slot]),request_equipment.bind(id))

func buy_equipment(id):
	var slot=id%5
	if equipment[id] or (slot>0 and not equipment[id-slot]): return
	if slot==4 and not equipment[id-1]: return
	if funds<BUILD_COSTS[slot]: return toast("Недостаточно денег",true)
	var side=int(id/5)
	if slot in [1,2,3]:
		var layout=current_layout()
		var piece=purchase_piece(id)
		layout[piece]=custom_poses.get(piece,initial_poses[piece])
		if not Plan.new().build(layout,equipment,false) or blocks_rubbish(layout):
			return open_plan(id)
	equipment[id]=true
	funds-=BUILD_COSTS[slot]
	expenses+=BUILD_COSTS[slot]
	if slot in [1,2]:
		var first=18+side*8+4*(slot-1)
		for i in range(first,first+4): stock[i]=8
	refresh_all()
	tablet("build")
	sound("cash")
	toast(BUILD_NAMES[slot]+"   •   "+["Правое крыло","Левое крыло"][side])

func launch_rush():
	rush=45.
	rush_cooldown=95.
	timer=.08
	toast("Реклама запущена   •   Пик спроса на 45 секунд")

func campaign():
	if rush_cooldown>0: return
	if funds<350: return toast("Недостаточно денег",true)
	funds-=350
	expenses+=350
	launch_rush()
	tablet("grow")

# Keep the partial receipt and tender separate for every lane.
func store_lane():
	var state=lanes[lane]
	state.scanned=scanned
	state.total=total
	state.change=change
	state.paid=paid
	state.bank=bank
	state.auto_clock=auto_clock

func select_lane(index,store_previous=true):
	if store_previous: store_lane()
	lane=index
	var state=lanes[index]
	queue=state.line
	scanned=state.scanned
	total=state.total
	change=state.change
	paid=state.paid
	bank=state.bank
	auto_clock=state.auto_clock
	register=registers[index]
	counter_items=belts[index]
	cashier=staff[index]
	position_till_camera()

func choose_lane(index):
	select_lane(index)
	checkout()

func open_register():
	if waiting_count()==0: return toast("Пока никто не подошёл к кассе")
	var busy=[]
	for i in 3:
		if lanes[i].line.size(): busy.append(i)
	if busy.size()==1: return choose_lane(busy.front())
	var a=overlay("lanes",624,404)
	heading(a,624,"Выбор кассы","Можно помочь любому из кассиров")
	for i in busy.size():
		var j=busy[i]
		var text="Касса %02d    •    В очереди %d    •    "%[j+1,lanes[j].line.size()]
		button(a,34,123+i*85,554,68,text+("Кассир" if has_cashier(j) else "Вручную"),choose_lane.bind(j))

func setup_meme():
	meme_panel=panel(root_ui,1165,206,244,244,INK,9)
	meme=VideoStreamPlayer.new()
	meme_panel.add_child(meme)
	meme.expand=true
	meme.position=Vector2(5,5)
	meme.size=Vector2(234,234)
	meme.mouse_filter=Control.MOUSE_FILTER_IGNORE
	meme.stream=preload("res://art/mop.ogv")
	meme.finished.connect(meme_panel.hide)
	meme_panel.hide()

func play_meme():
	meme.stop()
	meme.volume_db=linear_to_db(maxf(volume,.00001))-12.
	meme_panel.show()
	meme.play()

func stop_meme():
	if meme and meme_panel.visible:
		meme.stop()
		meme_panel.hide()

func purchase_piece(id):
	var slot=id%5
	var side=int(id/5)
	return 11+side if slot==3 else 4+2*side+slot-1

func request_equipment(id):
	if funds<BUILD_COSTS[id%5]: return toast("Недостаточно денег",true)
	if id%5 in [1,2,3]: open_plan(id)
	else: buy_equipment(id)

func blocks_rubbish(layout):
	for id in layout:
		if floorplan.poses.has(id) and layout[id]==floorplan.poses[id]: continue
		var rect=Plan.bounds(id,layout[id]).grow(.13)
		for mess in messes:
			var p=mess.node.position
			if rect.has_point(Vector2(p.x,p.z)): return true
	return false

func open_plan(purchase=-1):
	var a=overlay("plan",1376,744)
	toast_time=0.
	widgets.note.hide()
	txt(a,29,14,850,63,"Расстановка мебели",32)
	txt(a,884,23,455,49,"Вид сверху     /     Шаг 10 см",18,MUTED,2)
	panel(a,23,94,984,623,"e4ede6",18)
	var controls=panel(a,1023,94,331,623,WHITE,18)
	plan_view=preload("res://scripts/plan_view.gd").new()
	a.add_child(plan_view)
	plan_view.position=Vector2(23,94)
	plan_view.size=Vector2(984,623)
	plan_view.title_label=txt(controls,21,14,295,49,"",23,INK)
	plan_view.status=txt(controls,21,66,286,67,"",17,MUTED)
	plan_view.status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	plan_view.setup(self,purchase)
	button(controls,20,149,291,53,"Повернуть 90°     [ R ]",plan_view.rotate_piece,SOFT)
	button(controls,20,212,291,51,"Шаг назад     [ ПКМ ]",plan_view.undo,SOFT)
	button(controls,20,273,291,51,"По умолчанию",plan_view.reset,SOFT)
	txt(controls,21,345,291,113,"Перетащите предмет.\nСтрелка — сторона подхода.\nСиняя точка — вы.\nКрасные точки — мусор.",16,MUTED,0,false)
	var confirm="Применить    [ Enter ]" if purchase<0 else "Купить за "+money(BUILD_COSTS[purchase%5])
	button(controls,20,475,291,61,confirm,apply_plan,MINT)
	button(controls,20,547,291,53,"Отмена    [ Esc ]",cancel_plan,SOFT)

func cancel_plan():
	if plan_view.purchase>=0: tablet("build")
	else: resume()

func apply_plan():
	if plan_view.issue!="":
		sound("bad")
		return
	var pending=plan_view.purchase
	custom_poses=plan_view.layout.duplicate()
	if pending>=0:
		buy_equipment(pending)
	else:
		apply_layout()
		resume()
		sound("stock")
	refresh_routes()
	if not save_game(): toast("Ошибка сохранения",true)
	elif pending<0: toast("Планировка сохранена")

func refresh_routes(): pass

