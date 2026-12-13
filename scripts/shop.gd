extends "res://scripts/factory.gd"

var town={}
var stock = [12,12,12,12,12,9,10,12,12,10,12,8,0,0,0,0,48,48]
var prices = RETAIL.duplicate()
var upgrades = [false,false,false,false,false]
var rows = []
var tags = []
var cover:Node3D
var delivery:Node3D
var door_sign:Label3D
var register:Label3D
var counter_items:Node3D
var sun:DirectionalLight3D
var sky:Environment
var packing:Node3D
var person_id=0
var crates=[]
var held=-1
var opened=false
var queue=[]
var customers=[]
var camera:Camera3D
var till_camera:Camera3D
var body:CharacterBody3D
var cashier:Node3D
const CREW_NAMES=["Аня","Максим","Лера"]
const UNIFORMS=["186551","335697","91456d"]
var crew=[]
var auto_stock=true
var dispatch_timer=0.
const CLERK_START=Vector3(-1.11,0,8.35)
var doors=[]
var traffic=[]
var door_gap=0.0
const LOADING=Vector3(-1.88,.635,9.12)
const Plan=preload("res://scripts/floorplan.gd")
var floorplan=Plan.new()
var fixtures={}
var initial_poses={}
var custom_poses={}
var cleaning_group:Node3D
var corner_plants=[]
var layout_changed=false
const TILL = Vector3(3.65,0,3.44)
const DESK = Vector3(-4.52,0,3.53)

const CHECKOUTS=[TILL,Vector3(8.65,0,3.44),Vector3(-8.65,0,3.44)]
const RACK_POS=[-3.9,-1.3,1.3,3.9,7.23,9.83,-7.23,-9.83,12.43,15.03,-12.43,-15.03]
const RACK_NAMES=["БАКАЛЕЯ","НАПИТКИ","МОЛОЧНОЕ","К ЧАЮ","СНЕКИ","ФЕРМА","ВЫПЕЧКА","МОРОЗИЛКА","АЗИЯ","ОБЕДЫ","ДЛЯ ДОМА","ДЕСЕРТЫ"]
var equipment=[false,false,false,false,false,false,false,false,false,false,false,false]
var sections=[]
var section_flags=[]
var side_walls=[]
var registers=[]
var belts=[]
var staff=[]
var lanes=[]
var lane=0
var mop:Node3D
var mop_stand:Node3D
var mop_equipped=false
var bag_count=0
var messes=[]
var mess_id=0
var bin:Node3D
var rating=90
var complaints=0
var cleaned=0
var rush=0.0
var rush_cooldown=0.0

