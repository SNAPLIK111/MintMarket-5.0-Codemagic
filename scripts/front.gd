extends "res://scripts/ui.gd"

const LEGACY_SAVE="user://store-v1.save"
const SAVE_V2="user://store-v2.save"
const SAVE_V21="user://store-v21.save"
const SAVE_V22="user://store-v22.save"
const SAVE_V30="user://store-v30.save"
const SAVE_V40="user://store-v40.save"
const GUEST_SLOT="user://store-v50.save"
var save_path=GUEST_SLOT

func slot_file(path,mode): return FileAccess.open(path,mode)
var title_cam:Camera3D
var session_active=false
var menu_elapsed=0.
var graphics=1
var available={}
var config=ConfigFile.new()

func settings_init():
	if not test_mode: config.load("user://options.cfg")
	volume=config.get_value("game","volume",volume)
	sensitivity=config.get_value("game","sensitivity",sensitivity)
	graphics=config.get_value("game","quality",0 if touch_mode else 1)
	set_quality(graphics)
	title_cam=Camera3D.new()
	add_child(title_cam)
	title_cam.fov=55
	title_cam.position=Vector3(1.42,1.83,3.98)
	title_cam.rotation=Vector3(-.057,.48,0)

func set_quality(mode):
	graphics=mode
	sun.shadow_enabled=mode>=1
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][mode]
	get_viewport().scaling_3d_scale=(.62 if touch_mode else .75) if mode==0 else (.8 if touch_mode and mode==1 else 1.)
	sun.light_energy=.55 if mode==0 else 1.03
	Engine.max_fps=30 if touch_mode and mode==0 else 60

func store_options():
	if test_mode: return
	config.set_value("game","quality",graphics)
	config.set_value("game","volume",volume)
	config.set_value("game","sensitivity",sensitivity)
	config.save("user://options.cfg")

func read_slot():
	var source=save_path
	for candidate in ([save_path,SAVE_V40,SAVE_V30,SAVE_V22,SAVE_V21,SAVE_V2,LEGACY_SAVE] if save_path==GUEST_SLOT else [save_path]):
		if FileAccess.file_exists(candidate):
			source=candidate
			break
	if not FileAccess.file_exists(source): return {}
	var file=slot_file(source,FileAccess.READ)
	if not file: return {}
	var data=file.get_var()
	if not data is Dictionary: return {}
	for key in ["people","pos","stock","shift","funds","prices","market","line"]:
		if not data.has(key): return {}
	return data

func title_screen():
	menu="title"
	menu_elapsed=0.
	title_cam.make_current()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	hud.hide()
	packing.hide()
	mop.hide()
	widgets.note.hide()
	wipe(modal)
	available=read_slot()
	panel(modal,-3600,-2000,4120,5000,"0d302d",0)
	panel(modal,518,-2000,4,5000,MINT,0)
	icon(modal,56,60,104,104,"logo")
	txt(modal,166,52,295,110,"МЯТА",77,PAPER)
	txt(modal,69,159,420,48,"Северный район",29,LIME)
	var y=233
	if available.is_empty():
		button(modal,67,y,386,73,"Начать игру",new_store,LIME,INK,23)
		txt(modal,68,y+83,400,58,"Первая смена     •     1 800 ₽",19,LABEL,1)
		y-=63
	else:
		button(modal,67,y,386,73,"Продолжить",continue_store,LIME,INK,23)
		txt(modal,69,y+77,380,43,"День "+str(available.shift)+"     •     "+money(available.funds),18,LABEL,1)
		button(modal,67,y+134,386,62,"Новая игра",confirm_new,"25524c",PAPER,20)
	button(modal,67,y+210,386,62,"Сетевая игра",session_screen,"36786a",WHITE,20)
	button(modal,67,y+282,386,62,"Настройки",preferences,"25524c",PAPER,20)
	button(modal,67,y+354,386,62,"Управление",help_screen,"25524c",PAPER,20)
	if not touch_mode: button(modal,67,y+425,386,62,"Выход",quit_title,"193e3a",LABEL,20)
	txt(modal,68,733,386,34,"МЯТА     /     5.0",15,"80a59c")

func session_screen(): pass

func quit_title():
	store_options()
	get_tree().quit()

func title_tick(dt):
	menu_elapsed+=dt
	title_cam.rotation.y=.48+.038*sin(menu_elapsed*.23)
	animate_street(dt)

func new_store():
	session_active=true
	body.position=Vector3(0,.01,3.93)
	resume()
	toast("Нажмите O, чтобы открыть двери покупателям")
	if not save_game(): toast("Не удалось создать сохранение",true)

