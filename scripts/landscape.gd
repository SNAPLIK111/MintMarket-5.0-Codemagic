extends "res://scripts/district.gd"

const HOME=Vector3(0,0,72)
const HQ=Vector3(-49,0,-58)
const FLAT=Vector3(0,12,72)
var motor:AudioStreamPlayer
var outside_audio:AudioStreamPlayer
var inside_audio:AudioStreamPlayer
var sky_mat:ProceduralSkyMaterial
var house_door:Node3D
var office_portal:Node3D
var desk_display:Node3D
var lift_cage:Node3D
var lobby_people=[]

var rolling=[]
var night_lamps=[]
var glow_clock=0.
var road_time=0.
var office_side=1

func terrain():
	sky_mat=ProceduralSkyMaterial.new()
	sky_mat.sky_curve=.235
	sky_mat.sun_angle_max=8.
	sky_mat.ground_horizon_color=Color("dfdaca")
	sky_mat.ground_bottom_color=Color("82929e")
	sky.sky=Sky.new()
	sky.sky.sky_material=sky_mat
	sky.background_mode=Environment.BG_SKY
	sky.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	sun.directional_shadow_max_distance=65
	sun.shadow_bias=.046
	sun.shadow_normal_bias=.87
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sky.adjustment_saturation=1.065
	sky.adjustment_contrast=1.022
	sky.adjustment_brightness=.914
	sky.fog_density=.00215
	sky.fog_sky_affect=.07
	setup_lights()
	for band in 2:
		var noise=FastNoiseLite.new()
		noise.seed=338+band
		noise.frequency=.021
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev=[]
		for j in 35:
			var row=[]
			for i in 321:
				var a=i*TAU/320.
				var r=172.+j*3.2+band*97.
				var p=Vector3(sin(a),0,cos(a))*r
				var rough=noise.get_noise_2d(p.x,p.z)
				var h=sin(j/34.*PI)*(47.+band*54.+27*sin(a*8.+band)+20*cos(a*13.)+rough*47.)-6.
				p.y=h
				row.append(p)
				if i and j:
					for point in [prev[i-1],prev[i],row[i],prev[i-1],row[i],row[i-1]]:
						var c=Color("304d3c").lerp(Color("8795a5"),clampf(point.y/67.,0,1))
						if point.y>72.+sin(point.x*.14)*5.: c=Color("dfebef")
						st.set_color(c)
						st.add_vertex(point)
			prev=row
		st.generate_normals()
		var mesh=MeshInstance3D.new()
		mesh.mesh=st.commit()
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.material_override=m
		district.add_child(mesh)
	begin_zone()
	for sx in [-1,1]:
		for i in range(-150,151,5):
			for p in [Vector3(i,0,sx*124),Vector3(sx*154,0,i*.8)]:
				var k=3.+sin(i*32.1)*1.6
				block(p+Vector3.UP*2,Vector3(.32,4,.32),"734c31",1)
				for u in 3:
					block(p+Vector3.UP*(k*.63+u*1.52),Vector3(k+.6-u*.55,k*1.35,k+.6-u*.55),["27584c","387259","458560"][u],3)
	for x in [-139,-91,-67,-39,-9,10,40,67,91,139]:
		for z in [-107,107]:
			var h=16+abs(x*7+z)%33
			block(Vector3(x,h*.5,z),Vector3(14,h,11),"c4bcb2")
			for y in range(2,h,3):
				block(Vector3(x,y,z),Vector3(14.1,1.52,11.1),"45647b")
	for z in [-68,-20,13,55,91]:
		for x in range(-145,146,3):
			if near_cross(x): continue
			for side in [-1,1]:
				block(Vector3(x,.041,z+3.89*side),Vector3(2.99,.117,.23),"aaa9a1")
				block(Vector3(x,-.002,z+3.48*side),Vector3(3,.011,.094),"f5ede1")
	for x in [-102,-77,-24,24,77,102]:
		for z in range(-115,116,3):
			if near_street(z): continue
			for side in [-1,1]:
				block(Vector3(x+3.87*side,.041,z),Vector3(.23,.117,2.99),"a3a39d")
				block(Vector3(x+3.48*side,-.002,z),Vector3(.12,.011,3),"f5ede1")
	for x in [-131,-112,112,131]:
		for z in [-83,71,-9]:
			tree_at(x,z)
	for z in [-68,-20,13,55,91]:
		for x in [-77,-24,24,77]:
			for side in [-1,1]:
				var p=Vector3(x+5*side,0,z+4.6*side)
				block(p+Vector3.UP*1.83,Vector3(.107,3.66,.107),INK,1)
				block(p+Vector3.UP*3.36,Vector3(.47,1.21,.41),METAL)
				for k in 3:
					block(p+Vector3(0,3.77-.399*k,.205*side),Vector3(.29,.29,.12),["+ff5843","bf873b","+36daa1" if side==1 else "385456"][k],2)
	end_zone()

