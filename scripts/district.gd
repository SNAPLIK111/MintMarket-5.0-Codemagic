extends "res://scripts/front.gd"

var city_lights=[]
const LOTS=[Vector3.ZERO,Vector3(-50,0,-36),Vector3(51,0,0),Vector3(-50,0,39),Vector3(45,0,39),Vector3(124,0,-36),Vector3(-124,0,-36),Vector3(124,0,39),Vector3(-124,0,39)]
const NAMES=["Площадь","Клевер","Маяк","Груша","Заря","Волна","Рынок","Поля","Лимон"]
const BRANDS=["257569","416d36","355891","c27b24","ad4941","337082","985222","517243","a37c22"]
const TOWER=Vector3(0,0,-47)
const BANK=Vector3(48,0,-39)
const ROOM=Vector3(0,0,-10)
const UP=Vector3(0,33,0)
const SCALE_POS=Vector3(-3.2,0,-11.9)
const SCOOT=Vector3(4.6,0,7.35)
const JOBS=["Аня","Максим","Лера","Кассир 01","Кассир 02","Кассир 03"]
var district:Node3D
var kiosks=[]
var scooter:Node3D
var bike_sensor:StaticBody3D
var riding=false
var ride_speed=0.
var movie=""
var film_time=0.
var film_start=Vector3.ZERO
var film_yaw=0.
var film_pitch=0.
var lift_dir=1
var visitors=[]
var beacon:Label3D
var guest:Node3D
var seated=false
var visitor_id=-1
var sample_prop:Node3D
var shutter:Node3D

func start_town():
	town={"home":0,"lost":false,"deed":shift+2,"fake":false,"signed":0,"bank_paid":0,
		"arrears":0,"payroll":{},"paid":[],"asked":[],"leave":[],"paid_today":0,
		"goal":0,"sample":{},"sites":[],"bike":SCOOT,"yaw":-PI/2,
		"cinema":false,"cycle":0,"changes":[false,false,false,false,false,false],"branch_income":0}
	for i in LOTS.size():
		town.sites.append({"owned":false,"level":1+i%3,"till":0,"sales":0,"stock":16,"growth":0})
	town.fake=randi()%2==0

func begin_zone(pos=Vector3.ZERO):
	gfx_root=group(district,pos)
	region=gfx_root
	return gfx_root

func end_zone():
	bake()
	region=null

func wall(pos,size,color,act="",idx=-1):
	block(pos,size,color)
	return solid(pos,size,act,idx)

func signboard(pos,w,h,message,color=INK,sz=.27,rev=false):
	block(pos,Vector3(w,h,.09),color)
	label3(gfx_root,pos+Vector3(0,0,-.055 if rev else .055),message,sz,PAPER,PI if rev else 0)

func tree_at(x,z):
	var base=Vector3(x,0,z)
	block(base+Vector3.UP*1.35,Vector3(.32,2.7,.32),"80543c",1)
	solid(base+Vector3.UP,Vector3(.37,2,.37))
	shadow(gfx_root,base+Vector3.UP*.012,5.3,4.7)
	for k in 6:
		block(base+Vector3(.8*sin(k*2.39),3.12+.55*cos(k),.81*cos(k*2.39)),Vector3(2.45,2.2,2.36),["53984c","76ba50","408454"][k%3],2)

func near_street(_z): return false

