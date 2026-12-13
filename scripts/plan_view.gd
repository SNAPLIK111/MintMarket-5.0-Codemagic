extends Control

const Plan=preload("res://scripts/floorplan.gd")
const GREEN=Color("193e3a")
const PALE=Color("e5ece5")
const ORANGE=Color("ffe2aa")
const INK=Color("153a37")
const MINT=Color("38d39c")
const RED=Color("d14c32")

var game
var layout={}
var trial=Plan.new()
var original={}
var history=[]
var selected=-1
var hovered=-1
var moving=false
var held_down=false
var drag_start=Vector2.ZERO
var grab=Vector2.ZERO
var zoom=1.
var origin=Vector2.ZERO
var issue=""
var title_label:Label
var status:Label
var purchase=-1

func setup(shop,buy_id):
	game=shop
	purchase=buy_id
	layout=shop.current_layout()
	if purchase>=0:
		selected=shop.purchase_piece(purchase)
		layout[selected]=shop.initial_poses[selected]
	original=layout.duplicate()
	trial.setup_limits(game.equipment)
	zoom=minf((size.x-52)/trial.walls.size.x,(size.y-95)/trial.walls.size.y)
	origin=size*.5-trial.walls.get_center()*zoom-Vector2(0,12)
	clip_contents=true
	update_status()

func screen(point):
	return origin+point*zoom

func screen_rect(rect):
	return Rect2(screen(rect.position),rect.size*zoom)

func update_status():
	issue=""
	if selected>=0: issue=trial.overlap(selected,layout[selected],layout)
	if issue=="" and not trial.build(layout,game.equipment,false): issue=trial.fault
	if issue=="" and game.blocks_rubbish(layout):
		issue="Сначала уберите мусор с этого места"
	title_label.text=Plan.NAMES[selected] if selected>=0 else "Выберите предмет"
	if issue!="":
		status.text=issue
	elif moving:
		status.text="Можно поставить"
	elif selected>=0:
		status.text="Положение подходит"
	else:
		status.text="Перетащите предмет"
	status.add_theme_color_override("font_color",RED if issue!="" else Color("317658"))
	queue_redraw()

func object_at(cursor):
	if selected>=0 and screen_rect(Plan.bounds(selected,layout[selected])).has_point(cursor): return selected
	for id in layout:
		if screen_rect(Plan.bounds(id,layout[id])).has_point(cursor): return id
	return -1

func pick(id,cursor):
	selected=id
	history.append(layout.duplicate())
	var pose=layout[id]
	grab=(cursor-origin)/zoom-Vector2(pose.x,pose.z)
	drag_start=cursor
	moving=true
	held_down=true
	update_status()

func follow(cursor):
	var pos=((cursor-origin)/zoom-grab).snapped(Vector2(.1,.1))
	var pose=layout[selected]
	var half=Plan.bounds(selected,pose).size*.5
	var lo=((trial.walls.position+half)*10).ceil()*.1
	var hi=((trial.walls.end-half)*10).floor()*.1
	pos=pos.clamp(lo,hi)
	if absf(pose.x-pos.x)<.001 and absf(pose.z-pos.y)<.001: return
	layout[selected]=Vector3(pos.x,pose.y,pos.y)
	update_status()

func rotate_piece():
	if selected<0: return
	if not moving: history.append(layout.duplicate())
	var pose=layout[selected]
	pose.y=(int(pose.y)+1)%4
	layout[selected]=pose
	update_status()

func drop():
	held_down=false
	if issue!="":
		game.sound("bad",-7)
		return
	moving=false
	game.sound("tap")
	update_status()

func undo():
	if history.is_empty(): return
	layout=history.pop_back()
	moving=false
	held_down=false
	update_status()

func reset():
	history.append(layout.duplicate())
	moving=false
	held_down=false
	for id in layout: layout[id]=game.initial_poses[id]
	update_status()

func _gui_input(event):
	if event is InputEventMouseMotion:
		if moving and held_down and event.position.distance_to(drag_start)>4:
			follow(event.position)
		else:
			hovered=object_at(event.position)
			queue_redraw()
		mouse_default_cursor_shape=CURSOR_DRAG if moving else (CURSOR_POINTING_HAND if hovered>=0 else CURSOR_ARROW)
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			undo()
			accept_event()
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		accept_event()
		if event.pressed:
			var chosen=object_at(event.position)
			if moving and chosen<0:
				follow(event.position)
				drop()
			else:
				if chosen>=0: pick(chosen,event.position)
				else:
					selected=-1
					update_status()
		elif moving and held_down:
			held_down=false
			if event.position.distance_to(drag_start)>4:
				follow(event.position)
				drop()
			else:
				moving=false
				if layout==history.back(): history.pop_back()
				update_status()