func near_street(z):
	for v in [-68,-20,13,55,91]:
		if absf(z-v)<5.6: return true
	return false

func near_cross(x):
	for v in [-102,-77,-24,24,77,102]:
		if absf(x-v)<5.6: return true
	return false

func flowerbox(p,length=3.):
	block(p+Vector3.UP*.26,Vector3(length,.53,.73),"87543e")
	block(p+Vector3.UP*.51,Vector3(length+.06,.087,.79),"d19b71")
	block(p+Vector3.UP*.56,Vector3(length-.09,.02,.66),"40241a")
	for i in int(length*7):
		var center=p+Vector3(.12-length*.5+i*.14,.65+.13*sin(i*2.39),cos(i*9.5)*.24)
		block(center,Vector3(.21,.41,.19),"327146",2,Vector3(.46*sin(i),0,.41*cos(i)))
		for j in 5:
			block(center+Vector3(.054*sin(j*TAU/5.),.21+.014*cos(j),.052*cos(j*TAU/5.)),Vector3(.088,.082,.102),["f36c84","ffc775","fff2ed","ae5fbc"][i%4],2)
		block(center+Vector3(0,.248,0),Vector3(.071,.064,.071),"ffd96a",2)

func boulevard():
	begin_zone(TOWER)
	for s in [-1,1]:
		flowerbox(Vector3(4.5*s,0,8.2),4.)
		flowerbox(Vector3(5.35*s,33,1.76),3.)
		flowerbox(Vector3(5.07*s,0,-3.85),3.)
		tree_at(9.8*s,10)
		block(Vector3(2.65*s,2.21,8.92),Vector3(.25,4.42,.25),"b69161",1)
		for j in 12:
			block(Vector3((6.95-j*.396)*s,2.23,7.23),Vector3(.077,4.46,.17),"b8935d")
		for n in 7:
			block(Vector3(7.5*s,2.33,-5.7+n*1.6),Vector3(.29,4.64,.18),"ad9164")
		block(Vector3(2*s,1.48,7.12),Vector3(.07,2.92,.1),"+ffdb86")
		for y in range(6,37,3):
			block(Vector3(7.9*s,y,0),Vector3(.29,2.6,13.8),"426479")
			for j in 6: block(Vector3(8.13*s,y,-6+j*2.25),Vector3(.14,2.7,.1),"9cbccc")
	block(Vector3(0,4.54,8.1),Vector3(15.7,.29,3.04),INK)
	block(Vector3(0,4.41,9.63),Vector3(15.7,.076,.044),"+ffe796")
	for j in 7: block(Vector3(-6+j*2,4.37,8.51),Vector3(.23,.06,.23),"+ffeab2",1)
	signboard(Vector3(0,4.02,9.61),10.32,.9,"С Е В Е Р    /    12 ЭТАЖЕЙ",INK,.39)
	for s in [-1,1]:
		block(Vector3(1.52*s,1.76,7.05),Vector3(.185,3.41,.4),"b99467")
	end_zone()
	lift_cage=group(camera)
	for s in [-1,1]:
		shape(lift_cage,Vector3(.89*s,0,-.84),Vector3(.088,3,.12),METAL)
		shape(lift_cage,Vector3(.827*s,0,-.87),Vector3(.023,3,.03),"+fff4cc")
	shape(lift_cage,Vector3(0,-.51,-.82),Vector3(3,.063,.078),"b89062")
	lift_cage.hide()