func make_district():
	start_town()
	district=group(self)
	sky.adjustment_enabled=true
	sky.adjustment_saturation=1.10
	sky.adjustment_contrast=1.018
	sky.adjustment_brightness=.985
	sky.fog_enabled=true
	sky.fog_light_color=Color("accde5")
	sky.fog_density=.00135
	sky.fog_sky_affect=.06
	begin_zone()
	block(Vector3(0,-.133,0),Vector3(321,.23,259),"pavers")
	solid(Vector3(0,-.12,0),Vector3(321,.24,259))
	for s in [-1,1]:
		solid(Vector3(s*152,1.5,0),Vector3(1,4,260))
		solid(Vector3(0,1.5,s*121),Vector3(320,4,1))
	for z in [-68,-20,13,55,91]:
		block(Vector3(0,-.035,z),Vector3(318,.05,7.6),"asphalt")
		for x in range(-150,152,4):
			block(Vector3(x,-.004,z),Vector3(2,.012,.09),"f3e7c4")
		for x in [-102,-77,-24,24,77,102]:
			for d in [-5,5]:
				for j in 9: block(Vector3(x+d,.003,z-3.1+j*.77),Vector3(2,.012,.38),"fdf4d7")
	for x in [-102,-77,-24,24,77,102]:
		block(Vector3(x,-.034,0),Vector3(7.5,.05,255),"asphalt")
		for z in range(-150,152,4):
			block(Vector3(x,-.002,z),Vector3(.1,.011,1.8),"fff2ce")
		for z in range(-110,113,14):
			if near_street(z): continue
			var p=Vector3(x+4.72,0,z)
			block(p+Vector3.UP*2.3,Vector3(.121,4.6,.121),METAL,1)
			block(p+Vector3(-.69,4.57,0),Vector3(1.48,.13,.17),INK)
			city_lights.append(p+Vector3(-1.11,4.21,0))
			block(p+Vector3(-1.11,4.47,0),Vector3(.72,.1,.38),"+fff4cc")
	for x in [-69,-30,-16,16,30,69]:
		for z in [-76,-59,-27,-10,6,24,44,66,85]:
			if abs(x)==16 and z in [-10,6]: continue
			tree_at(x,z)
	for row in [-93,-80,-49,-8,32,72,100]:
		for col in [-95,-60,-40,-10,10,40,60,95]:
			if abs(col)<90 and row in [-49,-8,32]: continue
			if abs(col)<20 and row==72: continue
			if abs(col)>90: col=90*signi(col)
			var h=10+abs(col*7+row*13)%24
			var c=["brick","668994","brick","d6bf95","acb4b1"][abs(col+row)%5]
			wall(Vector3(col,h*.5,row),Vector3(16,h,11),c)
			block(Vector3(col,h,row),Vector3(16.5,.6,11.5),PAPER)
			for side in [-1,1]:
				for j in range(2,h,3):
					block(Vector3(col,j+.92,row+5.53*side),Vector3(16.14,.135,.27),PAPER)
					for k in 6:
						var window=Vector3(col-6.5+k*2.58,j,row+side*5.535)
						block(window,Vector3(1.67,1.53,.1),"+ffdfa1" if (k+j+col)%8==0 else "37566e")
						block(window+Vector3(0,0,.069*side),Vector3(.059,1.57,.062),"b9b9ae")
						if (k+col)%3==0:
							block(window+Vector3(0,-.8,.51*side),Vector3(2.07,.15,1.17),"c5c6b8")
							block(window+Vector3(0,-.42,1.08*side),Vector3(2.06,.69,.08),"526775")
							block(window+Vector3(0,-.046,1.08*side),Vector3(2.09,.05,.1),"bdc6c1")
							for edge in [-1,1]:
								block(window+Vector3(edge,-.42,.51*side),Vector3(.08,.69,1.12),"526775")
	for center in [Vector3(0,0,34),Vector3(-48,0,0)]:
		block(center,Vector3(27,.025,19),"turf")
		for s in [-1,1]:
			for k in range(-10,11,5): tree_at(center.x+k,center.z+s*7)
			block(center+Vector3(0,.026,s*4.5),Vector3(27,.025,2.4),"e7d5b9")
			for k in [-7,7]:
				var seat=center+Vector3(k,.42,s*3.3)
				block(seat,Vector3(2.8,.14,.66),WOOD)
				for leg in [-1,1]: block(seat+Vector3(leg,-.21,0),Vector3(.15,.43,.5),INK)
		block(center+Vector3.UP*.3,Vector3(6,.6,6),PAPER,1)
		block(center+Vector3.UP*.58,Vector3(5.5,.09,5.5),"44b7d4",1)
		block(center+Vector3.UP*1.2,Vector3(.5,2.4,.5),PAPER,3)
		block(center+Vector3.UP*2.2,Vector3(2.2,.26,2.2),"53ccdc",1)
		solid(center+Vector3.UP*.5,Vector3(5,1,5))
	end_zone()
	for i in LOTS.size(): make_site(i)
	make_bank()
	make_tower()
	make_office()
	make_scooter()
	build_stalls()
	additional_scenery()
	for i in 10:
		var actor=person(32+i)
		actor.reparent(district,false)
		actor.get_node("Basket").hide()
		actor.hide()
		visitors.append(actor)
	update_town()

