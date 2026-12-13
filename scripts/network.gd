extends "res://scripts/life.gd"

const PORT=27846
const MODES=["Общий магазин","Конкуренция","Союз компаний"]
const MODE_HINTS=["Один зал и общий счёт. Владелец управляет сменой, друзья помогают торговать.",
	"Разные магазины. Боритесь за покупателей с помощью рекламы и сравнивайте чеки.",
	"Свои магазины. Передавайте деньги и покупайте общую рекламу на смену."]
var room:ENetMultiplayerPeer
var hosting=false
var admitted=false
var mode_id=0
var roster={}
var avatars={}
var chat=[]
var nick="Мята"
var passkey=""
var addr=""
var invite_addr=""
var last_send=0.
var connecting_until=0
var status_label
var live_rows=[]
var chat_box
var chat_field
var desk_stats
var order_select
var last_dirt=[]
var last_request={}
var net_count=0
var packet_id=0
var last_packet=-1

var wait_list={}

func network_init():
	multiplayer.connected_to_server.connect(identify)
	multiplayer.connection_failed.connect(link_failed)
	multiplayer.server_disconnected.connect(link_failed)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.peer_connected.connect(func(id):
		if hosting: wait_list[id]=Time.get_ticks_msec()+12000)


func coop_guest(): return room!=null and admitted and not hosting and mode_id==0

func network_lot(i):
	if room and admitted and mode_id!=0 and i!=town.home:
		for r in roster.values():
			if r.lot==i: return true
	return false

func competitor(i):
	if network_lot(i): session_screen()
	else: super(i)

func competition_factor():
	var rate=super()
	if room and admitted and mode_id==1:
		for id in roster:
			if roster[id].boost>0.: rate*=1.6 if id==multiplayer.get_unique_id() else .86
	return rate

func field(a,x,y,w,t,placeholder,limit):
	var f=LineEdit.new()
	a.add_child(f)
	f.position=Vector2(x,y)
	f.size=Vector2(w,49)
	f.max_length=limit
	f.text=t
	f.placeholder_text=placeholder
	f.add_theme_font_override("font",regular)
	f.add_theme_font_size_override("font_size",18)
	f.add_theme_color_override("font_color",Color(INK))
	f.add_theme_color_override("font_placeholder_color",Color(MUTED))
	f.add_theme_color_override("caret_color",Color(INK))
	var paper_style=style(WHITE,9)
	paper_style.content_margin_left=12
	paper_style.content_margin_right=12
	f.add_theme_stylebox_override("normal",paper_style)
	return f

func session_screen():
	if admitted: return dashboard()
	var a=overlay("connect",938,665)
	txt(a,35,19,790,58,"Сетевая игра",34)
	txt(a,35,78,875,36,"До 4 игроков   /   Одна сеть Wi-Fi или VPN   /   UDP 27846",18,MUTED)
	button(a,849,25,53,47,"×",network_back,SOFT)
	txt(a,36,132,260,32,"Ваше имя",17)
	txt(a,332,132,270,32,"Код комнаты",17)
	txt(a,626,132,273,32,"IP ведущего",17)
	if not session_active: button(a,554,24,275,50,"Вставить приглашение",paste_invite,SOFT,DARK,17)
	var name_edit=field(a,35,172,278,nick,"Имя",14)
	var code=field(a,330,172,278,passkey,"От 4 символов",24)
	var ip=field(a,625,172,278,addr,"Например 192.168.1.2",46)
	name_edit.text_changed.connect(func(t): nick=t)
	code.text_changed.connect(func(t): passkey=t)
	ip.text_changed.connect(func(t): addr=t)
	txt(a,35,246,650,37,"Выбор ведущего",19)
	button(a,644,234,258,45,"Придумать код",make_code,SOFT,DARK,16)
	for j in 3:
		button(a,35+j*293,290,280,59,MODES[j],select_mode.bind(j),LIME if mode_id==j else SOFT)
	txt(a,35,361,866,50,MODE_HINTS[mode_id],17,MUTED)
	panel(a,35,430,868,1,"d9e3dd",0)
	var info="Ведущий продолжит свой магазин. Для входа к другу укажите его IP и код."
	if session_active: info="Вы можете открыть свой магазин для друзей. Для входа к другу выйдите в главное меню."
	elif available.is_empty(): info="Ведущий начнёт новую игру. Для входа к другу укажите его IP и код."
	txt(a,35,438,872,53,info,16,MUTED)
	button(a,35,502,422,68,"Создать комнату",start_host,MINT)
	if not session_active: button(a,479,502,422,68,"Войти к другу",start_client,DARK,WHITE)
	else: button(a,479,502,422,68,"Вернуться",network_back,SOFT)
	status_label=txt(a,35,584,870,55,"Используйте отдельный код для игры. Сообщите его только друзьям.",16,MUTED)