func coachwork(n,outline,width,paint):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c=mat(paint)
	c.metallic=.23
	c.roughness=.24
	c.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in outline.size():
		var a=outline[i]
		var b=outline[(i+1)%outline.size()]
		var mid=Vector3(outline[0].x,outline[0].y,width)
		var v=Vector3(a.x,a.y,width)
		var w=Vector3(b.x,b.y,width)
		var d=Vector3(0,0,2*width)
		for p in [v,w,w-d,v,w-d,v-d,mid,w,v,mid-d,v-d,w-d]:
			st.add_vertex(p)
	st.generate_normals()
	var obj=MeshInstance3D.new()
	obj.mesh=st.commit()
	obj.material_override=c
	n.add_child(obj)

func vehicle(paint):
	var n=group(district)
	coachwork(n,[Vector2(-2,.33),Vector2(-2.04,.68),Vector2(-1.88,.914),Vector2(-1.41,.984),Vector2(1.21,.96),Vector2(1.97,.772),Vector2(2.095,.57),Vector2(2,.31)],.849,paint)
	coachwork(n,[Vector2(-1.44,.935),Vector2(-.986,1.438),Vector2(-.651,1.538),Vector2(.42,1.516),Vector2(1.17,.94)],.724,"203e54")
	shape(n,Vector3(-.273,1.539,0),Vector3(1.47,.07,1.49),paint)
	shape(n,Vector3(0,.32,0),Vector3(3.82,.15,1.57),"24292d")
	shape(n,Vector3(2.046,.552,0),Vector3(.072,.245,1.47),INK)
	shape(n,Vector3(2.091,.504,0),Vector3(.02,.102,.41),PAPER)
	for s in [-1,1]:
		shape(n,Vector3(1.996,.725,s*.586),Vector3(.099,.125,.441),"+fff5c9")
		shape(n,Vector3(-2.026,.701,s*.53),Vector3(.055,.149,.5),"+ef3c29")
		shape(n,Vector3(.72,1.06,s*.91),Vector3(.25,.135,.205),paint,2)
		shape(n,Vector3(-.153,1.238,s*.735),Vector3(.097,.535,.053),METAL)
		shape(n,Vector3(-.16,.981,s*.739),Vector3(2.49,.045,.06),"afbdc1")
		for k in [-1,1]:
			shape(n,Vector3(.46*k-.385,.839,s*.853),Vector3(.21,.044,.036),METAL)
			shape(n,Vector3(1.277*k,.38,s*.819),Vector3(.868,.173,.868),"161b21",1,Vector3(PI2,0,0))
			var hub=group(n,Vector3(1.277*k,.384,s*.921))
			shape(hub,Vector3.ZERO,Vector3(.745,.16,.745),"191c21",1,Vector3(PI2,0,0))
			shape(hub,Vector3(0,0,s*.081),Vector3(.518,.031,.518),"aebac7",1,Vector3(PI2,0,0))
			shape(hub,Vector3(0,0,s*.101),Vector3(.441,.014,.441),"354451",1,Vector3(PI2,0,0))
			for j in 3: shape(hub,Vector3(0,0,s*.119),Vector3(.478,.06,.034),"bdc6cb",0,Vector3(0,0,j*PI/3.))
			shape(hub,Vector3(0,0,s*.129),Vector3(.132,.065,.132),METAL,1,Vector3(PI2,0,0))
			hub.add_to_group("wheel")
	shadow(n,Vector3(0,.022,0),6.2,3.71)
	return n