func hall(w,d,title,theme,h=4.2,roof=true):
	var z=d*.5
	var x=w*.5
	block(Vector3(0,-.04,0),Vector3(w,.09,d),"floor")
	if roof: block(Vector3(0,h,0),Vector3(w,.18,d),"faf0d7")
	wall(Vector3(0,h/2,-z),Vector3(w,h,.18),theme)
	for side in [-1,1]:
		wall(Vector3(side*x,h/2,0),Vector3(.18,h,d),"f3e1c0")
		wall(Vector3(side*(x+1.4)*.5,h/2,z),Vector3(x-1.4,h,.2),theme)
		block(Vector3(side*(x+1.4)*.5,1.62,z+.11),Vector3(x-1.9,2.35,.04),"355667")
		block(Vector3(side*(x+1.4)*.5,1.62,z+.143),Vector3(.08,2.35,.04),PAPER)
		block(Vector3(side*(x-.12),.62,0),Vector3(.06,1.24,d),theme)
		block(Vector3(side*x*.52,h-.15,0),Vector3(.39,.09,d*.74),"+fff9d6")
		plant(Vector3(side*(x-.8),0,z-1.2),1.35)
	signboard(Vector3(0,3.55,z+.12),w+.18,1.12,title,theme,.54)
	block(Vector3(0,.02,z),Vector3(2.76,.03,1.5),theme)
	for j in 7: block(Vector3(0,.04,z-.58+j*.19),Vector3(2.54,.01,.036),PAPER)

func counter(pos,act,idx,title,c=INK,w=3.5):
	wall(pos+Vector3.UP*.52,Vector3(w,1.04,1.02),c,act,idx)
	block(pos+Vector3.UP*1.05,Vector3(w+.12,.1,1.17),WOOD)
	block(pos+Vector3.UP*.94,Vector3(w+.04,.055,1.08),MINT)
	label3(gfx_root,pos+Vector3(0,.57,.53),title,.179,PAPER)
	if act!="boss": block(pos+Vector3(.82,1.33,.06),Vector3(.67,.46,.088),METAL)
	block(pos+Vector3(-.62,1.11,.03),Vector3(.55,.017,.42),PAPER)
	solid(pos+Vector3(0,1.44,0),Vector3(w,1.1,1.17),act,idx,true)

func greeter(pos,idx):
	var actor=person(idx)
	actor.reparent(gfx_root,false)
	actor.position=pos
	actor.get_node("Basket").hide()
	shape(actor,Vector3(0,1.05,.15),Vector3(.36,.51,.06),INK)
	label3(actor,Vector3(0,1.17,.19),"МЯТА" if idx==9 else "•",.076,LIME)
	return actor

