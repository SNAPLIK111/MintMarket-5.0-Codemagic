extends "res://scripts/network.gd"

const ROUNDS=600000
const SESSION=&"mint_profile_session"
var profile_name=""
var profile_key=PackedByteArray()
var profile_thread:Thread
var profile_hint:Label
var auth_button:Button
var form_inputs=[]
var auth_wait=0
var auth_fails=0

func restore_identity():
	var saved=get_tree().root.get_meta(SESSION,{})
	if saved.is_empty(): return
	profile_name=saved.login
	profile_key=saved.key
	save_path=profile_base(profile_name)+".save"
	nick=profile_name

func profile_base(login):
	return "user://mint-"+login.to_lower().sha256_text()

func slot_file(path,mode):
	if profile_key.is_empty(): return FileAccess.open(path,mode)
	return FileAccess.open_encrypted(path,mode,profile_key)

func title_screen():
	super()
	var box=panel(modal,968,49,421,117,"0d302df5",20)
	var title="Гость   /   На этом устройстве" if profile_name=="" else "Аккаунт    •    "+profile_name
	txt(box,20,7,385,38,title,18,PAPER)
	if profile_name=="":
		button(box,15,51,169,52,"Войти",account_page.bind(false),MINT,DARK,18)
		button(box,195,51,210,52,"Регистрация",account_page.bind(true),"32665b",PAPER,18)
	else:
		button(box,15,51,390,52,"Выйти из аккаунта",sign_out,"32665b",PAPER,18)

func sign_out():
	get_tree().root.remove_meta(SESSION)
	profile_key=PackedByteArray()
	profile_name=""
	save_path=GUEST_SLOT
	nick="Мята"
	passkey=""
	title_screen()

func account_page(register):
	if profile_thread: return
	var a=overlay("account",810,622)
	txt(a,35,20,700,60,"Новый аккаунт" if register else "Вход в аккаунт",33)
	button(a,724,25,52,48,"×",exit_auth,SOFT)
	txt(a,35,84,750,63,"У каждого логина свой магазин на этом устройстве.\nПароль для входа и код игровой комнаты — разные вещи.",18,MUTED)
	form_inputs=[]
	for i in (3 if register else 2):
		var y=160+i*86
		txt(a,36,y,221,61,["Логин","Пароль","Ещё раз"][i],21)
		var edit=field(a,244,y,529,"",["3–14 букв, цифры или _","Не менее 8 символов","Повторите пароль"][i],14 if i==0 else 96)
		edit.size.y=62
		edit.secret=i!=0
		if i!=0: edit.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_PASSWORD
		edit.text_submitted.connect(auth_next.bind(i,register))
		form_inputs.append(edit)
	if not register:
		txt(a,35,343,728,62,"Первый раз здесь? Зарегистрируйтесь или продолжите как гость.\nСохранения гостя останутся в главном меню.",17,MUTED)
	profile_hint=txt(a,35,413,738,78,"Восстановить забытый пароль нельзя. Запомните его.",17,MUTED)
	profile_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	profile_hint.size=Vector2(738,78)
	auth_button=button(a,35,513,433,72,"Создать аккаунт" if register else "Войти",auth_submit.bind(register),LIME,DARK,21)
	button(a,483,513,290,72,"Уже есть аккаунт" if register else "Регистрация",account_page.bind(not register),SOFT)

func auth_next(_value,i,register):
	if i+1<form_inputs.size(): form_inputs[i+1].grab_focus()
	else: auth_submit(register)

func exit_auth():
	if not profile_thread: title_screen()

func auth_error(t):
	profile_hint.text=t
	profile_hint.add_theme_color_override("font_color",Color(RED))