func select_mode(j):
	if room: return
	mode_id=j
	session_screen()

func feedback(t):
	if menu=="connect" and is_instance_valid(status_label): status_label.text=t
	else: toast(t)

func credentials():
	nick=nick.strip_edges()
	passkey=passkey.strip_edges()
	addr=addr.strip_edges()
	if nick=="" or passkey.length()<4:
		feedback("Введите имя и код комнаты длиной от четырёх символов.")
		return false
	return true

func player_row(t,lot):
	return {"nick":t,"lot":lot,"pos":LOTS[lot]+Vector3(0,0,3.8),"yaw":0.,"cash":0,"checks":0,"boost":0.,"day":1}

func start_host():
	if room or not credentials(): return
	if (session_active and (town.lost or not report.is_empty())) or (not session_active and (available.get("town",{}).get("lost",false) or not available.get("report",{}).is_empty())):
		return feedback("Сначала продолжите одиночную игру и завершите отчёт или арендуйте магазин.")
	room=ENetMultiplayerPeer.new()
	if test_mode: room.set_bind_ip("127.0.0.1")
	if room.create_server(PORT,3)!=OK:
		room=null
		return feedback("Не удалось открыть порт UDP 27846.")
	hosting=true
	admitted=true
	multiplayer.multiplayer_peer=room
	if not session_active:
		if available.is_empty(): new_store()
		else: continue_store()
	roster[1]=player_row(nick,town.home)
	my_stats()
	dashboard()

func start_client():
	if room or session_active or not credentials(): return
	if not addr.is_valid_ip_address(): return feedback("Введите IP ведущего в общей сети или VPN.")
	room=ENetMultiplayerPeer.new()
	if room.create_client(addr,PORT)!=OK:
		room=null
		return feedback("Не удалось начать соединение.")
	multiplayer.multiplayer_peer=room
	connecting_until=Time.get_ticks_msec()+13000
	feedback("Подключаемся…   × — отменить")

func identify():
	if room and not hosting: introduce.rpc_id(1,nick,passkey)

@rpc("any_peer","call_remote","reliable")
func introduce(who:String,code:String):
	var id=multiplayer.get_remote_sender_id()
	if not hosting or not wait_list.has(id) or roster.has(id): return
	if code!=passkey or who.strip_edges()=="" or who.length()>14 or who.contains("\n"):
		refused.rpc_id(id,"Проверьте код комнаты и имя.")
		return
	var site=town.home
	if mode_id!=0:
		site=-1
		for i in LOTS.size():
			if i!=town.home and not town.sites[i].owned and not network_lot(i):
				site=i
				break
		if site<0:
			refused.rpc_id(id,"В городе нет свободного помещения.")
			return
	wait_list.erase(id)
	roster[id]=player_row(who,site)
	welcome.rpc_id(id,mode_id,site,roster)
	broadcast_line("Город",who+" в игре  •  "+NAMES[site])

@rpc("authority","call_remote","reliable")
func refused(reason:String):
	close_link()
	feedback(reason)