func make_site(i):
	var base=begin_zone(LOTS[i])
	hall(12,10,NAMES[i].to_upper(),BRANDS[i])
	counter(Vector3(2.55,0,.7),"rival",i,"КАССА   /   E",BRANDS[i])
	greeter(Vector3(2.6,0,-.39),8+i)
	var nameplate=label3(base,Vector3(0,2.91,5.23),"",.19,LIME)
	var shopper=person(22+i)
	shopper.reparent(base,false)
	shopper.position=Vector3(-1.6,0,1.4)
	var data={"shopper":shopper,"base":base,"label":nameplate,"racks":[]}
	kiosks.append(data)
	for j in 3:
		var x=(j-1)*3.45
		block(Vector3(x,1.36,-4.47),Vector3(3.21,2.72,.41),WOOD)
		for k in 5:
			block(Vector3(x,.26+.49*k,-4.13),Vector3(3.25,.093,.82),PAPER)
		solid(Vector3(x,1.3,-4.12),Vector3(3.25,2.6,1),"rival",i)
		signboard(Vector3(x,2.57,-3.96),3.25,.39,["ТОВАРЫ","НОВИНКИ","ПРЕМИУМ"][j],BRANDS[i],.175)
	end_zone()
	for j in 3:
		var goods=begin_zone(LOTS[i])
		for k in 4:
			var id=site_item(i,k)
			for cell in 8:
				var pos=Vector3((j-1)*3.45+(cell-3.5)*.367,.48+.49*k,-3.95)
				block(pos,Vector3(.227,.338,.15),COLORS[id])
				block(pos+Vector3(0,0,.078),Vector3(.226,.337,1),id,4)
		end_zone()
		data.racks.append(goods)

func site_item(i,k): return [[0,1,2,3],[26,27,28,29],[22,23,24,25],[18,19,20,21],[46,47,48,49],[12,13,14,15],[38,39,40,41],[30,31,32,33],[0,1,2,3]][i][k]

func make_bank():
	begin_zone(BANK)
	hall(14,12,"БАНК   /   СЕВЕР","24436c",5.)
	counter(Vector3(0,0,-1.92),"bankdesk",0,"ПЛАТЕЖИ   •   E","24436c",5.)
	greeter(Vector3(0,0,-3.06),15)
	signboard(Vector3(0,2.77,-5.85),9,.94,"АРЕНДА   /   РАСЧЁТЫ","24436c",.41)
	for s in [-1,1]:
		for j in 3:
			block(Vector3(s*5,1.52,-3+j*2.35),Vector3(.34,3.04,.34),WOOD,1)
			block(Vector3(s*5,3.12,-3+j*2.35),Vector3(.87,.41,.87),"+ffe6ad",3)
	end_zone()

