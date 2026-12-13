extends "res://scripts/profiles.gd"

var pad
var thumb
var touch_labels={}
var touch_areas={}
var fingers={}
var axis=Vector2.ZERO
var stick_id=-1
var aim_id=-1
var skip_button
var base_point=Vector2(184,551)
var last_ui=""
var keyboard_shift=0.
var phone_tip
var tutorial_time=8.

func setup_touch():
	if not touch_mode: return
	pad=Control.new()
	hud.add_child(pad)
	pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	widgets.hint.hide()
	panel(pad,base_point.x-112,base_point.y-112,224,224,"0a25268c",112)
	panel(pad,base_point.x-87,base_point.y-87,174,174,"35645e8c",87)
	for j in 4:
		var v=Vector2.from_angle(PI*.5*j)*95.
		panel(pad,base_point.x-4+v.x,base_point.y-4+v.y,8,8,"ebffe8cc",4)
	thumb=panel(pad,base_point.x-51,base_point.y-51,102,102,"86f2cbe0",51)
	var keys=[KEY_ESCAPE,KEY_C,KEY_P,KEY_TAB,KEY_Q,KEY_M,KEY_X]
	var names=["Меню","Карта","Телефон","Планшет","Коробка","Швабра","Ещё"]
	for i in keys.size():
		touch_item(Rect2(36+196*i,690,186,77),keys[i],names[i],"113935ed",PAPER,22,23)
	touch_item(Rect2(1157,503,234,144),KEY_E,"Действие",LIME,INK,26,54)
	touch_item(Rect2(1192,391,197,91),KEY_R,"Касса","123b39eb",MINT,22,28)
	touch_item(Rect2(965,555,169,91),KEY_V,"Мопед","123b39eb",PAPER,22,28)
	skip_button=panel(hud,1130,685,246,74,DARK,22)
	txt(skip_button,0,0,246,74,"Пропустить",22,PAPER,1)
	skip_button.hide()
	ride_tip.position=Vector2(396,541)
	ride_tip.size.x=536
	movie_text.size.x=516
	quest_panel.get_child(0).text="ДЕЛА    /    Карта и цели"
	quest_panel.position.y=201
	meme_panel.position=Vector2(1157,126)
	phone_tip=txt(pad,373,615,699,46,"Слева ходить   •   Ведите пальцем справа для обзора",20,PAPER,1)
	phone_tip.add_theme_constant_override("outline_size",7)
	phone_tip.add_theme_color_override("font_outline_color",Color(DARK))

func touch_item(rect,key,t,bg,fg,sz,rounding):
	touch_areas[key]=rect
	var a=panel(pad,rect.position.x,rect.position.y,rect.size.x,rect.size.y,bg,rounding)
	touch_labels[key]=txt(a,0,0,rect.size.x,rect.size.y,t,sz,fg,1)

func reset_touch():
	fingers.clear()
	stick_id=-1
	aim_id=-1
	axis=Vector2.ZERO
	if thumb: thumb.position=base_point-Vector2(51,51)

func move_stick(p):
	var v=((p-base_point)/86.).limit_length()
	axis=Vector2.ZERO if v.length()<.16 else v
	thumb.position=base_point-Vector2(51,51)+axis*74.

func touch_press(key):
	if key==KEY_X:
		touch_tools()
		return
	var action=InputEventKey.new()
	action.physical_keycode=key
	action.pressed=true
	call("_input",action)

func update_hud():
	super()
	if not touch_mode or not tasks: return
	tasks.text=tasks.text.replace("E   Действие   /   V   Мопед","Действие   /   Мопед").replace("C   Карта    /    V   Мопед","Карта   /   Мопед").replace("WASD","Джойстик").replace("E   Рабочий стол","Компьютер").replace("R   Обслужить","Касса   /   Обслужить").replace("Q   Пополнить","Коробка   /   Пополнить").replace("P   Заказы","Чат   /   Заказы")
	bearing.text=bearing.text.replace("E у компьютера","ПК")
	if coop_guest(): tasks.text="Общий магазин  /  Помощник\nКасса   •   Провести чек\nВыложить   •   К полкам\nЧат   •   Заказы и друзья"

func touch_tools():
	var a=overlay("tools",848,574)
	heading(a,848,"Быстрые действия","Выберите действие, чтобы вернуться в игру")
	var items=[[KEY_O,"Смена"],[KEY_B,"План магазина"],[KEY_G,"Выбросить пакет"],[KEY_F,"Скорость  ×"+str(int(speed))],[KEY_H,"Список дел"],[KEY_F5,"Сохранить"]]
	if coop_guest(): items=[[KEY_P,"Команда и заказы"],[KEY_Q,"Выложить коробку"],[KEY_R,"Провести чек"],[KEY_M,"Швабра"]]
	for i in items.size():
		var item=items[i]
		button(a,32+(i%2)*397,141+int(i/2)*113,383,98,item[1],tool_apply.bind(item[0]),SOFT,INK,23)
	button(a,32,486,782,62,"Назад",resume)