@rpc("authority","call_remote","reliable")
func welcome(kind:int,site:int,players:Dictionary):
	if not room or hosting or admitted: return
	mode_id=kind
	roster=players
	admitted=true
	session_active=true
	available={}
	if mode_id!=0:
		save_path=("user://friend-" if save_path==GUEST_SLOT or test_mode else save_path.trim_suffix(".save")+"-friend-")+(nick+"|"+passkey+"|"+str(kind)).sha256_text().left(24)+".save"
		if FileAccess.file_exists(save_path):
			var file=slot_file(save_path,FileAccess.READ)
			if file: available=file.get_var()
			if available is Dictionary and available.has("town"): restore()
		available={}
	var previous=town.home
	if site!=previous and town.sites[site].owned:
		var old=town.sites[previous]
		town.sites[previous]=town.sites[site]
		town.sites[site]=old
	town.home=site
	update_town()
	if previous!=site or coop_guest(): jump(Vector3(0,0,3.8))
	if not report.is_empty(): show_report()
	else: resume()
	toast(MODES[mode_id]+"    /    P — друзья и чат")

func peer_left(id):
	if not hosting: return
	wait_list.erase(id)
	last_request.erase(id)
	if roster.has(id):
		var who=roster[id].nick
		roster.erase(id)
		broadcast_line("Город",who+" вышел из игры")
		update_town()

func link_failed():
	if not room or hosting: return
	if not admitted:
		close_link()
		feedback("Нет ответа. Проверьте адрес, доступ к UDP 27846 и код комнаты.")
	else: leave_room.call_deferred()

func close_link():
	if not room: return
	var old=room
	room=null
	hosting=false
	admitted=false
	old.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	roster.clear()
	wait_list.clear()
	last_request.clear()
	chat.clear()
	clear_actors()
	update_town()

func clear_actors():
	for a in avatars.values(): a.node.queue_free()
	avatars.clear()

func leave_room():
	if not room: return
	var was_owner=hosting
	if admitted and (hosting or mode_id!=0) and not save_game():
		if room.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED: return feedback("Ошибка сохранения")
	close_link()
	if was_owner: resume()
	elif not test_mode:
		session_active=false
		get_tree().reload_current_scene()

func return_title():
	if not room: return super()
	if not hosting: return leave_room()
	close_link()
	super()

func network_back():
	if room and not admitted: close_link()
	if session_active: resume()
	else: title_screen()

func my_stats():
	var r=roster[1]
	r.pos=body.position-district.position
	r.yaw=body.rotation.y+PI
	r.cash=funds
	r.checks=lifetime
	r.day=shift
	r.lot=town.home

@rpc("any_peer","call_remote","unreliable_ordered")
func motion(p:Vector3,yaw:float,cash:int,checks:int,day:int,site:int):
	var id=multiplayer.get_remote_sender_id()
	if not hosting or not roster.has(id) or not p.is_finite() or not is_finite(yaw) or p.length()>500: return
	var r=roster[id]
	r.pos=p
	r.yaw=yaw
	if mode_id!=0:
		r.cash=clampi(cash,-10000000,1000000000)
		r.checks=clampi(checks,0,10000000)
		r.day=clampi(day,1,10000000)
		if site>=0 and site<LOTS.size() and site!=town.home and not network_lot(site): r.lot=site