func city_cars():
	for i in 20:
		var vehicle_node=vehicle(["bd3f39","227c98","dccbb7","9ba9b9","e79a3d"][i%5])
		var direction=1 if i%2 else -1
		vehicle_node.position=Vector3(-12+i*13.47-132*int(i/10),0,[-68,-20,13,55,91][int(i/2)%5]+1.64*direction)
		if i%10==5: vehicle_node.position.x=2.
		if i>=10: vehicle_node.position.x-=150.
		if direction<0: vehicle_node.rotation.y=PI
		rolling.append([vehicle_node,direction,6.8+float((i%10)%3)])
	for side in [-1,1]:
		shape(scooter,Vector3(side*.255,1.39,-.56),Vector3(.023,.32,.022),METAL,1)
		shape(scooter,Vector3(side*.255,1.55,-.56),Vector3(.193,.124,.076),INK,2)
		shape(scooter,Vector3(side*.255,1.55,-.53),Vector3(.167,.112,.025),"90b2c7",2)
		for z in [-.63,.63]:
			shape(scooter,Vector3(.109*side,.32,z),Vector3(.125,.057,.125),"435265",1,Vector3(0,0,PI2))
			shape(scooter,Vector3(.12*side,.52,z),Vector3(.044,.445,.05),METAL)
	shape(scooter,Vector3(0,.67,.91),Vector3(.27,.118,.05),"+ff4c3a")

func traffic_step(dt):
	glow_clock-=dt
	if glow_clock<=0:
		glow_clock=.22
		update_lights()
	for entry in rolling:
		var n=entry[0]
		n.position.x=wrapf(n.position.x+entry[1]*entry[2]*dt,-150,150)
		n.visible=n.global_position.distance_squared_to(body.position)<3600
		if n.visible:
			for hub in n.get_children():
				if hub.is_in_group("wheel"): hub.rotate_z(-entry[2]*dt/.373)

func office_entrance():
	office_portal=group(self,ROOM)
	region=office_portal
	gfx_root=office_portal
	wall(Vector3(-4.5,1.8,0),Vector3(.16,3.7,8),INK)
	for s in [-1,1]:
		wall(Vector3(4.5,1.8,s*2.55),Vector3(.16,3.7,2.9),WOOD)
		block(Vector3(4.56,1.45,s*1.1),Vector3(.24,2.93,.155),INK)
		block(Vector3(4.708,1.45,s*1.1),Vector3(.066,2.9,.05),"+ffeba4")
		flowerbox(Vector3(5.4,0,s*2.32),1.46)
	block(Vector3(4.75,3.22,0),Vector3(.32,.68,3.88),INK)
	label3(gfx_root,Vector3(4.935,3.22,0),"КАБИНЕТ  •  МЯТА",.249,LIME,PI2)
	block(Vector3(5.7,3.78,0),Vector3(2.74,.19,4.49),WOOD)
	block(Vector3(5.21,.025,0),Vector3(2.26,.04,2),INK)
	end_zone()
	gfx_root=group(self,ROOM)
	region=gfx_root
	block(Vector3(0,.01,0),Vector3(8.99,.019,7.99),"parquet")
	block(Vector3(.23,.034,-.2),Vector3(4.72,.026,4.86),"3c6268")
	for s in [-1,1]:
		block(Vector3(.23+2.21*s,.056,-.2),Vector3(.037,.01,4.82),"d7bf8e")
	block(Vector3(.24,1.12,-.97),Vector3(.49,.04,.33),METAL)
	block(Vector3(.24,1.39,-.91),Vector3(.14,.49,.078),METAL)
	block(Vector3(.24,1.62,-.91),Vector3(1.03,.638,.068),"142033")
	block(Vector3(.24,1.633,-.951),Vector3(.989,.576,.018),"+265478")
	label3(gfx_root,Vector3(.24,1.67,-.97),"МЯТА   /   5.0",.091,LIME,PI)
	label3(gfx_root,Vector3(.24,1.49,-.97),"[ E ]    Рабочий стол",.049,PAPER,PI)
	block(Vector3(.24,1.124,-1.27),Vector3(.565,.029,.185),INK)
	for j in 14:
		for k in 4: block(Vector3(-.016+j*.039,1.148,-1.33+k*.041),Vector3(.032,.009,.031),"879499")
	for j in 5: block(Vector3(-.68,1.119+j*.008,-1.16),Vector3(.354,.008,.48),PAPER,0,Vector3(0,.075*j,0))
	block(Vector3(-.48,1.23,-1.26),Vector3(.019,.019,.29),INK)
	furnish_couch(Vector3(-2.81,0,2.95))
	end_zone()