func make_tower():
	begin_zone(TOWER)
	hall(16,14,"ВХОД","183c4d",5.)
	counter(Vector3(-4,0,.4),"reception",0,"РЕСЕПШЕН","255f68")
	greeter(Vector3(-4,0,-.7),19)
	for k in 6:
		block(Vector3(0,.026,5.29-1.42*k),Vector3(2.42,.022,1.44),"246771")
		for s in [-1,1]:
			block(Vector3(.143*s,.045,5.29-1.42*k),Vector3(.38,.022,.063),LIME,0,Vector3(0,-s*.56,0))
	for level in [0.,33.]:
		var y=Vector3.UP*level
		for s in [-1,1]:
			wall(y+Vector3(s*1.52,1.9,-5.3),Vector3(.2,3.8,3.28),METAL)
		signboard(y+Vector3(0,3.16,-3.66),3.12,.68,"ЛИФТ   /   "+("12 ↑" if level==0 else "1 ↓"),INK,.29)
		solid(y+Vector3(0,1.28,-4.49),Vector3(2.8,2.56,1.15),"lift",0,true)
		wall(y+Vector3(0,1.34,-5.84),Vector3(2.95,2.68,.17),"4b6979","lift")
		block(y+Vector3(0,1.31,-5.74),Vector3(.028,2.6,.01),INK)
		signboard(y+Vector3(0,1.4,-5.71),1.35,.55,"[ E ]",INK,.26)
		block(y+Vector3(0,.035,-5.35),Vector3(2.8,.036,2.8),"8ab5b6")
	wall(Vector3(0,32.88,0),Vector3(16,.24,14),"floor")
	block(Vector3(0,37.5,0),Vector3(16,.23,14),PAPER)
	for s in [-1,1]:
		wall(Vector3(s*8,35,0),Vector3(.22,4.7,14),WOOD)
		wall(Vector3(s*4.68,35,.14),Vector3(6.6,4.4,.15),"23515b")
		block(Vector3(s*3.4,37.28,0),Vector3(.44,.12,12),"+fff5d5")
		plant(UP+Vector3(s*2.17,0,-.55),1.65)
	signboard(UP+Vector3(0,3,.12),3.8,.57,"1201   /   ДОГОВОРЫ",INK,.24,true)
	wall(UP+Vector3(0,2,7),Vector3(16,4.7,.18),"174251")
	wall(UP+Vector3(0,2,-7),Vector3(16,4.7,.2),"aec4be")
	signboard(UP+Vector3(0,2.32,6.83),7.5,.9,"СЕВЕР   /   УПРАВЛЕНИЕ","174251",.37,true)
	for j in 2:
		var s=2*j-1
		plant(UP+Vector3(s*3.27,0,5.35),1.9)
		block(UP+Vector3(s*5.5,1.26,6.52),Vector3(2.87,2.51,.7),WOOD)
		for k in 3:
			for z in 8:
				block(UP+Vector3(s*5.5+(z-3.5)*.303,.56+k*.76,6.12),Vector3(.275,.63,.48),[INK,PAPER,"8a4637"][z%3])
	var desk=UP+Vector3(0,0,3.74)
	counter(desk,"deed",0,"","183641",3.9)
	label3(gfx_root,desk+Vector3(0,.6,-.53),"ДОГОВОРЫ   •   E",.21,LIME,PI)
	var man=UP+Vector3(0,0,4.62)
	block(man+Vector3(0,.94,.33),Vector3(.84,1.32,.21),"543728")
	block(man+Vector3(0,.6,0),Vector3(.79,.18,.81),"543728")
	block(man+Vector3(0,1.01,0),Vector3(.72,.79,.43),"18283d",2)
	block(man+Vector3(0,1.18,-.21),Vector3(.24,.36,.04),PAPER)
	block(man+Vector3(0,1.17,-.25),Vector3(.076,.31,.05),"86282d")
	block(man+Vector3(0,1.57,0),Vector3(.49,.57,.48),"dfa578",2)
	for s in [-1,1]:
		block(man+Vector3(s*.088,1.59,-.215),Vector3(.041,.045,.04),INK,2)
		block(man+Vector3(s*.093,1.657,-.214),Vector3(.089,.022,.022),"5c3528",0,Vector3(0,0,.14*s))
		block(man+Vector3(s*.242,1.53,0),Vector3(.084,.13,.087),"df9b6b",2)
		block(man+Vector3(s*.37,1.17,-.28),Vector3(.205,.194,.77),"1f334a",2)
		block(man+Vector3(s*.34,1.17,-.63),Vector3(.17,.117,.21),"dfa578",2)
	block(man+Vector3(0,1.51,-.244),Vector3(.059,.071,.071),"c68962",2)
	block(man+Vector3(0,1.427,-.194),Vector3(.103,.016,.03),"643d34")
	block(Vector3(0,19,0),Vector3(15.96,27.5,13.95),"254858")
	for k in range(1,13):
		for s in [-1,1]:
			block(Vector3(0,4.9+k*2.72,7.14*s),Vector3(16.33,.16,.28),"88a8ac")
			for j in 7:
				block(Vector3((j-3)*2.22,3.52+k*2.72,7.08*s),Vector3(2.03,2.43,.12),"+ffdb91" if (k+j*3)%11==0 else "427083")
			block(Vector3(s*8.01,4.9+k*2.72,0),Vector3(.21,.16,14.18),"88a8ac")
	for j in range(-4,5): block(Vector3(j*1.99,21.32,7.24),Vector3(.1,32.42,.13),"c4dbda")
	signboard(Vector3(0,38.17,7.23),16.33,2.15,"С Е В Е Р",INK,1.29)
	end_zone()