func make_shop():
	Plan.set_entry(0.)
	while stock.size()<GOODS.size(): stock.append(0)
	for index in 3:
		lanes.append({"line":[],"scanned":0,"total":0,"change":0,"paid":0,"bank":false,"auto_clock":0.0})
	queue=lanes[0].line
	gfx_root = group(self)
	sky=Environment.new()
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("acdff5")
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color("fffbf6")
	sky.ambient_light_energy=.59
	sky.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	sky.tonemap_exposure=1.0
	var env=WorldEnvironment.new()
	env.environment=sky
	add_child(env)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-42,29,0)
	sun.light_energy=1.07
	sun.light_color=Color("ffebc5")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=36
	var fill=DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees=Vector3(-56,-36,0)
	fill.light_energy=.22
	fill.light_color=Color("e3f7ff")
	block(Vector3(0,-.09,0),Vector3(12.1,.18,11.1),"floor")
	solid(Vector3(0,-.12,0),Vector3(12.1,.24,11.1))
	block(Vector3(0,4.35,0),Vector3(12.3,.16,11.15),"f7efdf")
	block(Vector3(0,2.1,-5.55),Vector3(12,.15+4.12,.15),"19564e")
	solid(Vector3(0,2.1,-5.55),Vector3(12,4.28,.15))
	for side in [-1,1]:
		var door=group(self,Vector3(side*.52,0,5.69))
		doors.append(door)
		for height in [.09,1.04,2.55]:
			shape(door,Vector3(0,height,0),Vector3(1.05,.092,.058),INK if height!=1.04 else MINT)
		for edge in [-.49,.49]:
			shape(door,Vector3(edge,1.31,0),Vector3(.054,2.56,.058),INK)
		shape(door,Vector3(0,1.3,0),Vector3(.97,2.5,.015),"94edd927")
		mat("94edd927").transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		label3(door,Vector3(0,1.37,.03),"МЯТА",.152)
		label3(door,Vector3(0,1.37,-.03),"МЯТА",.152,PAPER,PI)
	block(Vector3(0,3.8,5.74),Vector3(12.1,1.04,.21),INK)
	label3(gfx_root,Vector3(.27,3.83,5.865),"МЯТА",.55)
	shape(gfx_root,Vector3(-.84,3.83,5.88),Vector3(.81,.81,1),"logo",4)
	label3(gfx_root,Vector3(3.75,3.82,5.87),"08:00   –   20:00",.227,LIME)
	label3(gfx_root,Vector3(-3.76,3.82,5.87),"МАГАЗИН У ДОМА",.206,LIME)
	for j in 81: block(Vector3(-6+j*.15,3.53,-5.45),Vector3(.044,1.52,.04),"206359")
	label3(gfx_root,Vector3(.43,3.53,-5.35),"МЯТА",.73)
	shape(gfx_root,Vector3(-1.11,3.53,-5.34),Vector3(1.04,1.04,1),"logo",4)
	for s in [-1,1]:
		block(Vector3(s*3.84,3.52,-5.37),Vector3(3.8,.032,.03),"6cd4a3")
	block(Vector3(0,3.79,5.5),Vector3(12,1,.28),INK)
	block(Vector3(0,3.3,5.5),Vector3(12,.095,.35),WOOD)
	door_sign=Label3D.new()
	add_child(door_sign)
	for i in 17:
		block(Vector3(-5.65+i*.71,3.25,5.97),Vector3(.71,.12,1.12),["f7e9bc","3daa82"][i%2],0,Vector3(-.21,0,0))
		block(Vector3(-5.65+i*.71,3.04,6.51),Vector3(.71,.24,.1),["f7e9bc","3daa82"][i%2])
	for j in 15:
		block(Vector3(-5.95+.85*j,4.22,0),Vector3(.068,.13,11.05),WOOD)
	for x in [-3.85,0,3.85]:
		for z in [-3.25,.25,3.76]:
			block(Vector3(x,3.94,z),Vector3(.027,.68,.027),METAL)
			block(Vector3(x,3.62,z),Vector3(.71,.31,.71),INK,3)
			block(Vector3(x,3.46,z),Vector3(.69,.045,.69),"+fff5ca",1)
			block(Vector3(x,3.44,z),Vector3(.31,.14,.31),"+fff8d2",2)
	for x in [-2,2]:
		for z in [-3.1,.06,3.2]:
			block(Vector3(x,4.14,z),Vector3(.35,.15,2.49),PAPER)
			block(Vector3(x,4.054,z),Vector3(.29,.048,2.42),"+fff9d9")
	city()
	loading_zone()
	bake()
	for id in [0,1,2,3,8,9,10,13]:
		gfx_root=group(self)
		region=gfx_root
		build_piece(id)
		bake()
	region=null
	body=CharacterBody3D.new()
	add_child(body)
	var hit=CollisionShape3D.new()
	hit.shape=CapsuleShape3D.new()
	hit.shape.radius=.29
	hit.shape.height=1.77
	body.add_child(hit)
	hit.position.y=.89
	body.position=Vector3(0,.01,3.93)
	camera=Camera3D.new()
	body.add_child(camera)
	camera.position.y=1.62
	camera.fov=71
	camera.near=.04
	camera.rotation.x=-.044
	till_camera=Camera3D.new()
	add_child(till_camera)
	till_camera.fov=65
	till_camera.position=Vector3(3.41,1.96,4.76)
	till_camera.rotation.x=-.425
	camera.make_current()
	packing=group(camera,Vector3(.33,-.46,-.72),-.15)
	delivery=group(self)
	register=registers.front()
	counter_items=belts.front()
	for index in 3:
		var worker=person(2+7*index)
		worker.get_node("Basket").hide()
		worker.position=CHECKOUTS[index]+Vector3(0,0,1.01)
		worker.rotation.y=PI
		shape(worker,Vector3(0,1.03,.15),Vector3(.34,.45,.06),INK)
		label3(worker,Vector3(0,1.14,.187),"МЯТА",.077,LIME)
		staff.append(worker)
	cashier=staff.front()
	build_extensions()
	make_cleaning_station()
	for i in 3:
		var worker=person([9,16,5][i])
		worker.get_node("Basket").hide()
		var home=[CLERK_START,Vector3(-1.97,0,7.99),Vector3(-.44,0,8.85)][i]
		worker.position=home
		worker.rotation.y=-.83
		for side in [-1,1]:
			shape(worker,Vector3(0,1.05,side*.138),Vector3(.37,.54,.07),UNIFORMS[i])
			label3(worker,Vector3(0,1.17,side*.179),"МЯТА",.077,LIME,PI if side<0 else 0)
		group(worker,Vector3(0,.88,.385)).name="Parcel"
		crew.append({"model":worker,"home":home,"item":-1,"route":[],"stride":0.,"unload":0.,"placed":0})
	refresh_all()