func furnish_couch(pos):
	wall(pos+Vector3.UP*.306,Vector3(2.78,.53,1.07),"365061","rest")
	block(pos+Vector3(0,.78,.49),Vector3(2.79,1.01,.26),"264658")
	for i in [-1,0,1]:
		block(pos+Vector3(.83*i,.59,-.017),Vector3(.796,.19,.89),"5b8092")
		block(pos+Vector3(.83*i,.952,.32),Vector3(.796,.638,.19),"507786",0,Vector3(.14,0,0))
	for side in [-1,1]:
		block(pos+Vector3(1.33*side,.604,0),Vector3(.235,.52,1.1),"456976")
		block(pos+Vector3(.96*side,.85,-.017),Vector3(.51,.43,.269),"dda459",0,Vector3(.19,0,.24*side))

func apartment():
	begin_zone(HOME)
	hall(14,11,"ДОМ   /   НАБЕРЕЖНАЯ","456070")
	counter(Vector3(-3.77,0,-1.05),"reception_home",0,"ДОМ   /   5 ЭТАЖ","5c7481")
	greeter(Vector3(-3.77,0,-2.16),16)
	wall(Vector3(0,7.98,0),Vector3(14,7.8,11),"brick")
	for s in [-1,1]:
		for y in [5.4,8.52,10.38,13.63]:
			for j in 5:
				block(Vector3((j-2)*2.71,y,5.61*s),Vector3(1.93,1.58,.2),"28495d")
				block(Vector3((j-2)*2.71,y,5.73*s),Vector3(.076,1.58,.04),PAPER)
			block(Vector3(0,y-.81,5.68*s),Vector3(14.03,.138,.52),PAPER)
	for y in [0.,12.]:
		wall(Vector3(0,y+1.5,-4.76),Vector3(2.73,3.,.27),METAL,"home_lift")
		signboard(Vector3(0,y+1.64,-4.61),2.71,.46,"ЛИФТ   /   "+("5 ↑" if y==0 else "1 ↓"),INK,.232)
		block(Vector3(0,y+.61,-4.6),Vector3(.033,1.24,.019),PAPER)
	for s in [-1,1]:
		wall(Vector3(s*7,13.92,0),Vector3(.2,4,11),"d4b992")
		wall(Vector3(0,13.92,s*5.49),Vector3(14,4,.13),"ece2cf")
		block(Vector3(s*3,15.718,0),Vector3(1.5,.1,2.4),"+ffe0a6")
	wall(Vector3(0,11.91,0),Vector3(14,.18,11),"parquet")
	block(Vector3(0,15.89,0),Vector3(14,.186,11),PAPER)
	wall(Vector3(1.68,13.82,2.24),Vector3(.17,3.63,6.42),"b98b64")
	signboard(Vector3(4.19,14.53,-5.27),3.7,.64,"СПАЛЬНЯ",INK,.217)
	wall(Vector3(4.52,12.33,3.56),Vector3(3.12,.66,3.67),WOOD,"bed")
	block(Vector3(4.52,12.83,5.15),Vector3(3.35,1.68,.22),"454f73")
	block(Vector3(4.52,12.71,3.54),Vector3(3.11,.26,3.39),PAPER)
	for s in [-1,1]:
		block(Vector3(4.52+s*.71,12.95,4.609),Vector3(1.27,.25,.787),"fff3de",2)
	block(Vector3(4.52,12.88,2.917),Vector3(3.16,.22,2.35),"26817a")
	block(Vector3(4.52,13.01,3.86),Vector3(3.16,.13,.43),"90d6bb")
	solid(Vector3(4.52,12.93,3.66),Vector3(3.21,1.13,3.56),"bed",-1,true)
	label3(gfx_root,Vector3(4.52,13.52,4.95),"[ E ]    Спать",.195,PAPER,PI)
	for j in 4:
		var x=-5.97+j*1.14
		wall(Vector3(x,12.534,-4.79),Vector3(1.11,1.07,1.25),INK,"kitchen")
		block(Vector3(x,12.807,-4.113),Vector3(.37,.037,.06),"d8b274")
		block(Vector3(x,14.16,-5.09),Vector3(1.112,.86,.63),WOOD)
		block(Vector3(x,13.705,-4.91),Vector3(1.074,.039,.488),"+ffde94")
	block(Vector3(-4.25,13.099,-4.78),Vector3(4.59,.102,1.38),PAPER)
	for j in 4: block(Vector3(-5.96+.49*(j%2),13.182,-4.95+.49*int(j/2)),Vector3(.408,.063,.409),METAL,1)
	block(Vector3(-3.79,13.176,-4.86),Vector3(.786,.089,.656),"94afba")
	wall(Vector3(-6.19,13.11,-2.43),Vector3(1.26,2.22,1.17),"c9d4db","kitchen")
	block(Vector3(-6.19,13.18,-1.836),Vector3(1.26,.045,.03),METAL)
	furnish_couch(Vector3(-3.85,12.,4.39))
	plant(Vector3(-5.99,12,4),1.68)
	plant(Vector3(2.45,12,4.67),1.36)
	block(Vector3(-3.8,12.025,2.21),Vector3(4.67,.04,3.04),"c58151")
	wall(Vector3(-3.84,12.38,1.926),Vector3(1.81,.69,.897),WOOD)
	for j in 3: product(gfx_root,Vector3(-3.51-.28*j,12.736,1.928),[12,16,14][j])
	signboard(Vector3(-3.7,14.87,-5.15),4.6,.41,"К У Х Н Я",INK,.19)
	flowerbox(Vector3(4.57,0,6.55),3.49)
	end_zone()

