extends RefCounted
## One turn per deliberate action. The board previews exactly the danger used by step().

const ROOMS := [
	{
		'name':'Spălătoria bolniței',
		'brief':'Sub streașina spălătoriei, ușa spre temniță e în zăvor, nu în cheie. Treci pe lângă cazane și ridică zăvorul.',
		'hint':'Aburul de lângă covată ascunde firida. Poți trece drumul când următorul felinar nu mai bate dincolo de zid.',
		'map':[
			'############',
			'#,,,,#....>#',
			'#..,.#..L..#',
			'#.##.#.##,.#',
			'#....+.....#',
			'#.,#...#,..#',
			'#..#,#.#.,.#',
			'#@,,,,,,,..#',
			'############',
		],
		'patrols':[[Vector2i(1,4),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4),Vector2i(3,4),Vector2i(2,4)]],
	},
	{
		'name':'Curtea temniței',
		'brief':'Strajele se petrec la ferestruică. Oala de lângă gratii ascunde o cerere a lui Costea. O poți citi, dar spre celule duce și drumul de jos.',
		'hint':'Urmărește ambele felinare. La firide poți sta chiar în dreptul dârei, dar nu în calea străjerului.',
		'map':[
			'############',
			'#,,..#.?,,>#',
			'#.,#...#...#',
			'#.,#.#.#.,.#',
			'#..,....,,.#',
			'##.#..#.#..#',
			'#,,...#....#',
			'#@,,,,,,,,.#',
			'############',
		],
		'patrols':[
			[Vector2i(1,4),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4),Vector2i(5,4),Vector2i(4,4),Vector2i(3,4),Vector2i(2,4)],
			[Vector2i(10,2),Vector2i(10,3),Vector2i(10,4),Vector2i(10,5),Vector2i(10,6),Vector2i(10,5),Vector2i(10,4),Vector2i(10,3)],
		],
	},
	{
		'name':'Culoarul cheilor',
		'brief':'Din colț, ia cheia cu semnul odăii lui Costea. Înfășoară întâi veriga în pâslă dacă nu vrei ca straja să se întoarcă la clinchet.',
		'hint':'Pâsla nu stinge felinarul; cu cheia la tine păstrează o firidă între tine și strajă. Pragul din stânga duce la celule.',
		'map':[
			'############',
			'#>,,.....*.#',
			'#..#,#.#,,.#',
			'#.##.,.#...#',
			'#..........#',
			'#.,##.,###.#',
			'#...,,#....#',
			'#@,!,,,,...#',
			'############',
		],
		'patrols':[
			[Vector2i(3,4),Vector2i(4,4),Vector2i(5,4),Vector2i(6,4),Vector2i(7,4),Vector2i(6,4),Vector2i(5,4),Vector2i(4,4)],
			[Vector2i(10,4),Vector2i(10,3),Vector2i(10,2),Vector2i(10,3)],
		],
	},
]
const OBJECTS := {'L':'Zăvor', '?':'Cererea de sub oală', '!':'Pâslă', '*':'Cheie', '>':'Ieșire'}

static func initial(index: int, proof: bool) -> Dictionary:
	var rows: Array = ROOMS[index].map
	for y in rows.size():
		var x: int = rows[y].find('@')
		if x>=0: return {'at':Vector2i(x,y),'beat':0,'latched':false,'felt':false,'page':false,'proof':proof,'caught':false,'out':false}
	return {}

static func tile(index: int, at: Vector2i) -> String:
	var rows: Array = ROOMS[index].map
	if at.y<0 or at.y>=rows.size() or at.x<0 or at.x>=rows[at.y].length(): return '#'
	return rows[at.y][at.x]

static func blocked(index: int, at: Vector2i, latched: bool) -> bool:
	var cell:=tile(index,at)
	return cell=='#' or (cell=='+' and not latched)

static func guards(index: int, s: Dictionary, turn: int) -> Dictionary:
	var sentries: Array[Vector2i] = []
	var beams: Array[Vector2i] = []
	for path in ROOMS[index].patrols:
		var pos: Vector2i = path[posmod(turn,path.size())]
		var ahead: Vector2i = path[posmod(turn+1,path.size())]-pos
		sentries.append(pos)
		var reach:=4 if s.page and not s.felt else 2
		for distance in range(1,reach+1):
			var lit:=pos+ahead*distance
			if blocked(index,lit,s.latched): break
			if tile(index,lit)!=',': beams.append(lit)
	return {'sentries':sentries,'beams':beams}

static func step(index: int, s: Dictionary, at: Vector2i, work: bool) -> Dictionary:
	if s.caught or s.out: return s
	var delta: Vector2i = at-s.at
	if work and delta!=Vector2i.ZERO: return s
	if not work and absi(delta.x)+absi(delta.y)!=1: return s
	if blocked(index,at,s.latched): return s
	# The old and new guard positions are both occupied during the turn; no crossing through a guard.
	if at in guards(index,s,s.beat).sentries: return s
	var next:=s.duplicate()
	if work:
		match tile(index,at):
			'L':
				if s.latched: return s
				next.latched=true
			'?':
				if s.proof: return s
				next.proof=true
			'!':
				if s.felt: return s
				next.felt=true
			'*':
				if s.page: return s
				next.page=true
			'>':
				if (index==0 and not s.latched) or (index==2 and not s.page): return s
				next.out=true
			',': pass # In a recess, let the patrol pass without exposing yourself.
			_: return s
	next.at=at
	next.beat+=1
	if next.out: return next
	# Work changes the following turn's patrol preview, never the one already shown.
	var danger:=guards(index,s,next.beat)
	next.caught=at in danger.sentries or at in danger.beams
	return next

static func object_at(index: int, at: Vector2i, s: Dictionary) -> String:
	var cell:=tile(index,at)
	match cell:
		'L': return 'Zăvor ridicat' if s.latched else 'Ridică zăvorul'
		'?': return 'Cerere luată' if s.proof else 'Ia cererea (opțional)'
		'!': return 'Veriga e înfășurată' if s.felt else 'Învelește veriga'
		'*': return 'Cheia e la tine' if s.page else 'Ia cheia'
		'>':
			if index==0 and not s.latched: return 'Întâi ridică zăvorul'
			if index==2 and not s.page: return 'Întâi ia cheia'
			return 'Treci pragul'
		',': return 'Lasă straja să treacă'
	return 'Nimic de folosit'
