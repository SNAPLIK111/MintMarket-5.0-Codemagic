extends RefCounted
# Poses use X/Z in metres and Y in quarter turns. The 2D plan looks down on the shop.
const SCALE=4.0
static var ENTRANCE=Vector3(0,0,4.54)
static var DOOR_MAT=Rect2(-1.12,3.98,2.24,1.52)
static func set_entry(x):
	ENTRANCE=Vector3(x,0,4.54)
	DOOR_MAT=Rect2(x-1.12,3.98,2.24,1.52)

const NAMES=["Бакалея","Напитки","Молочное","К чаю","Снеки","Ферма","Выпечка","Заморозка",
	"Яблоки","Апельсины","Касса 01","Касса 02","Касса 03","Компьютер","Азия","Обеды","Для дома","Десерты"]
var poses={}
var walls=Rect2()
var fixed=[]
var grid=AStarGrid2D.new()
var places={}
var line_spots={}
var fault=""

static func is_rack(id): return id<8 or id>=14

static func size_for(id):
	if is_rack(id): return Vector2(2.55,.97)
	if id<10: return Vector2(2.12,1.59)
	return Vector2(2.36 if id==13 else 3.06,1.19)

static func bounds(id,pose):
	var size=size_for(id)
	if int(pose.y)%2: size=Vector2(size.y,size.x)
	return Rect2(Vector2(pose.x,pose.z)-size*.5,size)

static func facing(id,pose):
	var dir=Vector2.DOWN if is_rack(id) else Vector2.UP
	return dir.rotated(-pose.y*PI*.5).round()

static func at(pose,offset=Vector3.ZERO):
	return Vector3(pose.x,0,pose.z)+offset.rotated(Vector3.UP,pose.y*PI*.5)

func setup_limits(equipment):
	var left=-6.-5.2*(int(equipment[5])+int(equipment[11]))
	var right=6.+5.2*(int(equipment[0])+int(equipment[10]))
	walls=Rect2(left,-5.5,right-left,10.7)
	fixed=[Rect2(left+.12,.39,.79,1.62)]
	for edge in [left+.62,right-.62]:
		for z in [-3.6,4.76]:
			fixed.append(Rect2(edge-.33,z-.33,.66,.66))

func overlap(id,pose,layout):
	var rect=bounds(id,pose)
	if not walls.encloses(rect): return "За стеной магазина"
	if rect.intersects(DOOR_MAT): return "Оставьте вход свободным"
	for area in fixed:
		if rect.intersects(area): return "Здесь стоит растение или инвентарь"
	for other in layout:
		if other!=id and rect.intersects(bounds(other,layout[other])):
			return "Мешает предмет «"+NAMES[other]+"»"
	return ""

func cell(point):
	return Vector2i(roundi(point.x*SCALE),roundi(point.z*SCALE))

func world(id):
	return Vector3(id.x/SCALE,0,id.y/SCALE)

func obstruct(rect,margin):
	var box=rect.grow(margin)
	var lo=Vector2i((box.position*SCALE).ceil())
	var hi=Vector2i((box.end*SCALE).floor())
	var section=Rect2i(lo,hi-lo+Vector2i.ONE).intersection(grid.region)
	if section.has_area(): grid.fill_solid_region(section,true)

func is_free(id):
	return grid.is_in_boundsv(id) and not grid.is_point_solid(id)