func crew_size():
	return 1+int(upgrades[3])+int(upgrades[4])

func pending_boxes(item):
	var count=crates.count(item)+int(held==item)
	for worker in crew:
		if worker.item==item: count+=1
	return count

func in_transit():
	var count=0
	for worker in crew:
		if worker.item>=0: count+=1
	return count

func city():
	for j in 17:
		for k in 4:
			block(Vector3(j-8,-.028,5.94+k*.896),Vector3(.993,.048,.883),["d1c7b8","c8bdad","cfc7ba"][(j+k)%3])

func rack(j):
	var x=RACK_POS[j]
	var fridge=j in [2,5,7,9,11]
	var edge="b8d5db" if fridge else WOOD
	var back="a2b9bc" if fridge else "b18b5f"
	block(Vector3(x,1.3,-5.21),Vector3(2.54,2.6,.24),back)
	block(Vector3(x,.159,-4.88),Vector3(2.54,.32,.82),INK)
	shadow(gfx_root,Vector3(x,.012,-4.42),4.2,1.05)
	solid(Vector3(x,1.32,-4.93),Vector3(2.55,2.64,.97))
	for s in [-1,1]:
		block(Vector3(x+s*1.23,1.39,-4.86),Vector3(.086,2.58,.76),edge)
		block(Vector3(x+s*1.18,1.34,-4.54),Vector3(.028,2.08,.04),"+ffedb9" if not fridge else "+dbffff")
	block(Vector3(x,2.58,-4.86),Vector3(2.55,.45,.82),INK)
	block(Vector3(x,2.8,-4.86),Vector3(2.55,.073,.83),edge)
	label3(gfx_root,Vector3(x,2.585,-4.43),RACK_NAMES[j],.216)
	label3(gfx_root,Vector3(x-.998,2.585,-4.425),"%02d"%(j+1),.124,LIME)
	for k in 4:
		var y=1.879-.52*k
		var id=j*4+k+(2 if j>=4 else 0)
		block(Vector3(x,y,-4.83),Vector3(2.43,.083,.786),edge)
		block(Vector3(x,y-.025,-4.42),Vector3(2.39,.104,.05),INK)
		block(Vector3(x,y-.08,-4.54),Vector3(2.38,.02,.06),"+fff1c5")
		block(Vector3(x,y-.02,-4.37),Vector3(.48,.131,.045),"+fff4cc")
		tags.append(label3(gfx_root,Vector3(x,y-.021,-4.34),"",.104,INK))
		rows.append(group(gfx_root,Vector3(x,y+.045,-4.68)))
		solid(Vector3(x,y+.163,-4.58),Vector3(2.43,.515,.45),"stock",id,true)
		if fridge:
			block(Vector3(x,y+.199,-5.08),Vector3(2.34,.42,.01),"+a4d5d9")
	if j==3:
		cover=group(gfx_root,Vector3(x,1.33,-4.254))
		shape(cover,Vector3.ZERO,Vector3(2.53,2.65,.17),"315552")
		for k in 22: shape(cover,Vector3(0,k*.117-1.24,.099),Vector3(2.48,.028,.035),INK)
		shape(cover,Vector3.ZERO,Vector3(2.06,.91,.12),INK)
		shape(cover,Vector3(0,0,.142),Vector3(2.05,.81,.05),INK)
		label3(cover,Vector3(0,.12,.18),"СКОРО",.26,LIME)
		label3(cover,Vector3(0,-.16,.18),"Новый отдел  •  Tab",.134)

func fruit(j):
	var x=[-2.63,2.63][j]
	var i=16+j
	var z=-.45
	shadow(gfx_root,Vector3(x,.01,z),4.3,3.83)
	solid(Vector3(x,.57,z),Vector3(2.11,1.14,1.57),"stock",i)
	block(Vector3(x,.52,z),Vector3(1.93,1.03,1.4),INK)
	for k in 5: block(Vector3(x,.2+.162*k,z),Vector3(2.015,.145,1.5),WOOD)
	block(Vector3(x,.98,z),Vector3(2.13,.14,1.58),INK)
	for s in [-1,1]:
		block(Vector3(x+s*1.02,1.13,z),Vector3(.085,.24,1.59),WOOD)
		block(Vector3(x,1.13,z+s*.754),Vector3(2.10,.24,.076),WOOD)
		block(Vector3(x,.64,z+s*.771),Vector3(1.44,.44,.069),INK)
		label3(gfx_root,Vector3(x,.64,z+s*.811),GOODS[i].to_upper(),.21,PAPER,0 if s==1 else PI)
		block(Vector3(x+s*.88,2.26,z),Vector3(.021,1.78,.021),METAL)
		block(Vector3(x+s*.63,3.77,z),Vector3(.012,1.06,.012),METAL)
	block(Vector3(x,3.01,z),Vector3(2.1,.49,.136),INK)
	for s in [-1,1]:
		label3(gfx_root,Vector3(x,3.01,z+s*.076),["САДОВЫЕ","ЦИТРУСЫ"][j],.211,LIME,0 if s==1 else PI)
	block(Vector3(x,1.15,z+.817),Vector3(.61,.221,.05),"+ffedac")
	tags.append(label3(gfx_root,Vector3(x,1.15,z+.847),"",.154,INK))
	rows.append(group(gfx_root,Vector3(x,1.093,z)))