func make_office():
	gfx_root=group(self,ROOM)
	region=gfx_root
	block(Vector3(0,-.04,0),Vector3(9,.08,8),"floor")
	block(Vector3(0,3.65,0),Vector3(9,.16,8),PAPER)
	for s in [-1,1]:
		wall(Vector3(0,1.8,s*4),Vector3(9,3.7,.15),"eed3ae")
		block(Vector3(2*s,3.5,0),Vector3(.36,.1,5),"+fff5e3")
		plant(Vector3(3.43,0,s*3),1.42)
	signboard(Vector3(0,2.53,-3.84),6,.81,"МЯТА   /   ДИРЕКТОР",INK,.38)
	wall(Vector3(0,1.22,3.84),Vector3(1.94,2.44,.2),INK,"to_store")
	signboard(Vector3(0,1.46,3.71),1.76,.49,"В ЗАЛ   /   E",INK,.18,true)
	var desk=Vector3(.22,0,-.91)
	counter(desk,"boss",0,"КАБИНЕТ   /   E",INK,3.24)
	block(Vector3(.24,.54,-2.14),Vector3(.82,.18,.87),"754538")
	block(Vector3(.24,.98,-2.59),Vector3(.82,1.1,.19),"754538")
	var scales=SCALE_POS-ROOM
	counter(scales,"scale",0,"ВЕСЫ   /   E","457078",2.)
	block(scales+Vector3(0,1.18,0),Vector3(.72,.11,.68),METAL)
	block(scales+Vector3(0,1.27,0),Vector3(.73,.09,.69),PAPER)
	sample_prop=group(gfx_root,scales+Vector3.UP*1.33)
	end_zone()
	beacon=label3(self,Vector3.ZERO,"",.26,LIME)
	beacon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	beacon.outline_modulate=Color(INK)
	beacon.outline_size=22
	beacon.hide()
	shutter=group(self)
	shape(shutter,Vector3(0,1.37,5.82),Vector3(2.28,2.74,.19),METAL)
	label3(shutter,Vector3(0,1.68,5.94),"ЗАКРЫТО",.27,PAPER)
	region=shutter
	solid(Vector3(0,1.37,5.82),Vector3(2.28,2.74,.19))
	region=null
	guest=person(9)
	guest.get_node("Basket").hide()
	guest.hide()

func make_scooter():
	scooter=group(self)
	scooter.position=SCOOT
	scooter.rotation.y=-PI/2
	region=scooter
	bike_sensor=solid(Vector3(0,.65,0),Vector3(.78,1.32,1.81),"ride",0,true)
	region=null
	for z in [-.63,.63]:
		shape(scooter,Vector3(0,.32,z),Vector3(.63,.17,.63),"1b2533",1,Vector3(0,0,PI2))
		shape(scooter,Vector3(0,.32,z),Vector3(.35,.19,.35),"b9c9c4",1,Vector3(0,0,PI2))
	shape(scooter,Vector3(0,.4,0),Vector3(.46,.13,1.24),INK)
	shape(scooter,Vector3(0,.65,.42),Vector3(.58,.52,.99),"ff7140",2)
	shape(scooter,Vector3(0,.88,.36),Vector3(.52,.16,.94),INK,2)
	shape(scooter,Vector3(0,.82,-.59),Vector3(.55,.89,.26),"ff7140",0,Vector3(.16,0,0))
	shape(scooter,Vector3(0,1.23,-.52),Vector3(.89,.07,.07),METAL)
	shape(scooter,Vector3(0,1.13,-.73),Vector3(.34,.28,.13),"+fff6b8",2)
	shape(scooter,Vector3(0,1.24,-.56),Vector3(.32,.08,.23),INK)
	shadow(scooter,Vector3(0,.014,0),1.98,3.15)