func headquarters():
	begin_zone(HQ)
	hall(15,10,"МЯТА    /    ОФИС КОМПАНИИ","174743",4.55)
	for s in [-1,1]:
		flowerbox(Vector3(4.48*s,0,6.27),3.)
		plant(Vector3(5.68*s,0,-3.96),1.62)
		for j in 2:
			var p=Vector3(s*4.86,0,2.19-j*3.4)
			counter(p,"company",0,"ОТДЕЛ ПРОДАЖ",INK,2.75)
			lobby_people.append(greeter(p+Vector3(0,0,-1.),j+int(s)+16))
	counter(Vector3(0,0,-2.4),"company",0,"ДИРЕКТОР   /   Е",INK,4)
	signboard(Vector3(0,2.71,-4.76),8,.88,"МЯТА     /     ЦЕНТРАЛЬНЫЙ ОФИС",INK,.304)
	block(Vector3(0,.52,-3.71),Vector3(.9,.15,.94),"553f35")
	block(Vector3(0,.906,-4.12),Vector3(.91,1.42,.19),"553f35")
	for j in 3:
		block(Vector3(0,5.61+j*2.7,0),Vector3(14.92,2.73,9.98),"294a59")
		for col in range(-4,5): block(Vector3(col*1.79,5.6+j*2.7,5.05),Vector3(1.65,2.45,.09),"446879" if (col+j)%3 else "+f5cd86")
		block(Vector3(0,6.95+j*2.7,0),Vector3(15.27,.13,10.36),PAPER)
	end_zone()

func loop_player(track):
	var s=AudioStreamPlayer.new()
	add_child(s)
	s.stream=load("res://art/"+track+".wav")
	s.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	s.stream.loop_end=s.stream.get_length()*s.stream.mix_rate
	s.volume_db=-80
	if not test_mode and DisplayServer.get_name()!="headless": s.play()
	return s

func mix_city():
	var p=body.position
	var world=p-district.position
	var street=p.y<3 and not (absf(p.x)<16.41 and absf(p.z)<5.57)
	for b in [TOWER,BANK,HQ,HOME,ROOM-district.position]+LOTS:
		if absf(world.x-b.x)<7.5 and absf(world.z-b.z)<5.57: street=false
	var gain=linear_to_db(maxf(volume,.0001))-(9 if menu!="" else 0)
	outside_audio.volume_db=gain-(16 if street else 39)
	inside_audio.volume_db=gain-(43 if street else 25)
	motor.volume_db=gain-(16 if riding else 90)
	motor.pitch_scale=.73+.073*absf(ride_speed)