func workstations(index):
	var number="%02d" % (index+1)
	for p in [DESK if index==-1 else CHECKOUTS[index]]:
		var desk=p==DESK
		var w=2.28 if desk else 2.98
		block(p+Vector3(0,.5,0),Vector3(w,.96,1.08),INK)
		solid(p+Vector3(0,.57,0),Vector3(w+.08,1.14,1.19),"desk" if desk else "pay",index)
		shadow(gfx_root,p+Vector3(0,.01,0),w*2,2.52)
		for j in int(w/.085):
			block(p+Vector3(-w/2+.065+j*.085,.519,-.548),Vector3(.059,.737,.05),WOOD)
		block(p+Vector3(0,.99,0),Vector3(w+.09,.125,1.19),WOOD if desk else "e5dfc8")
		block(p+Vector3(0,.925,0),Vector3(w+.1,.061,1.2),MINT)
		block(p+Vector3(0,.55,-.601),Vector3(1.73,.41,.068),INK)
		label3(gfx_root,p+Vector3(0,.55,-.641),"КОМПЬЮТЕР" if desk else "КАССА  "+number,.207,PAPER,PI)
		var m=p+Vector3(-.58 if desk else .83,1.055,0)
		block(m+Vector3(0,.182,0),Vector3(.085,.364,.099),METAL)
		block(m+Vector3(0,.02,0),Vector3(.418,.03,.256),METAL)
		block(m+Vector3(0,.447,0),Vector3(.708,.479,.106),"192a30")
		block(m+Vector3(0,.447,0),Vector3(.646,.424,.111),"+173936")
		solid(m+Vector3(0,.37,0),Vector3(.736,.738,.24),"desk" if desk else "pay",index)
		label3(gfx_root,m+Vector3(0,.531,-.06),"МЯТА" if desk else "КАССА",.111,LIME,PI)
		label3(gfx_root,m+Vector3(0,.356,-.06),"[ TAB ]   Заказ" if desk else "[ E ]   Оплата",.069,PAPER,PI)
		if not desk:
			registers.append(label3(gfx_root,m+Vector3(0,.447,.06),"0 ₽",.145,MINT))
			block(p+Vector3(-.416,1.06,0),Vector3(1.844,.025,.933),"273238")
			for k in 2: block(p+Vector3(-.416,1.083,-.478+k*.955),Vector3(1.84,.047,.048),"a1b7b2")
			block(p+Vector3(.36,1.086,0),Vector3(.3,.02,.72),"203234")
			for k in 4: block(p+Vector3(.31+k*.024,1.098,0),Vector3(.009,.005,.63),"+f25249")
			block(p+Vector3(.81,1.097,-.339),Vector3(.247,.083,.32),METAL)
			block(p+Vector3(.81,1.143,-.402),Vector3(.202,.012,.124),"+68d0bd")
			for k in 9: block(p+Vector3(.75+.06*(k%3),1.142,-.315+.051*floor(k/3.0)),Vector3(.046,.016,.034),PAPER)
			belts.append(group(gfx_root,p+Vector3(-1.07,1.082,.055)))
		else:
			block(m+Vector3(0,.035,-.33),Vector3(.56,.044,.18),METAL)
			for k in 3: block(m+Vector3(0,.057,-.38+.05*k),Vector3(.52,.01,.031),"627675")
			plant(p+Vector3(-.94,1.057,.21),.39)
	if index<0: return
	var tx=CHECKOUTS[index].x
	label3(gfx_root,Vector3(tx,2.8,3.54),"КАССА  "+number,.22,LIME,PI)
	block(Vector3(tx,2.8,3.64),Vector3(1.64,.5,.16),INK)
	for s in [-1,1]: block(Vector3(tx+s*.61,3.55,3.64),Vector3(.017,1.39,.017),METAL)
	label3(gfx_root,Vector3(tx,2.8,3.74),number,.28,LIME)