func tool_apply(key):
	resume()
	touch_press(key)

func touch_input(event):
	if menu!="": return false
	# Only gameplay uses raw touches. Menus keep Godot's ordinary mouse emulation.
	if event is InputEventMouse: return true
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return false
	var p=root_ui.get_global_transform_with_canvas().affine_inverse()*event.position
	var id=event.index
	get_viewport().set_input_as_handled()
	if movie!="":
		if event is InputEventScreenTouch and event.pressed and skip_button.get_rect().has_point(p): touch_press(KEY_SPACE)
		return true
	if event is InputEventScreenDrag:
		if id==stick_id:
			move_stick(p)
		elif id==aim_id:
			var delta=event.relative
			body.rotate_y(-delta.x*.0042*sensitivity)
			camera.rotation.x=clampf(camera.rotation.x-delta.y*.0042*sensitivity,-1.47,1.42)
		return true
	if event.pressed:
		for key in touch_areas:
			if touch_areas[key].has_point(p):
				fingers[id]=key
				touch_labels[key].get_parent().modulate=Color(.73,.84,.83)
				return true
		if p.x<390 and p.y>340 and stick_id<0:
			stick_id=id
			move_stick(p)
		elif aim_id<0: aim_id=id
	else:
		if id==stick_id:
			stick_id=-1
			move_stick(base_point)
		if id==aim_id: aim_id=-1
		if fingers.has(id):
			var key=fingers[id]
			fingers.erase(id)
			touch_labels[key].get_parent().modulate=Color.WHITE
			if not event.canceled and touch_areas[key].grow(16).has_point(p):
				touch_press(key)
				if menu!="": reset_touch()
	return true

func touch_frame():
	if not pad: return
	if menu!=last_ui or movie!="":
		reset_touch()
		for label in touch_labels.values(): label.get_parent().modulate=Color.WHITE
		last_ui=menu
	skip_button.visible=movie!=""
	pad.visible=menu=="" and movie==""
	var focus=get_viewport().gui_get_focus_owner()
	var offset=0.
	if menu!="" and focus is LineEdit and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var screen_size=DisplayServer.window_get_size()
		var keyboard=DisplayServer.virtual_keyboard_get_height()
		if keyboard>0 and screen_size.y>0:
			var view=get_viewport().get_visible_rect().size
			var lower=focus.get_global_rect().end.y+keyboard_shift
			offset=maxf(0.,lower+23.-view.y*(1.-float(keyboard)/screen_size.y))
	keyboard_shift=offset
	modal.position.y=-offset
	if menu!="" or movie!="": return
	touch_labels[KEY_TAB].text="Команда" if coop_guest() else ("Рабочий стол" if seated else "Планшет")
	touch_labels[KEY_P].text="Чат" if coop_guest() else "Телефон"
	touch_labels[KEY_M].text="Убрать" if mop_equipped else "Швабра"
	touch_labels[KEY_Q].text="Выложить" if coop_guest() else ("Вернуть" if held>=0 else "Коробка")
	touch_labels[KEY_V].text="Сойти" if riding else "Мопед"
	touch_labels[KEY_E].text="Компьютер" if seated else ("Сойти" if riding else "Действие")
	tutorial_time=maxf(0,tutorial_time-get_process_delta_time())
	phone_tip.visible=tutorial_time>0 and not (riding or seated or widgets.prompt.visible or coop_guest())
	if riding: movie_text.text="Джойстик   •   Газ и руль    /    "+str(roundi(absf(ride_speed)*3.6))+" км/ч"
	elif seated: movie_text.text="Компьютер   /   Джойстик, чтобы встать"
	elif widgets.prompt.visible:
		widgets.action.text=widgets.action.text.replace("[ E ]","").replace("[ M ]","Швабра").strip_edges()

func help_screen():
	if not touch_mode: return super()
	var a=overlay("help",900,684)
	txt(a,36,28,817,58,"Управление на телефоне",32)
	var guide=[
		["Джойстик","Двигайтесь слева. До края — бег, на мопеде — газ."],
		["Обзор","Ведите пальцем по свободной части экрана."],
		["Действие","Наведите точку на предмет и нажмите зелёную кнопку."],
		["Телефон","Начать смену, посмотреть сообщения, войти в сеть."],
		["Планшет","Заказать продукты, нанять команду, изменить вход."],
		["Ещё","План зала, скорость, урна, сохранение, список дел."],
		["Касса","Нажимайте на товар или на кнопку сканирования."],
		["Карта","Найдите квартиру. После смены поспите в спальне."]]
	for i in guide.size():
		txt(a,37,110+i*58,190,53,guide[i][0],20)
		txt(a,222,110+i*58,654,53,guide[i][1],19,MUTED)
	button(a,35,595,829,64,"Назад",back_from_options)