func auth_submit(register):
	if profile_thread or menu!="account": return
	if Time.get_ticks_msec()<auth_wait: return auth_error("Подождите немного перед следующей попыткой.")
	var login=form_inputs[0].text.strip_edges()
	var password=form_inputs[1].text
	var allowed=RegEx.create_from_string("^[a-zA-Zа-яА-ЯёЁ0-9_]{3,14}$")
	if not allowed.search(login): return auth_error("Логин должен содержать 3–14 букв, цифр или знаков _")
	if password.length()<8 or password.strip_edges()=="": return auth_error("Введите пароль длиной от 8 символов.")
	if register and password!=form_inputs[2].text: return auth_error("Пароли не совпадают.")
	var path=profile_base(login)+".profile"
	var salt=Crypto.new().generate_random_bytes(16)
	var verifier=PackedByteArray()
	if register:
		if FileAccess.file_exists(path): return auth_error("Этот логин уже есть на устройстве.")
	else:
		if not FileAccess.file_exists(path): return auth_error("Логин не найден на устройстве.")
		var file=FileAccess.open(path,FileAccess.READ)
		if not file or file.get_length()!=48: return auth_error("Не удалось прочитать профиль.")
		salt=file.get_buffer(16)
		verifier=file.get_buffer(32)
	for e in form_inputs:
		e.release_focus()
		if e.secret: e.clear()
		e.editable=false
	auth_button.disabled=true
	profile_hint.text="Готовим магазин…"
	profile_hint.add_theme_color_override("font_color",Color(INK))
	profile_thread=Thread.new()
	var result=profile_thread.start(derive.bind(login,password,salt,verifier))
	if result!=OK:
		profile_thread=null
		auth_unlock()
		auth_error("Не удалось открыть профиль. Повторите попытку.")

# PBKDF2-HMAC-SHA256 with a single 32-byte block, executed outside the render thread.
static func derive(login:String,password:String,salt:PackedByteArray,verifier:PackedByteArray):
	var crypto=Crypto.new()
	var key=password.to_utf8_buffer()
	var u=salt+PackedByteArray([0,0,0,1])
	var a:int=0
	var b:int=0
	var c:int=0
	var d:int=0
	for i in ROUNDS:
		u=crypto.hmac_digest(HashingContext.HASH_SHA256,key,u)
		a^=u.decode_s64(0)
		b^=u.decode_s64(8)
		c^=u.decode_s64(16)
		d^=u.decode_s64(24)
	var root=PackedByteArray()
	root.resize(32)
	root.encode_s64(0,a)
	root.encode_s64(8,b)
	root.encode_s64(16,c)
	root.encode_s64(24,d)
	var tag=crypto.hmac_digest(HashingContext.HASH_SHA256,root,"mint-login-v1".to_utf8_buffer())
	var enc=crypto.hmac_digest(HashingContext.HASH_SHA256,root,"mint-store-v1".to_utf8_buffer())
	return {"login":login,"tag":tag,"key":enc,"salt":salt,"verifier":verifier}

func auth_unlock():
	for e in form_inputs: e.editable=true
	auth_button.disabled=false

func auth_poll():
	if not profile_thread or profile_thread.is_alive(): return
	var p=profile_thread.wait_to_finish()
	profile_thread=null
	if menu!="account": return
	auth_unlock()
	var path=profile_base(p.login)
	if p.verifier.is_empty():
		var file=FileAccess.open(path+".profile.tmp",FileAccess.WRITE)
		if not file: return auth_error("Не удалось записать профиль.")
		file.store_buffer(p.salt+p.tag)
		file.flush()
		var ok=file.get_error()==OK
		file.close()
		if not ok or FileAccess.file_exists(path+".profile") or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".profile.tmp"),ProjectSettings.globalize_path(path+".profile"))!=OK:
			return auth_error("Не удалось создать профиль.")
	elif not Crypto.new().constant_time_compare(p.tag,p.verifier):
		auth_fails+=1
		auth_wait=Time.get_ticks_msec()+mini(20000,500*auth_fails*auth_fails)
		return auth_error("Неверный пароль.")
	auth_fails=0
	get_tree().root.set_meta(SESSION,{"login":p.login,"key":p.key})
	restore_identity()
	title_screen()

func _exit_tree():
	if profile_thread: profile_thread.wait_to_finish()