func confirm_new():
	var a=overlay("confirm_new",666,262)
	txt(a,35,27,600,56,"Начать новую игру?",32)
	txt(a,36,90,600,39,"Новое сохранение заменит текущий прогресс в «Мяте 5.0».",17,MUTED)
	button(a,36,156,280,64,"Вернуться",title_screen,SOFT)
	button(a,350,156,280,64,"Начать заново",new_store,RED,PAPER)

func continue_store():
	if available.is_empty(): return
	session_active=true
	restore()
	available={}
	if not report.is_empty(): show_report()
	else: resume()

func settings_init_after_load():
	volume=config.get_value("game","volume",volume)
	sensitivity=config.get_value("game","sensitivity",sensitivity)
	mop.visible=mop_equipped
	mop_stand.visible=not mop_equipped

func return_title():
	if not save_game(): return toast("Ошибка сохранения",true)
	store_options()
	get_tree().reload_current_scene()

func help_screen():
	var a=overlay("help",802,675)
	txt(a,37,23,730,60,"Управление",33)
	var rows_text=[
		["W A S D   /   Shift","Ходить или бежать. Мышь — осмотр."],
		["O   /   F","Открыть или закрыть смену. Ускорить время."],
		["E   /   ЛКМ","Взаимодействовать с предметом под прицелом."],
		["Tab   /   B","Планшет и план. P — телефон и сеть."],
		["Q","Взять из фургона или вернуть коробку."],
		["R   /   Пробел","Выбрать кассу. Сканировать товар. Enter — оплата."],
		["M   /   E","Взять швабру. Вымыть пятно или собрать мусор."],
		["G   /   H","Выбросить мусор у урны. Скрыть список дел."],
		["C   /   V","Карта города. Мопед у входа — сесть или сойти."],
		["F11   /   F5","Полный экран. Сохранить игру."],
		["Esc","Закрыть окно или поставить игру на паузу."]]
	for i in rows_text.size():
		var y=92+i*44
		panel(a,36,y,158,39,SOFT,8)
		txt(a,36,y,158,39,rows_text[i][0],17,INK,1)
		txt(a,212,y,554,39,rows_text[i][1],17,MUTED,0,false)
	button(a,36,589,730,56,"Назад",back_from_options)

func back_from_options():
	store_options()
	if session_active: pause_menu()
	else: title_screen()

func preferences():
	var a=overlay("preferences",714,512)
	txt(a,35,24,629,57,"Настройки",32)
	for i in 2:
		var y=108+i*63
		txt(a,36,y,292,40,["Громкость","Чувствительность мыши"][i],18)
		var bar=HSlider.new()
		a.add_child(bar)
		bar.position=Vector2(314,y+6)
		bar.size=Vector2(360,30)
		bar.min_value=0 if i==0 else .25
		bar.max_value=1 if i==0 else 2.5
		bar.step=.05
		bar.value=volume if i==0 else sensitivity
		bar.value_changed.connect(adjust.bind(i))
	txt(a,36,245,620,40,"Графика",21)
	for i in 3:
		button(a,36+218*i,297,206,54,["Быстрая","Обычная","Высокая"][i],quality_click.bind(i),INK if i==graphics else SOFT,PAPER if i==graphics else INK)
	txt(a,36,363,650,31,"Быстрая графика экономит заряд и ограничивает частоту до 30 кадров/с." if touch_mode else "Полный экран переключается клавишей F11",17,MUTED)
	button(a,36,419,642,58,"Готово",back_from_options)

func quality_click(i):
	set_quality(i)
	preferences()

func adjust(value,index):
	if index: sensitivity=value
	else: volume=value

func pause_menu():
	var a=overlay("pause",630,565)
	heading(a,630,"Пауза","День "+str(shift)+"    •    "+money(funds)+"    •    Рейтинг "+str(rating)+"%")
	button(a,35,129,560,64,"Продолжить",resume,MINT)
	button(a,35,209,272,60,"Настройки",preferences,SOFT)
	button(a,323,209,272,60,"Управление",help_screen,SOFT)
	button(a,35,285,560,61,"Сохранить игру",save_click,SOFT)
	button(a,35,362,560,61,"Сохранить и в главное меню",return_title,SOFT)
	if not touch_mode: button(a,35,443,560,66,"Сохранить и выйти",leave,INK,PAPER)
	else: button(a,35,443,560,66,"Карта города",Callable(self,"map_screen"),INK,PAPER)

func save_click():
	toast("Сохранено" if save_game() else "Ошибка сохранения")

func leave():
	store_options()
	if save_game(): get_tree().quit()
	else: toast("Не удалось сохранить игру",true)

func restore(): pass