func box(rect,fill,r=6):
	var style=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(r)
	draw_style_box(style,rect)

func label_at(center,text,font_size,color):
	var width=game.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(game.bold,center+Vector2(-width*.5,font_size*.36),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func draw_object(id):
	var pose=layout[id]
	var rect=screen_rect(Plan.bounds(id,pose))
	var mid=rect.get_center()
	var bg=Color("ffdaa2")
	var line=Color("b66a24")
	if id in [2,5,7,15,17]:
		bg=Color("bfe9fa")
		line=Color("237999")
	elif id in [8,9]:
		bg=Color("d5e988")
		line=Color("619342")
	elif id in [10,11,12]:
		bg=Color("9be6c5")
		line=Color("127158")
	elif id==13:
		bg=Color("dcd4fa")
		line=Color("7266ad")
	var active=id==selected
	if active and issue!="":
		bg=Color("ffb9ac")
		line=RED
	var border=line
	if active or id==hovered: border=INK if issue=="" else RED
	box(rect.grow(-.5),border)
	box(rect.grow(-3.5 if active else -2),bg,4)
	var dir=Plan.facing(id,pose)
	var offset=dir*rect.size*.5
	var arrow=mid+offset+dir*6
	var tangent=Vector2(-dir.y,dir.x)
	draw_colored_polygon(PackedVector2Array([arrow+dir*4,arrow-dir*4+tangent*6,arrow-dir*4-tangent*6]),line)
	draw_set_transform(mid,0 if int(pose.y)%2==0 else -PI/2)
	var pixels=Plan.size_for(id)*zoom
	var font_size=clampi(int(pixels.x*.135),13,18)
	var text=Plan.NAMES[id]
	while font_size>9 and game.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>pixels.x-12: font_size-=1
	label_at(Vector2.ZERO,text,font_size,INK)
	draw_set_transform(Vector2.ZERO)
	if active:
		for pt in [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y)]:
			draw_circle(pt,4,border)

func _draw():
	if not game: return
	var floor_rect=screen_rect(trial.walls)
	box(floor_rect.grow(5),INK,7)
	box(floor_rect,Color("fbfcf8"),4)
	for x in range(-16,17):
		if x>trial.walls.position.x and x<trial.walls.end.x:
			draw_line(screen(Vector2(x,trial.walls.position.y)),screen(Vector2(x,trial.walls.end.y)),PALE,1.)
	for z in range(-5,6):
		draw_line(screen(Vector2(trial.walls.position.x,z)),screen(Vector2(trial.walls.end.x,z)),PALE,1.)
	var entry=screen(Vector2(Plan.ENTRANCE.x,trial.walls.end.y))
	box(screen_rect(Plan.DOOR_MAT),Color("cbe9df"),3)
	label_at(entry+Vector2(0,31),"ВХОД",15,GREEN)
	draw_line(entry-Vector2(zoom,0),entry+Vector2(zoom,0),MINT,6.)
	for rect in trial.fixed:
		var r=screen_rect(rect)
		if rect.size.y>1:
			box(r,GREEN)
			draw_set_transform(r.get_center(),-PI/2)
			label_at(Vector2.ZERO,"Уборка",mini(13,int(r.size.y*.23)),Color.WHITE)
			draw_set_transform(Vector2.ZERO)
		else:
			var pt=r.get_center()
			draw_circle(pt,r.size.x*.54,Color("48875a"))
			draw_circle(pt+Vector2(4,-3),r.size.x*.27,Color("96cc72"))
	for id in layout:
		if id!=selected: draw_object(id)
	if selected>=0: draw_object(selected)
	for item in game.messes:
		var p=item.node.position
		draw_circle(screen(Vector2(p.x,p.z)),5,RED)
	var player=game.body.position
	if player.z<5.2:
		var pt=screen(Vector2(player.x,player.z))
		draw_circle(pt,8,Color.WHITE)
		draw_circle(pt,6,Color("1a75df"))