func network_frame(dt):
	if not admitted:
		if Time.get_ticks_msec()>connecting_until: link_failed()
		return
	if hosting:
		for id in wait_list.keys():
			if Time.get_ticks_msec()>wait_list[id]:
				wait_list.erase(id)
				room.disconnect_peer(id)
		for r in roster.values(): r.boost=maxf(0,r.boost-dt)
	last_send-=dt
	if last_send<=0 and room.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		last_send=.135
		if hosting:
			my_stats()
			var snapshot=shop_packet() if mode_id==0 and roster.size()>1 else {}
			packet_id+=1
			for id in roster:
				if id==1: continue
				if mode_id==0:
					roster[id].lot=town.home
					roster[id].checks=lifetime
					roster[id].cash=funds
					roster[id].day=shift
				if multiplayer.get_peers().has(id): relay.rpc_id(id,packet_id,roster,snapshot)
			track_players()
		else: motion.rpc_id(1,body.position-district.position,body.rotation.y+PI,funds,lifetime,shift,town.home)
		if menu=="friends": render_rows()
	for a in avatars.values():
		var n=a.node
		var distance=n.position.distance_to(a.goal)
		n.position=n.position.lerp(a.goal,minf(1,dt*13)) if distance<6 else a.goal
		n.rotation.y=lerp_angle(n.rotation.y,a.yaw,minf(1,dt*12))
		n.visible=n.position.distance_to(body.position)>.56
		if distance>.055: a.phase+=dt*9.
		for side in [-1,1]:
			var bend=sin(a.phase)*side*.45 if distance>.055 else 0.
			n.get_node("Foot"+str(side)).rotation.x=bend
			n.get_node("Arm"+str(side)).rotation.x=-bend

@rpc("authority","call_remote","reliable",1)
func relay(seq:int,players:Dictionary,snap:Dictionary):
	if not admitted or seq<=last_packet or hosting: return
	last_packet=seq
	var changed=roster.size()!=players.size()
	roster=players
	if changed: update_town()
	if coop_guest(): render_shop(snap)
	track_players()

func actor(key,id,pos,yaw,title=""):
	if not avatars.has(key):
		var n=person(id)
		n.position=pos
		if title!="":
			n.get_node("Basket").hide()
			var tag=label3(n,Vector3(0,2.16,0),title,.145,LIME)
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.outline_size=16
			tag.outline_modulate=Color(INK)
		avatars[key]={"node":n,"phase":0.,"goal":pos,"yaw":yaw}
	avatars[key].goal=pos
	avatars[key].yaw=yaw

func track_players():
	for id in roster:
		if id==multiplayer.get_unique_id(): continue
		var r=roster[id]
		actor(id,id%32,r.pos+district.position,r.yaw,r.nick)
		if mode_id!=0 and r.lot!=town.home:
			kiosks[r.lot].label.text=r.nick+"   /   "+str(r.checks)+" чеков"
	for id in avatars.keys():
		if id>0 and not roster.has(id):
			avatars[id].node.queue_free()
			avatars.erase(id)

const NET_FIELDS=["shift","funds","prices","stock","opened","closing","sales","sold","lifetime","equipment","custom_poses","upgrades","rating","complaints","clock_time","speed","auto_stock","crates","rush"]
func shop_packet():
	var s={"home":town.home,"door":town.get("door",0.),"side":office_side,"changes":town.changes,"leave":town.leave,
		"partner":corp.partner,"people":[],"team":[],"trash":[],"waiting":waiting_count(),"night":corp.night,"lost":town.lost}
	for k in NET_FIELDS: s[k]=get(k)
	for c in customers: s.people.append([c.id,c.model.position,c.model.rotation.y])
	for w in crew: s.team.append([w.model.position,w.model.rotation.y,w.item,w.model.visible])
	for dirt in messes: s.trash.append([dirt.id,dirt.node.position,dirt.kind])
	return s

