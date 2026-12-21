extends SceneTree
## Web save journal reconciliation, run natively with a Dictionary in place of localStorage.
## Uses only user://durable-test/ in a private XDG_DATA_HOME.

const Journey = preload('res://journey.gd')
const Durable = preload('res://durable.gd')
const DIR := 'user://durable-test'
const A := DIR+'/juramant.json'
const B := DIR+'/juramant-2.json'
const C := DIR+'/juramant-3.json'
const CFG := DIR+'/controls.cfg'
var failures := 0

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ')+label)
	if not ok: failures+=1

func hero(q := 0) -> Journey:
	var j := Journey.new()
	j.data.name='n%d'%q
	return j

func load_slot(path: String) -> Journey:
	var j := Journey.new()
	return j if j.resume(path) else null

## A journal entry as the browser stores it; `t` defaults to just after any file written so far.
func entry_of(text: String, t := Time.get_unix_time_from_system()+5.0) -> String:
	return JSON.stringify({'t':t,'text':text})

func write_file(path: String, text: String) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _initialize() -> void:
	call_deferred('run')

func run() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in [A,B,C,CFG,A+'.new',B+'.new',C+'.new']:
		if FileAccess.file_exists(f) or DirAccess.dir_exists_absolute(f): DirAccess.remove_absolute(f)

	# Native: no journal and no revision field; the file is read as before.
	Durable.backend=null
	check(not Durable.active(),'native build has no journal')
	check(Durable.risk()==0,'native saves carry no browser risk')
	var native := hero()
	check(native.save(Journey.START,A) and not FileAccess.get_file_as_string(A).contains('"rev"'),'native save format unchanged')
	check(load_slot(A)!=null and not load_slot(A).data.has('rev'),'native resume reads the file')
	var old_text := FileAccess.get_file_as_string(A)

	# JavaScriptBridge.eval hands back JS booleans as int 1/0 and a throwing script as null.
	check(Durable.flag(1)==true and Durable.flag(true)==true,'browser success flag accepted as int or bool')
	for refused in [0,false,null,'',1.0,'true',-1]:
		check(Durable.flag(refused)==false,'browser failure flag refused: '+type_string(typeof(refused))+' '+str(refused))

	Durable.backend={}
	check(load_slot(A)!=null and load_slot(A).data.name=='n0','old save without revision or journal loads on Web')
	var j := load_slot(A)
	j.data.name='n1'
	check(j.save(Journey.START,A) and j.data.rev==1,'first Web save gets revision 1')
	check(Durable.read(A)==FileAccess.get_file_as_string(A),'journal holds exactly the file text')
	var rev1 := FileAccess.get_file_as_string(A)
	j.data.name='n2'
	j.save(Journey.START,A)
	check(j.data.rev==2,'revision increases')

	# Reload before IndexedDB committed: the file rolls back, the journal is newer.
	write_file(A,rev1)
	var r := load_slot(A)
	check(r!=null and r.data.name=='n2' and r.data.rev==2,'newer journal wins over rolled-back file')
	# File newer (journal write failed, or an older build saved later with the same revision field).
	var newer: Dictionary = JSON.parse_string(rev1)
	newer.name='n3'
	newer.rev=5
	write_file(A,JSON.stringify(newer))
	check(load_slot(A).data.name=='n3','newer file wins over older journal')
	newer.rev=2
	write_file(A,JSON.stringify(newer))
	check(load_slot(A).data.name=='n3','equal revisions prefer the file')

	# Corrupt, invalid, negative, non-numeric, float, bool, or out-of-range journal is ignored and kept as is.
	Durable.backend[A]='{"name":'
	check(load_slot(A).data.name=='n3' and Durable.backend[A]=='{"name":','unparsable journal ignored, not deleted')
	var bad: Dictionary = JSON.parse_string(rev1)
	bad.rev=99
	bad.name=''
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','higher-revision journal that fails validation is ignored')
	bad=JSON.parse_string(rev1)
	bad.rev='9'
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','non-numeric revision ignored')
	bad.rev=-4
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','negative revision ignored')
	bad.rev=9.5
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','non-integer revision ignored')
	bad.rev=true
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','boolean revision ignored')
	bad.rev=1e20
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','overflowing revision ignored')
	bad.rev=Durable.MAX_REV+1
	Durable.backend[A]=entry_of(JSON.stringify(bad))
	check(load_slot(A).data.name=='n3','unsafe-integer revision ignored')

	Durable.backend[A]=JSON.stringify({'t':'soon','text':rev1})
	check(load_slot(A).data.name=='n3','malformed journal entry ignored')
	Durable.backend[A]=JSON.stringify({'t':-5.0,'text':rev1})
	check(load_slot(A).data.name=='n3','negative journal timestamp ignored')

	# A file rewritten after its journal entry by a build without the journal (another tab) wins.
	var journaled: Dictionary = JSON.parse_string(rev1)
	journaled.rev=50
	journaled.name='n9'
	Durable.backend[A]=entry_of(JSON.stringify(journaled),1000.0)
	check(load_slot(A).data.name=='n3','file written later by a non-journaling writer wins')
	Durable.backend[A]=entry_of(JSON.stringify(journaled))
	check(load_slot(A).data.name=='n9','the same entry wins when it is newer than the file')
	# New hero / overwrite outranks every stored revision, even after IDB rollback.
	var overwrite := hero(7)
	check(overwrite.save(Journey.START,A) and overwrite.data.rev==51,'overwrite save outranks every stored revision')
	write_file(A,JSON.stringify(journaled))
	check(load_slot(A).data.name=='n7' and load_slot(A).data.rev==51,'new hero wins over rolled-back old save')

	# Backward clock skew: previous journal timestamp ahead of current system time keeps journal monotonic.
	var future_t := floorf(Time.get_unix_time_from_system())+120.0
	Durable.backend[A]=entry_of(FileAccess.get_file_as_string(A),future_t)
	var after_skew := load_slot(A)
	after_skew.data.name='n8'
	check(after_skew.save(Journey.START,A) and float(Durable.entry(A).t)>=future_t,'journal timestamp stays monotonic across backward clock step')
	# Absurd corrupted far-future timestamp (>1 day) is not carried forward.
	Durable.backend[A]=entry_of(FileAccess.get_file_as_string(A),Time.get_unix_time_from_system()+1e9)
	after_skew.data.name='n8b'
	check(after_skew.save(Journey.START,A) and float(Durable.entry(A).t)<Time.get_unix_time_from_system()+86400.0,'corrupted far-future timestamp is not propagated')

	# Failed file write does not mutate data.rev or overwrite the journal.
	write_file(A,JSON.stringify(newer))
	Durable.backend[A]=entry_of(JSON.stringify(newer))
	var before_fail: String = Durable.backend[A]
	var blocked := hero(4)
	check(DirAccess.make_dir_absolute(A+'.new')==OK,'block temporary save file')
	check(not blocked.save(Journey.START,A),'blocked save returns false')
	check(not blocked.data.has('rev') and Durable.backend[A]==before_fail,'failed save leaves data.rev and journal unchanged')
	DirAccess.remove_absolute(A+'.new')

	# Three slots: journal-only slot exists, loads, and stays isolated from slots 1 and 3.
	check(not Durable.exists(B) and not Durable.exists(C),'empty slots 2 and 3 are free')
	var fresh := hero(1)
	fresh.save(Journey.START,B)
	var journal_b: String=Durable.read(B)
	DirAccess.remove_absolute(B)
	check(Durable.exists(B) and load_slot(B)!=null and load_slot(B).data.name=='n1','journal-only slot 2 exists and loads')
	var slot3 := hero(3)
	slot3.save(Journey.START,C)
	check(load_slot(A).data.name=='n3' and load_slot(B).data.name=='n1' and load_slot(C).data.name=='n3' and Durable.read(A)!=journal_b and Durable.read(C)!=journal_b,'all three slots are journaled separately')
	DirAccess.remove_absolute(C)
	Durable.backend.erase(C)

	# A stale save from another tab still advances past every stored revision.
	Durable.backend[A]=entry_of(FileAccess.get_file_as_string(A))
	var tab1 := load_slot(A)
	var tab2 := load_slot(A)
	tab1.data.name='n4'
	tab1.save(Journey.START,A)
	write_file(A,JSON.stringify(newer)) # tab 2 never sees tab 1's file in its own memory
	tab2.data.name='n5'
	tab2.save(Journey.START,A)
	check(tab2.data.rev>tab1.data.rev and load_slot(A).data.name=='n5','last writer across tabs has the highest revision')
	# Restyling keeps the revision path.
	check(tab2.save_appearance({'hair':1},Journey.START,A) and load_slot(A).data.hair==1,'appearance save journaled')

	# copy_for_copper refuses journal-only target slot and starts clean rev=1 on free slot.
	var legacy_copper := Journey.new()
	var ld := legacy_copper.data
	ld.eve=Journey.Midsummer.STEPS.size()
	ld.q=Journey.Tale.STEPS.size()
	ld.choices={'9':0,'17':0,'19':0}
	ld.decisions={'15':0}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): ld.gold+=25
	legacy_copper.start_bells()
	for id in ['valley.wreath','valley.toader','valley.luca','valley.loom','valley.slate']: legacy_copper.resolve_bell(id,0)
	ld.bells.events.merge({'court.costea':0,'court.mircea':0,'court.register':0,'court.watch':0})
	legacy_copper.travel_bells('market')
	legacy_copper.travel_bells('court.copper')
	legacy_copper.resolve_bell('copper.names',0)
	legacy_copper.resolve_bell('copper.toll',0)
	ld.bells.events.merge({'copper.forge':1,'copper.trail':0})
	ld.rev=42
	check(not legacy_copper.copy_for_copper(B),'copy_for_copper refuses journal-only occupied slot')
	check(legacy_copper.copy_for_copper(C) and load_slot(C)!=null and load_slot(C).data.rev==1,'copy_for_copper starts free slot cleanly at rev 1')

	# Settings: newest of file and journal; old files without a revision still load.
	var cfg := ConfigFile.new()
	cfg.set_value('hero','slot',0)
	cfg.save(CFG)
	var c := ConfigFile.new()
	check(Durable.load_config(c,CFG)==OK and c.get_value('hero','slot')==0,'old settings file loads')
	c.set_value('hero','slot',1)
	Durable.save_config(c,CFG)
	var before := FileAccess.get_file_as_string(CFG)
	c.set_value('hero','slot',2)
	Durable.save_config(c,CFG)
	write_file(CFG,before)
	var c2 := ConfigFile.new()
	check(Durable.load_config(c2,CFG)==OK and c2.get_value('hero','slot')==2,'newer settings journal wins')
	var later := ConfigFile.new()
	later.set_value('hero','slot',0)
	later.set_value('journal','rev',99)
	Durable.backend[CFG]=entry_of(later.encode_to_text(),1000.0)
	var c4 := ConfigFile.new()
	check(Durable.load_config(c4,CFG)==OK and c4.get_value('hero','slot')==1,'settings file written after its journal wins')
	Durable.backend[CFG]='[[['
	var c3 := ConfigFile.new()
	check(Durable.load_config(c3,CFG)==OK and c3.get_value('hero','slot')==1,'broken settings journal ignored')
	# Malformed config_rev in journal is ignored even if disk is missing.
	var bad_cfg := ConfigFile.new()
	bad_cfg.set_value('hero','slot',2)
	bad_cfg.set_value('journal','rev',1.5)
	Durable.backend[CFG]=entry_of(bad_cfg.encode_to_text())
	var c5 := ConfigFile.new()
	check(Durable.load_config(c5,CFG)==OK and c5.get_value('hero','slot')==1,'float settings revision ignored')
	# save_config outranks on-disk revision even when journal missed earlier writes (e.g. quota).
	var disk_hi := ConfigFile.new()
	disk_hi.set_value('hero','slot',2)
	disk_hi.set_value('journal','rev',12)
	disk_hi.save(CFG)
	Durable.backend.erase(CFG)
	var stale_cfg := ConfigFile.new()
	stale_cfg.set_value('hero','slot',0)
	check(Durable.save_config(stale_cfg,CFG)==OK and Durable.config_rev(stale_cfg)==13,'save_config outranks on-disk revision when journal was absent')
	DirAccess.remove_absolute(CFG)
	Durable.backend.erase(CFG)
	check(Durable.load_config(ConfigFile.new(),CFG)!=OK,'no settings anywhere still reports missing')

	Durable.backend=null
	check(load_slot(A)!=null and FileAccess.get_file_as_string(A).length()>0 and old_text.length()>0,'native load still reads the file')
	print('Durable failures: %d'%failures)
	quit(1 if failures else 0)
