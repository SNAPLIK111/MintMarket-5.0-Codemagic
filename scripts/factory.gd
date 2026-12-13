extends Node3D
const PI2 = PI/2
const INK = "153a37"
const MINT = "51e2ac"
const LIME = "c9f276"
const PAPER = "fff8e6"
const METAL = "334145"
const WOOD = "oak"
const GOODS = ["Хлопья","Макароны","Мука","Рис","Сок манго","Морс","Вода","Лимонад","Молоко","Йогурт","Кефир","Сливки","Кофе","Чай","Печенье","Шоколад","Яблоки","Апельсины","Чипсы", "Сухарики", "Арахис", "Попкорн", "Сыр", "Масло", "Творог", "Сметана", "Тосты", "Хлебцы", "Вафли", "Пряники", "Пломбир", "Сорбет", "Вишня", "Эскимо","Рамен", "Лапша", "Нори", "Соус", "Рис с овощами", "Лазанья", "Пельмени", "Пицца", "Мыло", "Порошок", "Гель для посуды", "Салфетки", "Пудинг", "Мусс", "Чизкейк", "Желе"]
const COST = [65,38,44,55,72,61,19,32,49,26,47,63,149,92,74,89,13,16,49, 28, 39, 45, 120, 110, 65, 56, 48, 34, 41, 57, 138, 69, 117, 43,58, 72, 65, 84, 135, 169, 210, 189, 37, 156, 78, 43, 47, 63, 117, 41]
const RETAIL = [109,67,76,95,119,99,39,59,85,49,82,110,249,159,125,155,28,34,84, 52, 68, 77, 189, 175, 104, 89, 80, 61, 73, 92, 218, 115, 182, 76,99, 125, 109, 149, 215, 279, 339, 309, 65, 249, 129, 75, 79, 105, 185, 69]
const COLORS = ["ffbd31","123f7a","f5e4bd","3ba886","ff8640","a82553","7edadf","b3da3c","eff6f6","ffadc2","86bcec","fff4d7","49302e","147866","6c4ac3","cf4536","ee4331","ff9511","ed7224", "5c3496", "b73245", "fab922", "ffd347", "4592ab", "9af0d4", "f7f4e3", "f2a549", "8d4a36", "e26f82", "f6edce", "75c5fa", "aa1958", "f37876", "4f3f81","e54031", "fdc03e", "125654", "552833", "ff7935", "962d2b", "80cbd8", "217167", "ffadc2", "65cee4", "0079a0", "a7e8d0", "f9d174", "6d393f", "fc9480", "99419f"]
var materials = {}
var meshes = {}
var bold = FontVariation.new()
var regular = FontVariation.new()
var audio_pool = []
var channel = 0
var volume = 0.65
var gfx_root:Node3D
var batch = {}
var test_mode = false
var region:Node3D

func setup_assets():
	for face in [bold,regular]:
		face.base_font = preload("res://art/Manrope.ttf")
		face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):800 if face==bold else 600}
	for i in 8:
		var player = AudioStreamPlayer.new()
		add_child(player)
		audio_pool.append(player)

func sound(key, gain=0.0):
	if volume<=0.0 or test_mode: return
	var p = audio_pool[channel]
	channel = (channel+1)%audio_pool.size()
	p.stream = load("res://art/"+key+".wav")
	p.volume_db = linear_to_db(volume)-5+gain
	p.play()

func group(parent,pos=Vector3.ZERO,yaw=0.0):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	return n