func render_shop(s):
	var redraw=s.equipment!=equipment or s.custom_poses!=custom_poses or s.upgrades!=upgrades or s.changes!=town.changes or town.lost!=s.lost or town.home!=s.home
	var door_changed=town.get("door",0.)!=s.door or office_side!=s.side
	var past=stock
	var cost=prices
	var load_changed=crates!=s.crates
	for k in NET_FIELDS: set(k,s[k])
	for k in ["home","side","door","changes","leave","lost"]: town[k]=s[k]
	corp.partner=s.partner
	corp.night=s.night
	if door_changed: refresh_facade()
	if redraw or door_changed:
		update_town()
		refresh_all()
		call("move_to_aisle",body)
	else:
		for i in GOODS.size():
			if past[i]!=stock[i] or cost[i]!=prices[i]: refresh(i)
		if load_changed: refresh_delivery()
	door_sign.text="ОТКРЫТО" if opened else "ЗАКРЫТО"
	net_count=s.waiting
	var active=[]
	for c in s.people:
		var key=-1-c[0]
		active.append(key)
		actor(key,c[0],c[1],c[2])
	for key in avatars.keys():
		if key<0 and key not in active:
			avatars[key].node.queue_free()
			avatars.erase(key)
	for i in crew.size():
		var w=crew[i]
		var data=s.team[i]
		w.model.position=data[0]
		w.model.rotation.y=data[1]
		w.model.visible=data[3]
		if w.item!=data[2]:
			w.item=data[2]
			var parcel=w.model.get_node("Parcel")
			wipe(parcel)
			if w.item>=0: carton(parcel,w.item)
	for i in 3: staff[i].visible=has_cashier(i)
	if s.trash!=last_dirt:
		for dirt in messes:
			dirt.sensor.queue_free()
			dirt.node.queue_free()
		messes.clear()
		last_dirt=s.trash
		for dirt in last_dirt:
			mess_id=dirt[0]-1
			call("add_mess",dirt[1],dirt[2])
	call("light_day")
	update_hud()

func update_hud():
	super()
	if not coop_guest() or not tasks: return
	tasks.text="Общий магазин   /   Помощник\nR   Обслужить покупателя\nQ   Пополнить полку\nP   Заказы и чат"
	bearing.text="В очередях   "+str(net_count)
	widgets.key.text="P"
	widgets.hint_line.text="Друзья    /    В зале "+str(avatars.size()-roster.size()+1)
	if target!="":
		widgets.action.text="[ E ]   "+{"pay":"Обслужить","bin":"Урна","spill":"Вымыть","trash":"Подобрать","mop":"Швабра","pickup":"Выложить коробку"}.get(target,"Открыть команду")
		widgets.prompt.visible=true

func network_input(event):
	if menu=="invite":
		if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE: dashboard()
		return true
	if menu in ["connect","friends"]:
		if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE: network_back()
		return true
	if not coop_guest(): return false
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		request_work("place")
		return true
	if not event is InputEventKey or not event.pressed or event.echo: return false
	match event.physical_keycode:
		KEY_F11,KEY_M,KEY_E,KEY_G: return false
		KEY_Q: request_work("place")
		KEY_R: request_work("pay")
		KEY_TAB,KEY_B,KEY_ESCAPE,KEY_P,KEY_O,KEY_C: dashboard()
	return true

func pause_menu():
	if coop_guest(): dashboard()
	else: super()

func assist_target():
	match target:
		"pay": request_work("pay",target_id)
		"pickup": request_work("place")
		"mop": toggle_mop()
		"spill","trash":
			if target=="spill" and not mop_equipped: return toast("M   Возьмите швабру")
			request_work("tidy",target_id)
		_: dashboard()

func request_work(action,index=-1):
	if coop_guest(): help_shop.rpc_id(1,action,index)

@rpc("any_peer","call_remote","reliable")
func help_shop(action:String,index:int):
	var id=multiplayer.get_remote_sender_id()
	if not hosting or mode_id!=0 or not roster.has(id): return
	var result=assist_sale(action,index)
	reply.rpc_id(id,result)