func refresh_all():
	apply_extensions()
	cover.visible=not upgrades[0]
	cashier.visible=upgrades[1]
	for i in crew.size(): crew[i].model.visible=i<crew_size() and i not in town.get("leave",[])
	door_sign.text="ОТКРЫТО" if opened else "ЗАКРЫТО"
	for i in GOODS.size(): refresh(i)
	refresh_delivery()

func wipe(n):
	for child in n.get_children():
		n.remove_child(child)
		child.queue_free()

func refresh(i):
	tags[i].text=str(prices[i])+" ₽"
	var n=rows[i]
	if n.get_child_count()==0 and stock[i]>0:
		# Each part of the retail package shares one draw call for the whole row.
		var sample=product(n,Vector3.ZERO,i)
		var count=48 if i in [16,17] else 24
		for part in sample.get_children():
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=part.mesh
			mm.instance_count=count
			for k in count:
				var pos=Vector3((k%8-3.5)*.274,0,-floor(k/8.0)*.221)
				if i in [16,17]: pos=Vector3((k%8-3.5)*.229,.028,.534-floor(k/8.0)*.217)
				var transform3d=Transform3D(Basis(Vector3.UP,.06*sin(k*13.0)),pos)
				mm.set_instance_transform(k,transform3d*part.transform)
			var instance=MultiMeshInstance3D.new()
			instance.multimesh=mm
			instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(instance)
		sample.free()
	for item in n.get_children(): item.multimesh.visible_instance_count=stock[i]

func carton(n,i):
	shape(n,Vector3(0,.129,0),Vector3(.521,.258,.421),"c99055")
	shape(n,Vector3(0,.26,0),Vector3(.086,.004,.424),"ecc489")
	for s in [-1,1]:
		shape(n,Vector3(0,.13,s*.212),Vector3(.289,.157,.007),PAPER)
		label3(n,Vector3(0,.165,s*.217),GOODS[i],minf(.046,.415/GOODS[i].length()),INK,0 if s==1 else PI)
		label3(n,Vector3(0,.092,s*.217),"× 8",.047,INK,0 if s==1 else PI)
		shape(n,Vector3(s*.197,.131,0),Vector3(.074,.262,.43),COLORS[i])
	shape(n,Vector3(.108,.264,.015),Vector3(.13,.176,1),i,4,Vector3(-PI2,0,0))

func refresh_delivery():
	wipe(delivery)
	wipe(packing)
	if held>=0: carton(packing,held)
	if crates.size()>0:
		for j in mini(3,crates.size()):
			var c=group(delivery,LOADING+Vector3(.095,j*.263,.065),PI2+.045*j)
			carton(c,crates[crates.size()-1-j])
		label3(delivery,LOADING+Vector3(.18,.16+.263*mini(3,crates.size()),0),"× "+str(crates.size()),.13,LIME,PI2)
		
func person(idx=-1):
	if idx<0:
		person_id+=1
		idx=person_id
	var n=group(self)
	var skin=["f9c298","bc7b55","f1b08a","8c543c","ffd5ad"][idx%5]
	var hair=["392922","553529","281e1c","d3994c","853829","614543"][idx%6]
	var shirt=["ec8753","5ea4db",INK,"db6e80","8167ba","f5b941","469281"][idx%7]
	shadow(n,Vector3(0,.014,0),1.53,.968)
	for s in [-1,1]:
		var leg=group(n,Vector3(s*.113,.807,0))
		leg.name="Foot"+str(s)
		shape(leg,Vector3(0,-.339,0),Vector3(.185,.712,.229),"314457",1)
		shape(leg,Vector3(0,-.712,.038),Vector3(.193,.143,.328),"eaddbf",2)
		shape(leg,Vector3(0,-.766,.038),Vector3(.193,.062,.312),"f5efe7")
		var arm=group(n,Vector3(s*.259,1.26,0))
		arm.name="Arm"+str(s)
		shape(arm,Vector3(0,-.312,0),Vector3(.116,.46,.115),skin,1)
		shape(arm,Vector3(0,-.107,0),Vector3(.158,.347,.18),shirt,2)
		shape(arm,Vector3(0,-.548,0),Vector3(.129,.166,.14),skin,2)
	shape(n,Vector3(0,1.033,0),Vector3(.472,.562,.319),shirt,1)
	shape(n,Vector3(0,1.259,0),Vector3(.612,.252,.324),shirt,2)
	shape(n,Vector3(0,1.38,0),Vector3(.173,.21,.172),skin,1)
	shape(n,Vector3(0,1.585,0),Vector3(.389,.437,.384),skin,2)
	shape(n,Vector3(0,1.716,-.037),Vector3(.431,.281,.415),hair,2)
	shape(n,Vector3(-.071,1.726,.119),Vector3(.286,.114,.163),hair,2,Vector3(0,0,.24))
	if idx%2:
		shape(n,Vector3(0,1.531,-.144),Vector3(.417,.516,.269),hair,2)
		shape(n,Vector3(0,1.827,-.106),Vector3(.235,.239,.21),hair,2)
	for s in [-1,1]:
		shape(n,Vector3(s*.186,1.56,0),Vector3(.079,.111,.066),skin,2)
		shape(n,Vector3(s*.072,1.591,.176),Vector3(.031,.049,.026),"311f22",2)
		shape(n,Vector3(s*.074,1.646,.175),Vector3(.067,.016,.021),hair,2)
		shape(n,Vector3(s*.035,1.493,.171),Vector3(.048,.011,.015),"8d4744",2,Vector3(0,0,s*.23))
	shape(n,Vector3(0,1.54,.192),Vector3(.049,.048,.052),skin,2)
	var basket=group(n,Vector3(.402,.63,.091))
	basket.name="Basket"
	var golden=idx%10==0
	shape(basket,Vector3.ZERO,Vector3(.317,.244,.44),"e39c26" if golden else "288765")
	shape(basket,Vector3(0,.124,0),Vector3(.336,.043,.461),"+ffe888" if golden else MINT)
	if golden:
		label3(basket,Vector3(0,0,.225),"VIP",.115,INK)
		label3(basket,Vector3(0,0,-.225),"VIP",.115,INK,PI)
	for s in [-1,1]: shape(basket,Vector3(-.048,.193,s*.172),Vector3(.027,.164,.026),METAL)
	shape(basket,Vector3(-.048,.272,0),Vector3(.036,.035,.37),METAL)
	n.scale=Vector3.ONE*(.93+.021*(idx%6))
	return n