func mat(c):
	if materials.has(c): return materials[c]
	var m = StandardMaterial3D.new()
	m.roughness = 0.75
	if c is int or c in ["oak","floor","shade","logo","asphalt","turf","pavers","brick","parquet"]: 
		m.albedo_texture = load("res://art/"+str(c)+".png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if str(c) == "floor": m.uv1_scale = Vector3(5,5,1)
		if str(c) in ["asphalt","turf","pavers","brick","parquet"]:
			m.uv1_triplanar=true
			m.uv1_world_triplanar=true
			m.uv1_scale=Vector3.ONE*(.31 if c!="asphalt" else .19)
			m.roughness=.91
			if c=="pavers": m.albedo_color=Color("bebebd")
			if c=="asphalt": m.albedo_color=Color("d8d8d8")
		if str(c)=="oak":
			m.roughness=.54
			m.uv1_scale=Vector3(1.7,1.7,1.)
		if str(c) in ["shade","logo"]:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif c.begins_with("+"):
		m.albedo_color = Color(c.substr(1))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else: m.albedo_color = Color(c)
	materials[c] = m
	return m

func shape(parent,pos,size,c,kind=0,rot=Vector3.ZERO):
	var key = str(kind)+"/"+str(c)
	if not meshes.has(key):
		var mesh
		match kind:
			0: mesh = BoxMesh.new()
			1,3:
				mesh = CylinderMesh.new()
				mesh.height = 1
				mesh.top_radius = .5 if kind==1 else .27
				mesh.bottom_radius = .5
				mesh.radial_segments = 16
				mesh.rings = 0
			2:
				mesh = SphereMesh.new()
				mesh.radial_segments = 12
				mesh.rings = 6
			4: mesh = QuadMesh.new()
		mesh.material = mat(c)
		meshes[key] = mesh
	var xf = Transform3D(Basis.from_euler(rot).scaled_local(size),pos)
	if parent == gfx_root and gfx_root!=null:
		if not batch.has(key): batch[key]=[]
		batch[key].append(xf)
		return
	var instance = MeshInstance3D.new()
	instance.mesh = meshes[key]
	parent.add_child(instance)
	instance.transform = xf
	if kind==4: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance

func bake():
	for key in batch:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[key]
		mm.instance_count = batch[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batch[key][i])
		var obj = MultiMeshInstance3D.new()
		obj.multimesh = mm
		gfx_root.add_child(obj)
		if key.begins_with("4/"): obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.clear()
	gfx_root=null

func block(p,s,c,kind=0,rot=Vector3.ZERO):
	shape(gfx_root,p,s,c,kind,rot)

func shadow(node,p,w,h):
	shape(node,p,Vector3(w,h,1),"shade",4,Vector3(-PI2,0,0))

func label3(parent,p,txt,h,c=PAPER,yaw=0.0):
	var l = Label3D.new()
	parent.add_child(l)
	l.position = p
	l.rotation.y = yaw
	l.text = txt
	l.font = bold
	l.outline_size = 0
	l.font_size = 84
	l.pixel_size = h/84
	l.modulate = Color(c)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.double_sided = false
	return l

func solid(p,s,action="",idx=-1,sensor=false):
	var b = StaticBody3D.new()
	(region if region else self).add_child(b)
	b.position=p
	var col = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = s
	col.shape = box
	b.add_child(col)
	b.collision_layer = 2 if sensor else 1
	b.set_meta("act",action)
	b.set_meta("idx",idx)
	return b

func product(n,pos,i,yaw=0.0):
	var a = group(n,pos,yaw)
	var c = COLORS[i]
	if i in [16,17]:
		shape(a,Vector3(0,.085,0),Vector3(.18,.17,.18),c,2)
		shape(a,Vector3(0,.171,0),Vector3(.014,.059,.014),"784a23",1,Vector3(0,0,.2))
		shape(a,Vector3(.027,.18,0),Vector3(.076,.021,.036),"469739",2,Vector3(0,0,.37))
	elif i in [6,7,9,10,25,31,37,44,46,47,49]:
		var h = .21 if i in [7,9,25,31,46,47,49] else .274
		shape(a,Vector3(0,h/2,0),Vector3(.158,h,.158),c,1)
		shape(a,Vector3(0,h*.5,.0805),Vector3(.104,h*.72,1),i,4)
		shape(a,Vector3(0,.012,0),Vector3(.15,.024,.15),PAPER,1)
		if i in [6,10,37,44]:
			shape(a,Vector3(0,h+.029,0),Vector3(.158,.06,.158),c,3)
			shape(a,Vector3(0,h+.075,0),Vector3(.083,.036,.083),INK,1)
		else: shape(a,Vector3(0,h+.005,0),Vector3(.164,.019,.164),PAPER,1)
	else:
		var carton = i in [4,5,8,11]
		var w = .162 if carton else (.21 if i not in [15,22,23,27] else .18)
		var h = .31 if carton else (.275 if i in [2,3,13,22,23,24,28,30,38,39,41,42,45,48] else .35)
		var z = .17 if carton else (.065 if i==15 else .132)
		shape(a,Vector3(0,h/2,0),Vector3(w,h,z),c)
		shape(a,Vector3(0,h/2,z/2+.001),Vector3(w,h,1),i,4)
		if carton:
			shape(a,Vector3(-.028,h+.015,0),Vector3(.075,.03,.075),PAPER,1)
		elif i in [2,3,12,15]:
			shape(a,Vector3(0,h,0),Vector3(w+.012,.023,z*.64),c)
	return a

func plant(p,k=1.0):
	var n=group(gfx_root,p)
	n.scale=Vector3.ONE*k
	shape(n,Vector3(0,.24,0),Vector3(.49,.48,.49),"bf6743",3,Vector3(PI,0,0))
	shape(n,Vector3(0,.45,0),Vector3(.53,.095,.53),"e08a5b",1)
	shape(n,Vector3(0,.5,0),Vector3(.47,.02,.47),"462d20",1)
	for j in 13:
		var a=j*2.39
		var h=.64+.29*cos(j*4)
		shape(n,Vector3(.18*sin(a),.49+h*.42,.18*cos(a)),Vector3(.21,h,.108),["318453","5eae50","266d4f"][j%3],2,Vector3(.38+j*.041,a,0))
	shadow(n,Vector3(0,.009,0),1.25,1.25)