func update_town():
	for i in extras.size():
		extras[i].visible=town.changes[i]
		for child in extras[i].get_children():
			if child is StaticBody3D: child.collision_layer=1 if extras[i].visible else 0
	district.position=-LOTS[town.home]
	for i in kiosks.size():
		var store=kiosks[i]
		var state=town.sites[i]
		store.base.visible=i!=town.home
		for c in store.base.get_children():
			if c is StaticBody3D:
				if not c.has_meta("layer"): c.set_meta("layer",c.collision_layer)
				c.collision_layer=c.get_meta("layer") if store.base.visible else 0
		store.label.text=("МЯТА   •   ФИЛИАЛ" if state.owned else "МАРКЕТ")+"   /   УРОВЕНЬ "+str(state.level)
		for j in 3: store.racks[j].visible=store.base.visible and j<state.level and state.stock>0
	shutter.visible=town.lost
	for c in shutter.get_children():
		if c is StaticBody3D: c.collision_layer=1 if town.lost else 0
	scooter.position=town.bike
	scooter.rotation.y=town.yaw

var extras=[]
func build_stalls():
	for j in 2:
		var x=10.4 if j==0 else -10.4
		gfx_root=group(self,Vector3(x,0,7.3))
		region=gfx_root
		extras.append(gfx_root)
		var c=["396451","b74f32"][j]
		wall(Vector3(0,.52,0),Vector3(3.64,1.04,1.8),c)
		block(Vector3(0,1.08,0),Vector3(3.8,.12,1.92),WOOD)
		for s in [-1,1]:
			block(Vector3(1.7*s,1.8,.72),Vector3(.09,1.67,.09),WOOD)
		for n in 10:
			block(Vector3(-1.89+.42*n,2.77,0),Vector3(.422,.16,2.34),c if n%2==0 else PAPER,0,Vector3(.14,0,0))
		signboard(Vector3(0,2.42,1.11),3.7,.45,["МЯТА   /   КОФЕ","СВЕЖАЯ ВЫПЕЧКА"][j],c,.24)
		for n in 7:
			var p=Vector3((n-3)*.42,1.25,.25)
			if j:
				block(p,Vector3(.34,.24,.43),"e6a558",2)
				block(p+Vector3.UP*.1,Vector3(.29,.06,.085),"f4d781",2)
			else:
				block(p,Vector3(.17,.22,.17),PAPER,1)
				block(p,Vector3(.176,.1,.176),c,1)
				block(p+Vector3.UP*.13,Vector3(.2,.04,.2),INK,1)
		end_zone()

func additional_scenery():
	begin_zone()
	for sx in [-1,1]:
		for z in [-56,-32,5,41]:
			var p=Vector3(sx*14,0,z)
			if z==5 or z==41: continue
			block(p,Vector3(11,.025,7),"81b968")
			for s in [-1,1]:
				for i in 5:
					var v=p+Vector3((i-2)*1.6,.33,2.65*s)
					block(v,Vector3(1.7,.72,.95),"49935e",2)
					for k in 3:
						block(v+Vector3(k*.34-.35,.31,.16*sin(k)),Vector3(.21,.25,.21),["ef9350","f6d772","f9929b"][k],2)
	for x in [-67,-32,-12,12,32,67]:
		for z in [-59,-26,20,62]:
			var p=Vector3(x,.41,z)
			block(p,Vector3(3.1,.14,.67),WOOD)
			block(p+Vector3(0,.42,-.33),Vector3(3.1,.53,.12),WOOD)
			for s in [-1,1]:
				block(p+Vector3(s*1.21,-.19,0),Vector3(.13,.5,.5),INK)
	for x in [-30,30]:
		for z in [-74,-26,19,49]:
			var p=Vector3(x,0,z)
			block(p+Vector3.UP*1.57,Vector3(.1,3.14,.11),METAL)
			signboard(p+Vector3.UP*2.88,3.91,.54,"СЕВЕР   /   БАНК",INK,.265)
			signboard(p+Vector3.UP*2.25,3.34,.46,"МЯТА   /   C",BRANDS[0],.246,true)
	end_zone()