func loading_zone():
	var van=group(self,Vector3(-4.04,0,9.78))
	solid(Vector3(-4.12,1.35,9.77),Vector3(4.21,2.7,1.98),"supply")
	solid(LOADING+Vector3(.06,.35,0),Vector3(1.05,1.76,1.05),"pickup")
	shape(van,Vector3(-.26,.56,0),Vector3(4.35,.312,1.84),METAL)
	shape(van,Vector3(.34,1.51,0),Vector3(3.21,1.99,1.98),"eef6e2")
	shape(van,Vector3(.34,.78,0),Vector3(3.23,.42,2),INK)
	shape(van,Vector3(-1.86,.89,0),Vector3(1.37,.766,1.89),"33bf93")
	shape(van,Vector3(-1.8,1.6,0),Vector3(1.14,.795,1.81),"284755")
	shape(van,Vector3(-1.8,2.04,0),Vector3(1.25,.126,1.91),"33bf93")
	shape(van,Vector3(-1.56,1.6,-.93),Vector3(.059,.78,.043),INK)
	shape(van,Vector3(-2.51,.64,0),Vector3(.28,.201,1.91),METAL)
	shape(van,Vector3(.34,1.1,-1.005),Vector3(3.21,.083,.045),MINT)
	label3(van,Vector3(.19,1.89,-1.016),"МЯТА",.401,INK,PI)
	shape(van,Vector3(1.26,1.89,-1.02),Vector3(.65,.65,1),"logo",4,Vector3(0,PI,0))
	label3(van,Vector3(.34,1.449,-1.017),"ПОСТАВКИ   •   08–20",.178,INK,PI)
	shape(van,Vector3(1.964,1.5,0),Vector3(.086,1.8,1.78),"293c3d")
	for shelf in 3:
		var y=.73+.456*shelf
		shape(van,Vector3(2.017,y,.38),Vector3(.074,.042,.94),"9fa9a2")
		for slot in 2:
			shape(van,Vector3(2.036,y+.197,.165+.461*slot),Vector3(.055,.327,.423),"ba834e")
			shape(van,Vector3(2.067,y+.197,.165+.461*slot),Vector3(.014,.33,.079),"edc58e")
	label3(van,Vector3(2.016,2.137,0),"ВЫДАЧА ЗАКАЗОВ",.147,LIME,PI2)
	shape(van,Vector3(2.12,.584,0),Vector3(.89,.092,1.91),"9bb5b0")
	for s in [-1,1]:
		shape(van,Vector3(1.978,1.28,s*.935),Vector3(.089,.41,.068),"ee5f42")
		for x in [-1.76,1.31]:
			shape(van,Vector3(x,.351,s*.93),Vector3(.787,.218,.787),"202e32",1,Vector3(PI2,0,0))
			shape(van,Vector3(x,.351,s*1.04),Vector3(.432,.052,.432),"9cb1b4",1,Vector3(PI2,0,0))
	shadow(van,Vector3(0,-.018,0),7.8,3.8)