func refresh_facade():
	var offset=town.get("door",0.)
	Plan.set_entry(offset)
	if house_door:
		remove_child(house_door)
		house_door.queue_free()
	gfx_root=group(self)
	region=gfx_root
	house_door=gfx_root
	var label_x=offset+(-1.83 if offset>=0 else 1.83)
	for s in [-1,1]:
		var start=offset+s*1.05
		var length=absf(s*6.-start)
		var center=(s*6.+start)*.5
		solid(Vector3(center,2.1,5.55),Vector3(length,4.26,.14))
		block(Vector3(center,.147,5.53),Vector3(length,.29,.16),INK)
		block(Vector3(center,1.67,5.53),Vector3(length,2.73,.024),"94edd927")
		block(Vector3(center,.964,5.53),Vector3(length,.05,.106),MINT)
		var count=ceili(length/1.82)
		for j in count+1:
			block(Vector3(start+s*length*j/count,1.8,5.53),Vector3(.108,3.54,.162),INK)
		block(Vector3(start,1.39,5.76),Vector3(.088,2.78,.061),"+fff5c9")
	block(Vector3(offset,2.72,5.71),Vector3(2.42,.37,.31),INK)
	label3(gfx_root,Vector3(offset,2.7,5.88),"ВХОД   /   МЯТА",.192,LIME)
	block(Vector3(offset,.01,4.93),Vector3(2.3,.02,1.03),"2c665d")
	for i in 12: block(Vector3(offset,.023,4.5+.077*i),Vector3(2.2,.007,.033),"38766b")
	block(Vector3(label_x,1.74,5.34),Vector3(1.27,.44,.085),INK)
	door_sign=label3(gfx_root,Vector3(label_x,1.74,5.29),"ОТКРЫТО" if opened else "ЗАКРЫТО",.18,LIME,PI)
	label3(gfx_root,Vector3(label_x,1.74,5.41),"[ O ]   СМЕНА",.142,LIME)
	solid(Vector3(label_x,1.74,5.32),Vector3(1.3,.5,.18),"open")
	end_zone()
	office_side=town.get("side",1)
	office_portal.rotation.y=0 if office_side==1 else PI
	doors[0].position.x=offset-.52-door_gap
	doors[1].position.x=offset+.52+door_gap



func setup_lights():
	for source in [Vector3(-2.44,3.54,.9),Vector3(2.44,3.54,-1.7),Vector3(0,3,-10)]:
		var light=OmniLight3D.new()
		add_child(light)
		light.position=source
		light.light_color=Color("fff1d2")
		light.omni_range=5.1
		light.light_energy=.51
		light.distance_fade_enabled=true
		light.distance_fade_begin=12
		light.distance_fade_length=6
	for p in [HOME+Vector3(0,3,5),FLAT+Vector3(0,3,0),TOWER+Vector3(0,4,8.4),HQ+Vector3(0,3,4),BANK+Vector3(0,3,5)]+LOTS:
		city_lights.append(p+Vector3(0,2.88,6.35) if p in LOTS else p)
	for i in 4:
		var lamp=OmniLight3D.new()
		district.add_child(lamp)
		lamp.light_color=Color("ffcc88")
		lamp.omni_range=9.6
		lamp.omni_attenuation=1.36
		lamp.hide()
		night_lamps.append(lamp)

func update_lights():
	var light_amount=clampf((clock_time-166.)/69.,0.,1.)
	var p=body.position-district.position
	var shortlist=[]
	if light_amount>0 and graphics>0:
		for point in city_lights:
			if p.distance_squared_to(point)<24*24: shortlist.append(point)
		shortlist.sort_custom(func(a,b):return p.distance_squared_to(a)<p.distance_squared_to(b))
	for i in night_lamps.size():
		var lamp=night_lamps[i]
		lamp.visible=i<shortlist.size()
		if lamp.visible:
			lamp.position=shortlist[i]
			lamp.light_energy=light_amount*2.2*clampf((24.-p.distance_to(lamp.position))/8.,0.,1.)