func assist_sale(action,index):
	if town.lost or not report.is_empty() or sleeping or menu in ["plan","summary","checkout","risk","loss","deadline"]: return "Ведущий занят. Повторите позже."
	match action:
		"order":
			if index<0 or index>=GOODS.size() or locked(index): return "Товар недоступен"
			var cost=unit_cost(index)*8
			if funds<cost: return "Не хватает денег"
			if stock[index]+8*(pending_boxes(index)+1)>capacity(index): return "Нет места для новой коробки"
			funds-=cost
			expenses+=cost
			crates.append(index)
			refresh_delivery()
			return "Заказ принят   /   "+GOODS[index]+" × 8"
		"place":
			if crates.is_empty(): return "В фургоне нет свободных коробок"
			var item=crates.pop_back()
			stock[item]+=8
			refresh(item)
			refresh_delivery()
			return "На полке   /   "+GOODS[item]+" × 8"
		"pay":
			for i in 3:
				if index!=-1 and index!=i: continue
				if lanes[i].line.size() and lanes[i].line[0].model.position.distance_to(floorplan.line_spots[i][0])<.6:
					select_lane(i)
					finish_sale()
					return "Покупатель обслужен   /   Чек № "+str(sold)
			return "На кассе ещё никого нет"
		"tidy":
			for d in messes:
				if d.id==index:
					d.sensor.queue_free()
					d.node.queue_free()
					messes.erase(d)
					cleaned+=1
					rating=mini(100,rating+2)
					return "Чисто   /   Рейтинг +2"
	return "Уже сделано"

@rpc("authority","call_remote","reliable")
func reply(t:String): feedback(t)

func dashboard():
	if not admitted: return
	var a=overlay("friends",1030,740)
	txt(a,33,18,800,54,MODES[mode_id],31)
	var desc="Ведущий   •   Код "+passkey if hosting else "Вы в гостях   •   "+nick
	if hosting:
		var addresses=local_hosts()
		if invite_addr=="" and not addresses.is_empty(): invite_addr=addresses[0]
		if invite_addr!="": desc+="   •   IP  "+invite_addr
		button(a,595,29,227,49,"Пригласить",invitation,SOFT,DARK,18)
	txt(a,35,73,960,35,desc+"    /    "+("UDP 27846" if not coop_guest() else "Сохранение у ведущего"),17,MUTED)
	button(a,838,29,157,49,"В игру",resume,MINT)
	var left=panel(a,29,127,470,493,WHITE,17)
	txt(left,20,12,427,42,"Компании в городе",21)
	live_rows.clear()
	for i in 4:
		var line=panel(left,16,67+78*i,438,71,SOFT)
		live_rows.append([line,txt(line,14,2,415,36,"",17),txt(line,14,34,410,32,"",15,MUTED)])
	desk_stats=txt(left,20,390,430,89,"",16,MUTED)
	var right=panel(a,514,127,485,493,DARK,17)
	txt(right,20,11,410,47,"Сообщения",21,LIME)
	chat_box=txt(right,20,67,443,301,"",16,PAPER,0,false)
	chat_box.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	chat_box.max_lines_visible=12
	chat_box.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	chat_box.size=Vector2(443,301)
	chat_field=field(right,18,411,327,"","Сообщение друзьям",96)
	chat_field.text_submitted.connect(func(_value): send_chat())
	button(right,355,411,113,49,"Послать",send_chat,LIME,DARK,16)
	if coop_guest():
		order_select=OptionButton.new()
		a.add_child(order_select)
		order_select.position=Vector2(32,648)
		order_select.size=Vector2(262,57)
		order_select.add_theme_font_override("font",bold)
		order_select.add_theme_font_size_override("font_size",16)
		order_select.add_theme_color_override("font_color",Color(DARK))
		order_select.add_theme_stylebox_override("normal",style(WHITE,9))
		for i in GOODS.size():
			if not locked(i): order_select.add_item(GOODS[i]+"  /  "+money(8*unit_cost(i)),i)
		button(a,304,648,200,57,"Заказать  × 8",func(): request_work("order",order_select.get_selected_id()),MINT,DARK,17)
		button(a,514,648,218,57,"Касса   /   R",request_work.bind("pay"),SOFT,DARK,17)
	elif mode_id==1:
		button(a,31,648,699,57,"Рекламная кампания   /   350 ₽   /   60 секунд",action_send.bind("boost"),LIME)
	elif mode_id==2:
		button(a,31,648,344,57,"Общая реклама   /   400 ₽",action_send.bind("promo"),MINT,DARK,17)
		order_select=OptionButton.new()
		a.add_child(order_select)
		order_select.position=Vector2(386,648)
		order_select.size=Vector2(158,57)
		order_select.add_theme_stylebox_override("normal",style(DARK,9))
		button(a,553,648,178,57,"Дать 250 ₽",give_cash,SOFT,DARK,17)
	else:
		txt(a,36,645,675,61,"Управляйте сменой. Друзья помогут с заказами, полками и кассой.",17,MUTED)
	button(a,751,648,247,57,"Закрыть комнату" if hosting else "Выйти из сети",leave_room,RED,WHITE,17)
	render_rows()