func animate_street(dt):
	var nearby=absf(body.position.z-5.67)<1.76 and absf(body.position.x-Plan.ENTRANCE.x)<1.45
	for worker in crew:
		if worker.model.visible and absf(worker.model.position.z-5.67)<1.9: nearby=true
	for customer in customers:
		var pos=customer.model.position
		if absf(pos.z-5.67)<1.9 and absf(pos.x-Plan.ENTRANCE.x)<1.6:
			nearby=true
			break
	door_gap=move_toward(door_gap,1.0 if nearby else 0.0,dt*3.1)
	doors[0].position.x=Plan.ENTRANCE.x-.52-door_gap
	doors[1].position.x=Plan.ENTRANCE.x+.52+door_gap
	traffic_step(dt)

func traffic_step(_dt): pass

func build_extensions():
	for s in [1,-1]:
		gfx_root=group(self)
		region=gfx_root
		side_walls.append(gfx_root)
		for z in [-3.6,4.76]:
			plant(Vector3(s*5.38,0,z),1.25)
			corner_plants.append(gfx_root.get_child(-1))
		var x=s*6.05
		block(Vector3(x,2.1,0),Vector3(.15,4.3,11.1),"ffeccc")
		solid(Vector3(x,2.1,0),Vector3(.15,4.3,11.1))
		block(Vector3(x-s*.09,.6,0),Vector3(.07,1.21,11),INK)
		block(Vector3(x-s*.12,1.23,0),Vector3(.09,.076,11),WOOD)
		block(Vector3(x-s*.09,3.69,0),Vector3(.08,.27,11),"47bf96")
		for j in 59:
			block(Vector3(x-s*.136,.62,-5.45+j*.19),Vector3(.015,1.1,.02),"25564d")
		for j in 3:
			var z=j*2.39-2.85
			block(Vector3(s*5.91,2.37,z),Vector3(.087,1.52,1.19),WOOD)
			block(Vector3(s*5.85,2.37,z),Vector3(.04,1.43,1.1),PAPER)
			shape(gfx_root,Vector3(s*5.824,2.37,z),Vector3(.98,1.32,1),[13,4,0,7,9,12][j+3 if s>0 else j],4,Vector3(0,-s*PI2,0))
		bake()
	for wing in 4:
		var side=wing%2
		var sign_x=1 if side==0 else -1
		var center=sign_x*(8.6 if wing<2 else 13.8)
		for slot in (5 if wing<2 else 3):
			gfx_root=group(self)
			region=gfx_root
			sections.append(region)
			section_flags.append(wing*5+slot if wing<2 else 10+side)
			match slot:
				0:
					block(Vector3(center,-.09,0),Vector3(5.2,.18,11.1),"floor")
					solid(Vector3(center,-.12,0),Vector3(5.2,.24,11.1))
					block(Vector3(center,4.35,0),Vector3(5.2,.16,11.15),"f7efdf")
					for z in [-5.55,5.29]:
						block(Vector3(center,2.1,z),Vector3(5.2,4.3,.16),INK if z<0 else PAPER)
						solid(Vector3(center,2.1,z),Vector3(5.2,4.3,.16))
					block(Vector3(center,1,5.18),Vector3(5.25,2,.1),INK)
					block(Vector3(center,2,5.12),Vector3(5.24,.11,.08),WOOD)
					for j in 6:
						block(Vector3(center+(j-2.5)*.856,4.2,0),Vector3(.065,.13,11.05),WOOD)
					for z in [-3.35,.2,3.44]:
						block(Vector3(center,4.1,z),Vector3(3.3,.12,.43),"+fff4cc")
					label3(gfx_root,Vector3(center,3.45,-5.45),["СВЕЖИЙ ВЫБОР","ВКУС ДНЯ","КУХНИ МИРА","ДОМ И ДЕСЕРТЫ"][wing],.44 if wing<2 else .37,LIME)
					if wing>=2:
						var accent=["e27540","9272b7"][side]
						block(Vector3(center,3.98,-5.43),Vector3(5.18,.13,.06),accent)
						for k in 3:
							var px=center+1.49*(k-1)
							block(Vector3(px,2.77,5.17),Vector3(1.24,1.71,.045),WOOD)
							block(Vector3(px,2.77,5.14),Vector3(1.15,1.62,.04),PAPER)
							shape(gfx_root,Vector3(px,2.77,5.1),Vector3(1.02,1.48,1),34+side*8+k*3,4,Vector3(0,PI,0))
						for k in 2:
							var drop=Vector3(center+(2*k-1)*1.28,3.55,.65)
							block(drop+Vector3.UP*.41,Vector3(.024,.76,.024),METAL)
							block(drop,Vector3(.71,.34,.71),accent,3)
							block(drop-Vector3.UP*.17,Vector3(.69,.04,.69),"+fff5ca",1)
				1,2: build_piece((4 if wing<2 else 14)+side*2+slot-1)
				3: build_piece(11+side)
			bake()
	region=null

