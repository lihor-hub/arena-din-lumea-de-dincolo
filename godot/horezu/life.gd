extends Node3D

const Form = preload('res://form.gd')
const Layout = preload('res://horezu/layout.gd')
const PORCH := Vector3(-17.55,0,-18.05)
const TILE_REST := Vector3(-30.165,1.005,-19.612)
const TILE_MOUNT := Vector3(-29.55,1.265,-19.57)

const INSPECTIONS := {
	'horezu_pottery': 'Pe polițe se usucă oalele. Lutul se lasă la umbră înainte de ardere. Poteca de lângă livadă duce la troiță.',
	'horezu_well': 'De la fântână, poteca iese la Troița din munte. Ulița de lângă atelier coboară la curtea bisericii.',
}

const POTTERY_SIGN := 'Pe o plăcuță de lut se vede o săgeată. Pe colțul poliței, un suport gol are lățimea plăcuței.'
const POTTERY_SIGN_SET := 'Plăcuța arată acum încotro o ia ulița spre fântână.'
const WELL_TRAIL := ' Dincolo de troiță, urcușul spre Mănăstirea din nori trece prin Poteca fagilor.'
const PORCH_NOTE := 'În biserica satului se țin slujbele. La crucile din curte, familiile îngrijesc mormintele și aprind lumânări pentru cei adormiți.'
const ROLES := {
	'hermit': ['Pustnicul Onufrie','Onufrie trăiește singur la chilie. Poartă o rasă de lână și o cruce de lemn.'],
	'abbey': ['Stareța Irina','Irina poartă vălul călugărițelor și ține rânduiala obștii de la Mănăstirea din nori.'],
}

var tile: Node3D
var tile_set := false

func build() -> void:
	var shelf := Vector3(-16.77,1.08,-17.84)
	Form.box(self,shelf,Vector3(.36,.08,.23),'65452f')
	for i in 3:
		var candle := shelf+Vector3((i-1)*.09,.04,-.015)
		var wick := candle+Vector3.UP*(.085+i*.024)
		Form.taper(self,candle,wick,.025,.021,'dfc190')
		Form.round_part(self,wick+Vector3.UP*.021,Vector3(.021,.044,.021),'ffbf64',true)

	# The loose clay sign and its socket share the drying rack's footprint.
	Form.box(self,TILE_MOUNT-Vector3.UP*.26,Vector3(.10,.43,.09),'65452f')
	Form.box(self,TILE_MOUNT-Vector3.UP*.056,Vector3(.22,.04,.16),'785437')
	tile=Node3D.new()
	tile.name='SemnulDeLut'
	add_child(tile)
	Form.box(tile,Vector3.ZERO,Vector3(.26,.061,.21),'a66c4b')
	Form.box(tile,Vector3(0,.032,.026),Vector3(.032,.014,.12),'51392d')
	for side in [-1,1]:
		var bar:=Form.box(tile,Vector3(side*.026,.032,-.049),
			Vector3(.032,.014,.079),'51392d')
		bar.rotation.y=side*.76
	reset_tile()

func reset_tile() -> void:
	tile_set=false
	tile.position=TILE_REST
	tile.rotation=Vector3(0,PI,0)

func set_tile() -> void:
	tile_set=true
	tile.position=TILE_MOUNT
	var next_turn: Vector2=Layout.ROAD[7]
	var direction:=Vector3(next_turn.x,0,next_turn.y)-TILE_MOUNT
	tile.rotation=Vector3(0,atan2(-direction.x,-direction.z),0)

# Places are inspections: the narrator reads the whole page, both states of the clay sign included.
static func inspection_words(id: String, sign_set: bool) -> String:
	if id=='horezu_pottery':
		return INSPECTIONS[id]+'\n\n'+(POTTERY_SIGN_SET if sign_set else POTTERY_SIGN)
	return INSPECTIONS[id]+WELL_TRAIL

static func at_porch(position: Vector3, nearby: String) -> bool:
	return nearby.is_empty() and position.distance_squared_to(PORCH)<1.8*1.8