func render_rows():
	var ids=roster.keys()
	ids.sort_custom(func(i,j): return roster[i].checks>roster[j].checks)
	var recipients=[]
	for j in 4:
		var line=live_rows[j]
		line[0].visible=j<ids.size()
		if j>=ids.size(): continue
		var r=roster[ids[j]]
		var me=ids[j]==multiplayer.get_unique_id()
		if not me: recipients.append(ids[j])
		line[1].text=r.nick+("  •  Вы" if me else "")+"   /   "+NAMES[r.lot]+("  +%d с"%ceili(r.boost) if r.boost>0 else "")
		line[2].text="День %d    •    Чеков %d    •    "%[r.day,r.checks]+money(r.cash)
	desk_stats.text=["R   Провести чек     /     Q   Выложить коробку\nE   Действие     /     M   Швабра",
		"Реклама привлекает на 60% больше гостей.\nУ соперников поток снижается на 14%.",
		"Реклама даёт всем +25% гостей до закрытия.\nВыберите друга для перевода."][mode_id]
	if mode_id==2 and order_select.get_meta("ids",[])!=recipients:
		order_select.set_meta("ids",recipients)
		order_select.clear()
		for id in recipients: order_select.add_item(roster[id].nick,id)
	chat_box.text="\n".join(chat.slice(maxi(0,chat.size()-4)))

func send_chat():
	var t=chat_field.text.strip_edges()
	if t=="" or not room: return
	chat_field.clear()
	if hosting: broadcast_line(nick,t)
	else: chat_in.rpc_id(1,t)

@rpc("any_peer","call_remote","reliable")
func chat_in(t:String):
	var id=multiplayer.get_remote_sender_id()
	if not hosting or not roster.has(id) or t.length()>96 or t.strip_edges()=="": return
	if Time.get_ticks_msec()-last_request.get(id,-1000)<300: return
	last_request[id]=Time.get_ticks_msec()
	broadcast_line(roster[id].nick,t.replace("\n"," "))

func broadcast_line(who,t):
	for id in roster:
		if id!=1 and multiplayer.get_peers().has(id): receive_chat.rpc_id(id,who,t)
	receive_chat(who,t)

@rpc("authority","call_remote","reliable")
func receive_chat(who:String,t:String):
	chat.append(who+"   ·   "+t)
	if chat.size()>30: chat.pop_front()
	message(who,t,menu!="friends" and who!=nick)
	if menu=="friends": render_rows()

func give_cash():
	if order_select.selected<0: return feedback("Дождитесь подключения друга")
	action_send("gift",order_select.get_selected_id())

const COSTS_NET={"gift":250,"boost":350,"promo":400}

func action_send(what,dest=0):
	if not admitted or not COSTS_NET.has(what) or town.lost: return
	var charge=COSTS_NET[what]
	if funds<charge: return feedback("Недостаточно денег")
	if what=="promo" and corp.ad==shift: return feedback("На эту смену реклама уже оплачена")
	funds-=charge
	expenses+=charge
	if hosting: execute_net(1,what,dest)
	else: transaction.rpc_id(1,what,dest)

@rpc("any_peer","call_remote","reliable")
func transaction(what:String,dest:int):
	var id=multiplayer.get_remote_sender_id()
	if not hosting or not roster.has(id) or not COSTS_NET.has(what): return
	execute_net(id,what,dest)