func apply_extensions():
	for i in sections.size():
		var section=sections[i]
		section.visible=equipment[section_flags[i]]
		for child in section.get_children():
			if child is StaticBody3D:
				if not child.has_meta("mask"): child.set_meta("mask",child.collision_layer)
				child.collision_layer=child.get_meta("mask") if section.visible else 0
	for j in 2:
		side_walls[j].position.x=(5.2 if j==0 else -5.2)*(int(equipment[5*j])+int(equipment[10+j]))
	cleaning_group.position.x=side_walls[1].position.x
	for j in 3: staff[j].visible=has_cashier(j)
	apply_layout()

func has_cashier(index):
	return cashier_hired(index) and index+3 not in town.get("leave",[])

func cashier_hired(index):
	return upgrades[1] if index==0 else equipment[(index-1)*5+4]

func has_lane(index):
	return index==0 or equipment[(index-1)*5+3]

func make_cleaning_station():
	cleaning_group=group(self)
	region=cleaning_group
	var corner=Vector3(-5.52,0,1.63)
	bin=group(cleaning_group,corner)
	shape(bin,Vector3(0,.395,0),Vector3(.59,.79,.59),INK,1)
	shape(bin,Vector3(0,.789,0),Vector3(.64,.086,.64),MINT,1)
	shape(bin,Vector3(0,.834,0),Vector3(.501,.016,.501),"162425",1)
	label3(bin,Vector3(.301,.51,0),"УРНА",.105,PAPER,PI2)
	solid(corner+Vector3(0,.42,0),Vector3(.66,.84,.66),"bin")
	mop_stand=group(cleaning_group,Vector3(-5.48,0,.75))
	solid(Vector3(-5.48,.86,.75),Vector3(.44,1.72,.59),"mop")
	shape(cleaning_group,Vector3(-5.78,2.01,.735),Vector3(.06,.31,1.09),INK)
	label3(cleaning_group,Vector3(-5.74,2.01,.735),"УБОРКА   /   M",.117,LIME,PI2)
	region=null
	mop=group(camera,Vector3(.28,-.43,-.86))
	for n in [mop_stand,mop]:
		shape(n,Vector3(0,.069,0),Vector3(.22,.088,.59),MINT)
		shape(n,Vector3(0,.03,0),Vector3(.25,.06,.629),"e0d1ad")
		shape(n,Vector3(0,.89,0),Vector3(.046,1.61,.046),"b8c5c6",1)
		shape(n,Vector3(0,1.59,0),Vector3(.066,.32,.066),INK,1)
	mop.rotation=Vector3(1.17,.23,0)
	mop.hide()

func build_piece(id):
	fixtures[id]=gfx_root
	if Plan.is_rack(id):
		var index=id if id<8 else id-6
		initial_poses[id]=Vector3(RACK_POS[index],0,-4.93)
		rack(index)
	elif id<10:
		initial_poses[id]=Vector3(-2.63 if id==8 else 2.63,0,-.45)
		fruit(id-8)
	elif id<13:
		initial_poses[id]=CHECKOUTS[id-10]
		workstations(id-10)
	else:
		initial_poses[id]=DESK
		workstations(-1)

func current_layout():
	var result={}
	for id in fixtures:
		if fixtures[id].visible:
			result[id]=custom_poses.get(id,initial_poses[id])
	return result

func apply_layout():
	var layout=current_layout()
	if not floorplan.build(layout,equipment):
		push_error("Планировка: "+floorplan.fault)
		return
	for id in layout:
		var pose=layout[id]
		var rotation_basis=Basis(Vector3.UP,pose.y*PI2)
		fixtures[id].transform=Transform3D(rotation_basis,Plan.at(pose)-rotation_basis*initial_poses[id])
	for index in 3:
		if not has_lane(index): continue
		var pose=layout[10+index]
		staff[index].position=Plan.at(pose,Vector3(0,0,1.05))
		staff[index].rotation.y=PI+pose.y*PI2
	position_till_camera()
	layout_changed=true

func position_till_camera():
	var pose=floorplan.poses.get(10+lane,CHECKOUTS[lane])
	till_camera.position=Plan.at(pose,Vector3(-.24,1.96,1.32))
	till_camera.rotation=Vector3(-.425,pose.y*PI2,0)

func product_fixture(i):
	if i<16: return int(i/4)
	if i<18: return i-8
	if i>=34: return 14+int((i-34)/4)
	return 4+int((i-18)/4)
