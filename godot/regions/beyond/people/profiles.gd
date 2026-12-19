extends RefCounted

const PETRU := "Petru, vânătorul"
const TECLA := "Tecla"

# New residents have their own face cache keys and fitted dress. Continuing
# companions share their earlier faces. Angles and poses use torso-local axes.
const CAST := {
	"Clopotarul": {
		"base":"toader", "face":Vector3(.88,1.08,1.03), "tool":"bell_rope",
		"look":{"height":1.71,"bulk":.88,"shoulders":.94,"stoop":.17,"skin":"a68567",
			"hair":"c6c0aa","iris":"818069","hat":"none","hat_color":"55524a","beard":"full",
			"vest":"625949","coat":true,"fur":"8e7d63","shirt":"beaf8e","legs":"625b51",
			"stitch":"886349","stitch2":"414c46","trim":"a79575","belt":"654a36"},
		"yaw":.56,"phase":3.1,"accent":.42,"brow":.16,
	},
	"Mărioara": {
		"base":"child", "face":Vector3(1.09,1.01,1.04), "tool":"shuttle",
		"look":{"height":1.28,"bulk":.88,"skin":"d9a080","hair":"3e2c29","iris":"644f3d",
			"lip":"ab655c","braid":true,"vest":"334f61","shirt":"e7dbc8","legs":"82736a",
			"stitch":"4f7180","stitch2":"795041","trim":"c9ac85","belt":"754947"},
		"yaw":-.46,"phase":1.2,"accent":.66,"brow":.3,
	},
	"Sânziana": {
		"base":"bells_sanziana", "sculpt":"ionut", "face":Vector3(.94,1.08,.96), "tool":"pear",
		"look":{"height":1.29,"vest":"566247","shirt":"ddd3aa","legs":"7e6553",
			"iris":"525a3e","stitch":"657f61","stitch2":"a47343","trim":"dbb67a","belt":"88643e"},
		"yaw":.72,"phase":3.4,"accent":.83,"brow":.46,
	},
	"Lazăr": {
		"base":"watch", "sculpt":"toader", "face":Vector3(1.09,1.14,.94), "tool":"none",
		"look":{"height":1.82,"stoop":.11,"hair":"bdb4a0","vest":"414e49","shirt":"a09076",
			"skin":"9f7b62","belt":"5a4237","stitch":"7f734e","stitch2":"365f5b"},
		"yaw":-.54,"phase":2.42,"accent":.24,"brow":-.25,
	},
	"Floarea": {
		"base":"mill", "face":Vector3(.93,1.17,.92), "tool":"none",
		"look":{"height":1.58,"stoop":.13,"bulk":.89,"hair":"cbbca6","hat_color":"525766",
			"vest":"685b72","shirt":"ccc4aa","apron":"777757","stitch":"8b826f","stitch2":"4d6270"},
		"yaw":.38,"phase":4.58,"accent":.66,"brow":.22,
	},
	"Toma": {
		"base":"forge", "face":Vector3(.98,1.09,1.12), "tool":"none",
		"look":{"height":1.86,"stoop":.08,"bulk":1.09,"hair":"766756","skin":"9a745c",
			"vest":"594134","shirt":"82775f","stitch":"95674c","stitch2":"534f46"},
		"yaw":-.42,"phase":1.9,"accent":.27,"brow":-.34,
	},
	"Șoimu": {
		"base":"bells_zmeu", "sculpt":"steward", "face":Vector3(1.1,1.04,1.0), "tool":"none",
		"look":{"height":1.88,"stoop":.05,"bulk":.99,"skin":"a67d63","hair":"67584a",
			"vest":"52605d","shirt":"a4936d","stitch":"7f624e","stitch2":"446763"},
		"yaw":-.87,"phase":3.04,"accent":.87,"brow":-.16,
	},
	"Smaranda": {
		"base":"mill", "face":Vector3(1.08,1.05,1.06), "tool":"bowl",
		"look":{"height":1.65,"bulk":1.17,"shoulders":1.0,"stoop":.08,"skin":"b3826e",
			"iris":"726753","hair":"413736","beard":"none","hat":"kerchief","hat_color":"7e5549",
			"vest":"5b4741","shirt":"c7b3a5","apron":"866355","skirt_color":"4e6260",
			"stitch":"905e51","stitch2":"5c7170","trim":"c29c77","belt":"533e38"},
		"yaw":.66,"phase":2.1,"accent":.54,"brow":.19,
	},
	"Iovan": {
		"base":"watch", "face":Vector3(1.13,.97,1.08), "tool":"clapper",
		"look":{"height":1.79,"bulk":1.27,"shoulders":1.13,"stoop":.10,"skin":"9e6d54",
			"hair":"705448","iris":"656b53","beard":"mustache","hat":"none","coat":false,
			"vest":"465b61","shirt":"898e82","apron":"615040","legs":"4c4542",
			"stitch":"845548","stitch2":"576665","trim":"ae8f68","belt":"695139"},
		"yaw":-.64,"phase":4.05,"accent":.34,"brow":-.40,
	},
	"Veta": {
		"base":"abbey", "face":Vector3(.91,1.14,1.10), "tool":"key",
		"look":{"height":1.54,"bulk":.94,"shoulders":.95,"stoop":.14,"skin":"a98774",
			"iris":"637879","hair":"b9b6aa","hat":"none","braid":true,"cloak":"354f60",
			"vest":"47485a","shirt":"c2b9ae","apron":"746775","skirt_color":"414456",
			"stitch":"625973","stitch2":"52817a","trim":"b4a296","fur":"7b8282"},
		"yaw":.72,"phase":.58,"accent":.31,"brow":.07,
	},
	"Sima": {
		"base":"market", "face":Vector3(.92,.99,1.12), "tool":"pretzels",
		"look":{"height":1.86,"bulk":.90,"shoulders":.94,"skin":"a66c55","hair":"50312d",
			"iris":"806447","hat":"palarie","hat_color":"494741","beard":"goatee",
			"vest":"6b6f48","shirt":"c3aa82","legs":"4b514a","belt":"6a4b40",
			"stitch":"866650","stitch2":"5b7272","trim":"cca182"},
		"yaw":-1.10,"phase":2.91,"accent":.98,"brow":.37,
	},
	TECLA: {
		"base":"sheep", "face":Vector3(1.05,1.07,.91), "tool":"reed_mat",
		"look":{"height":1.72,"bulk":1.02,"skin":"bd8d65","hair":"282a29","iris":"5c6850",
			"hat":"none","braid":true,"coat":true,"vest":"364b45","shirt":"beaf9c",
			"apron":"684f40","skirt_color":"6c514e","stitch":"536a5c","stitch2":"936646",
			"trim":"c2a277","fur":"968575","belt":"76604b"},
		"yaw":1.17,"phase":3.38,"accent":.57,"brow":-.15,
	},
	"Costea": {
		"base":"costea", "keep_face":true,"tool":"clay_handle",
		"look":{"vest":"51484b","fur":"625455","shirt":"9b8170","cloak":"625256"},
		"yaw":-.49,"phase":5.07,"accent":.28,"brow":-.36,
	},
	"Ilinca": {
		"base":"ilinca","keep_face":true,"tool":"folio",
		"look":{"hat":"none","cloak":"526971","trim":"c4a06d","fur":"a8a194"},
		"yaw":-.54,"phase":1.77,"accent":.69,"brow":.09,
	},
	PETRU: {
		"base":"lodge","keep_face":true,"tool":"none","look":{},
		"yaw":1.08,"phase":.50,"accent":.35,"brow":-.12,
	},
	"Luca": {
		"base":"luca","keep_face":true,"tool":"hinge",
		"look":{"shirt":"c5b49d","vest":"795244","coat":true,"fur":"a08469"},
		"yaw":.57,"phase":2.56,"accent":.64,"brow":-.13,
	},
	"Fârtatul": {
		"base":"bells_fartat","sculpt":"toader","face":Vector3(1.03,1.06,1.04),"tool":"plumb",
		"look":{"height":1.95,"bulk":1.17,"cloak":"888978","fur":"95866f",
			"vest":"775743","shirt":"d6c6a9","iris":"746445","stoop":.08},
		"yaw":.78,"phase":1.6,"accent":.45,"brow":-.26,
	},
	"Nefârtatul": {
		"base":"bells_nefartat","sculpt":"spring","face":Vector3(.94,1.08,1.08),"tool":"tablet",
		"look":{"height":1.85,"bulk":.96,"cloak":"3e5157","fur":"6d7172",
			"vest":"4f6561","shirt":"a0aaa4","iris":"59716e","stoop":.11},
		"yaw":-.78,"phase":3.36,"accent":.52,"brow":.10,
	},
	"Zmeul cel Bătrân": {
		"base":"bells_zmeu","sculpt":"steward","face":Vector3(1.18,1.17,1.11),"tool":"rule",
		"look":{"height":2.08,"bulk":1.31,"shoulders":1.19,"skin":"a47861",
			"iris":"ac8652","hair":"c0ae94","shirt":"aa9a81","vest":"49484c",
			"stitch":"66574c","stitch2":"725347","trim":"b59770","fur":"6d6258","stoop":.16},
		"yaw":.22,"phase":3.84,"accent":.31,"brow":-.34,
	},
}