func execute_net(id,what,dest):
	var r=roster[id]
	if what=="gift" and mode_id==2 and roster.has(dest) and id!=dest:
		net_credit(dest,250,false)
		broadcast_line(r.nick,"Перевод 250 ₽ для "+roster[dest].nick)
	elif what=="boost" and mode_id==1 and r.boost<=0:
		r.boost=60.
		broadcast_line(r.nick,"Запускаю рекламу на минуту!")
	elif what=="promo" and mode_id==2:
		for j in roster:
			if j==1: activate_ad()
			else: activate_ad.rpc_id(j)
		broadcast_line(r.nick,"Оплачена реклама для всех компаний")
	else: net_credit(id,COSTS_NET[what],true)

func net_credit(id,value,refund):
	if id==1: receive_cash(value,refund)
	else: receive_cash.rpc_id(id,value,refund)

@rpc("authority","call_remote","reliable")
func receive_cash(value:int,refund:bool):
	funds+=value
	if refund: expenses-=value
	else: sales+=value
	feedback("Действие недоступно, деньги возвращены" if refund else "Перевод    +"+money(value))

@rpc("authority","call_remote","reliable")
func activate_ad(): corp.ad=shift


func local_hosts():
	var result=[]
	for ip in IP.get_local_addresses():
		if not ip.contains(".") or ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."): continue
		result.append(ip)
	return result

func make_code():
	if room: return
	passkey=Crypto.new().generate_random_bytes(4).hex_encode()
	session_screen()

func invitation():
	var a=overlay("invite",844,535)
	txt(a,35,23,739,55,"Пригласить друга",32)
	txt(a,35,87,785,66,"Выберите IP, доступный другу. Для VPN укажите адрес из приложения VPN.\nКод действует для выбранной комнаты. Пароль аккаунта не нужен.",17,MUTED)
	var choices=OptionButton.new()
	a.add_child(choices)
	choices.position=Vector2(35,178)
	choices.size=Vector2(365,63)
	choices.add_theme_stylebox_override("normal",style(DARK,10))
	choices.add_theme_font_override("font",bold)
	choices.add_theme_font_size_override("font_size",19)
	var ips=local_hosts()
	for ip in ips: choices.add_item(ip)
	if ips.is_empty(): choices.add_item("Введите IP справа")
	if invite_addr in ips: choices.select(ips.find(invite_addr))
	var edit=field(a,415,178,392,invite_addr,"IP ведущего",46)
	edit.size.y=63
	choices.item_selected.connect(func(i):
		if i<ips.size(): edit.text=ips[i])
	txt(a,35,252,754,58,"Код комнаты    "+passkey+"     /     UDP "+str(PORT),19)
	txt(a,35,311,780,57,"Другая сторона нажимает «Вставить приглашение» в сетевом меню.",17,MUTED)
	button(a,35,411,262,76,"Назад",dashboard,SOFT)
	button(a,315,411,490,76,"Скопировать IP и код",copy_invite.bind(edit))

func copy_invite(edit):
	var ip=edit.text.strip_edges()
	if not ip.is_valid_ip_address(): return feedback("Проверьте IP")
	invite_addr=ip
	DisplayServer.clipboard_set("MINT5 "+ip+" "+passkey)
	dashboard()
	feedback("Приглашение скопировано")

func parse_invite(raw):
	var parts=raw.strip_edges().split(" ",true,2)
	if parts.size()!=3 or parts[0]!="MINT5" or not parts[1].is_valid_ip_address(): return false
	if parts[2].length()<4 or parts[2].length()>24 or parts[2].contains("\n") or parts[2].contains("\r"): return false
	addr=parts[1]
	passkey=parts[2]
	return true

func paste_invite():
	if room: return
	if not parse_invite(DisplayServer.clipboard_get()): return feedback("Скопируйте приглашение целиком или введите IP и код вручную.")
	session_screen()
	feedback("IP и код заполнены. Проверьте адрес и нажмите «Войти к другу».")