func build(layout,equipment,with_lines=true):
	poses=layout.duplicate()
	setup_limits(equipment)
	places.clear()
	line_spots.clear()
	fault=""
	var lo=Vector2i(((walls.position+Vector2(.37,.37))*SCALE).ceil())
	var hi=Vector2i(((walls.end-Vector2(.37,.37))*SCALE).floor())
	grid.region=Rect2i(lo,hi-lo+Vector2i.ONE)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for obstacle in fixed: obstruct(obstacle,.28)
	for i in poses:
		fault=overlap(i,poses[i],poses)
		if fault!="": return false
		obstruct(bounds(i,poses[i]),.30)
	for i in poses:
		if i<10 or i>12: continue
		var staff=at(poses[i],Vector3(0,0,1.05))
		var camera=at(poses[i],Vector3(-.24,0,1.32))
		if not is_free(cell(staff)) or not is_free(cell(camera)):
			fault="Мало места за кассой "+str(i-9)
			return false
		obstruct(Rect2(staff.x-.44,staff.z-.44,.88,.88),0)
	var entry=cell(ENTRANCE)
	if not is_free(entry):
		fault="Нужен проход ко входу"
		return false
	for i in poses:
		var pose=poses[i]
		var depth=size_for(i).y*.5
		var point=Vector2(pose.x,pose.z)+facing(i,pose)*(depth+.69)
		var target=cell(Vector3(point.x,0,point.y))
		if not accessible(entry,target):
			fault="Нет прохода к «"+NAMES[i]+"»"
			return false
		places[i]=world(target)
		if i>=10 and i<=12:
			for j in range(10,i):
				if places.has(j) and places[j].distance_to(places[i])<.7:
					fault="Покупателям тесно между кассами"
					return false
	if not accessible(entry,cell(Vector3(walls.position.x+1.5,0,1.5))):
		fault="Нет доступа к урне"
		return false
	if with_lines:
		var taken=[]
		for i in range(10,13):
			if places.has(i): taken.append(places[i])
		for i in range(10,13):
			if not places.has(i): continue
			var spots=queue_cells(cell(places[i]),poses[i],taken)
			line_spots[i-10]=spots
			taken.append_array(spots.slice(1,6))
	return true

func accessible(start,end):
	return is_free(end) and not grid.get_id_path(start,end).is_empty()

func queue_cells(first,pose,taken):
	var result=[world(first)]
	var direction=Vector2i(facing(10,pose))
	var side=Vector2i(-direction.y,direction.x)
	if pose.x<0: side=-side
	var pending=[first]
	var seen={first:true}
	# Extend a single line first. Try the other branches if the aisle ends.
	while not pending.is_empty() and result.size()<16:
		var current=pending.back()
		var found=false
		for step in [direction,side,-side,-direction]:
			var dest=current+step*3
			if seen.has(dest): continue
			if not (is_free(current+step) and is_free(current+step*2) and is_free(dest)): continue
			seen[dest]=true
			var pos=world(dest)
			if DOOR_MAT.has_point(Vector2(pos.x,pos.z)): continue
			if taken.any(func(p): return p.distance_to(pos)<.68): continue
			pending.append(dest)
			result.append(pos)
			found=true
			break
		if not found: pending.pop_back()
	return result

func nearest(point):
	var id=cell(point)
	if is_free(id): return id
	var best=cell(ENTRANCE)
	var distance=INF
	for x in range(grid.region.position.x,grid.region.end.x):
		for z in range(grid.region.position.y,grid.region.end.y):
			var candidate=Vector2i(x,z)
			var d=id.distance_squared_to(candidate)
			if d<distance and is_free(candidate):
				distance=d
				best=candidate
	return best

func path(start:Vector3,end:Vector3):
	var first=nearest(start)
	var last=nearest(end)
	var cells=grid.get_id_path(first,last)
	var result=[]
	if cells.is_empty(): return result
	# Keep the corners, not hundreds of individual waypoints.
	if not is_free(cell(start)): result.append(world(first))
	for i in range(1,cells.size()-1):
		if cells[i]-cells[i-1]!=cells[i+1]-cells[i]: result.append(world(cells[i]))
	result.append(world(last))
	return result

func to_door(start):
	var route=[]
	if start.z<5.4: route=path(start,ENTRANCE)
	if start.z<5.99: route.append(Vector3(ENTRANCE.x+.24,0,6.17))
	return route

func exit_path(start):
	var route=to_door(start)
	route.append_array([Vector3(ENTRANCE.x+.42,0,7.23),Vector3(7,0,7.23)])
	return route