# Relative to shoulder height and width. A working hold moves in a small arc
# around this point. Left-palm contacts are on the actual imported surfaces.
const MOTION := {
	"bell_rope":{"period":12.8,"hold":4.7,"raise":Vector3(-.055,.16,.18),"lean":.20,
		"sweep":Vector3(.016,.052,.025),"tilt":Vector3(.14,.08,-.13),"tap":1.7,"touch":Vector3(-.147,-.092,.039)},
	"shuttle":{"period":8.4,"hold":3.9,"raise":Vector3(-.032,.15,.13),"lean":.21,
		"sweep":Vector3(.057,.009,.019),"tilt":Vector3(-.17,.23,.04),"tap":5.3,"touch":Vector3(-.192,.009,.024)},
	"pear":{"period":10.2,"hold":3.1,"raise":Vector3(-.060,.29,.12),"lean":.15,
		"sweep":Vector3(.005,.030,.023),"tilt":Vector3(-.31,-.27,.13),"tap":2.9},
	"bowl":{"period":13.6,"hold":5.2,"raise":Vector3(.005,.17,.19),"lean":.26,
		"sweep":Vector3(.025,.013,.028),"tilt":Vector3(.18,-.34,.04),"tap":2.2,"touch":Vector3(-.292,.010,.044)},
	"clapper":{"period":11.9,"hold":4.5,"raise":Vector3(-.035,.13,.21),"lean":.25,
		"sweep":Vector3(.012,.036,.014),"tilt":Vector3(-.19,.25,-.48),"tap":2.4,"touch":Vector3(-.028,.218,.019)},
	"key":{"period":14.1,"hold":3.6,"raise":Vector3(-.085,.24,.14),"lean":.20,
		"sweep":Vector3(.012,.015,.029),"tilt":Vector3(-.20,.12,.19),"tap":3.7},
	"pretzels":{"period":9.7,"hold":3.7,"raise":Vector3(-.065,.20,.16),"lean":.19,
		"sweep":Vector3(.039,.035,.021),"tilt":Vector3(-.17,.18,-.15),"tap":4.0,"touch":Vector3(-.109,-.100,.011)},
	"rule":{"period":16.4,"hold":5.8,"raise":Vector3(-.045,.14,.18),"lean":.31,
		"sweep":Vector3(.027,.021,.029),"tilt":Vector3(.19,.10,.03),"tap":1.65,"touch":Vector3(-.242,.005,.028)},
	"reed_mat":{"period":11.4,"hold":5.2,"raise":Vector3(-.035,.16,.18),"lean":.28,
		"sweep":Vector3(.027,.023,.040),"tilt":Vector3(-.24,.15,-.03),"tap":3.8,"touch":Vector3(-.198,.027,.014)},
	"clay_handle":{"period":14.8,"hold":4.9,"raise":Vector3(-.085,.15,.13),"lean":.27,
		"sweep":Vector3(.009,.030,.017),"tilt":Vector3(.21,-.35,.17),"tap":2.0},
	"folio":{"period":12.2,"hold":4.7,"raise":Vector3(-.068,.17,.19),"lean":.25,
		"sweep":Vector3(.021,.012,.017),"tilt":Vector3(-.31,.08,.07),"tap":2.8,"touch":Vector3(-.181,.021,.028)},
	"hinge":{"period":10.9,"hold":4.0,"raise":Vector3(-.058,.16,.21),"lean":.30,
		"sweep":Vector3(.012,.029,.026),"tilt":Vector3(.08,-.40,.17),"tap":3.3},
	"plumb":{"period":13.7,"hold":4.7,"raise":Vector3(.045,.15,.19),"lean":.12,
		"sweep":Vector3(.018,.014,.017),"tilt":Vector3.ZERO,"tap":2.1},
	"tablet":{"period":14.6,"hold":5.6,"raise":Vector3(-.060,.14,.17),"lean":.29,
		"sweep":Vector3(.028,.014,.013),"tilt":Vector3(-.38,.05,.06),"tap":1.8,"touch":Vector3(-.179,.018,.017)},
	"none":{"period":15.9,"hold":3.6,"raise":Vector3(-.015,.046,.039),"lean":-.05,
		"sweep":Vector3(.013,.015,.019),"tilt":Vector3(.05,.17,.16),"tap":1.3},
}
