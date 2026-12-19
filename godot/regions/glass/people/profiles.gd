extends RefCounted

const GUIDE := "Ruxandra"
const KEEPER := "Dobra"
const MINER := "Nistor"
const RESCUED := "Gavril"
const PETRU := "Petru, vânătorul"

# Locals use distinct head sculpts as well as clothing and body proportions.
# Returning characters keep their established head and skin.
const CAST := {
	GUIDE: {
		"base":"scribe", "tool":"sighting_mirror", "face":Vector3(.91,1.08,1.0),
		"look":{"height":1.76,"bulk":.88,"shoulders":1.10,"skin":"be8667","iris":"555e40",
			"hair":"27221e","hat":"none","braid":true,"coat":true,"cloak":"405b65","vest":"794a42",
			"shirt":"acb8b2","legs":"46525a","belt":"583e35","trim":"c6aa76","fur":"8e7c68",
			"stitch":"576e73","stitch2":"91493f"},
		"period":10.8,"offset":.4,"hold":3.4,"yaw":.50,"brow":-.18,"accent":.80,
	},
	KEEPER: {
		"base":"abbey", "tool":"bandage", "face":Vector3(1.09,.94,1.04),
		"look":{"height":1.55,"bulk":1.16,"stoop":.14,"skin":"d0a183","iris":"6f7569",
			"hair":"c6b8a8","hat":"marama","hat_color":"99907e","coat":false,"cloak":"4f5050",
			"shirt":"c8bba5","vest":"564346","apron":"716755","skirt_color":"665051","fur":"8b7e70",
			"trim":"c7ad88","stitch":"80554d","stitch2":"54727b"},
		"period":12.6,"offset":1.15,"hold":3.9,"yaw":-.65,"brow":.17,"accent":.43,
	},
	MINER: {
		"base":"forge", "tool":"wedge", "face":Vector3(1.09,1.005,.98),
		"look":{"height":1.69,"bulk":1.24,"skin":"a37560","iris":"645043","hair":"3e342d",
			"beard":"mustache","hat":"caciula","hat_color":"5f5048","vest":"515b53","coat":true,
			"shirt":"b4a28a","legs":"454343","belt":"50413a","trim":"a48767","stitch":"5e6452",
			"stitch2":"97664d"},
		"period":8.4,"offset":3.94,"hold":2.5,"yaw":.72,"brow":-.38,"accent":.69,
	},
	RESCUED: {
		"base":"market", "tool":"rescue_rope", "face":Vector3(.96,1.10,1.09),
		"look":{"height":1.83,"bulk":1.03,"skin":"b78771","iris":"67716b","hair":"514038",
			"beard":"goatee","hat":"hood","hat_color":"686752","vest":"627060","coat":true,
			"cloak":"5c5b4c","shirt":"b5a791","legs":"584f4c","belt":"624938",
			"trim":"c09d74","stitch":"4f6263","stitch2":"9d5a48"},
		"period":13.6,"offset":3.26,"hold":4.4,"yaw":-.46,"brow":.14,"accent":.44,
	},
	"Luca": {
		"base":"luca","tool":"hinge","face":Vector3.ONE,
		"look":{"vest":"775446","shirt":"d6c6af","coat":true,"fur":"947e6a"},
		"period":11.9,"offset":1.6,"hold":3.6,"yaw":.0,"brow":-.34,"accent":.62,
	},
	"Fârtatul": {
		"base":"bells_fartat","tool":"plumb","face":Vector3(1.02,1.02,1.02),
		"look":{"cloak":"687070","fur":"9e947a","iris":"786549","stoop":.07},
		"period":13.6,"offset":2.1,"hold":4.05,"yaw":.68,"brow":-.23,"accent":.47,
	},
	"Nefârtatul": {
		"base":"bells_nefartat","tool":"tablet","face":Vector3(.96,1.04,1.01),
		"look":{"fur":"606361","cloak":"3e5157","iris":"506762","stoop":.12},
		"period":14.1,"offset":4.6,"hold":4.3,"yaw":-.66,"brow":-.11,"accent":.54,
	},
	"Ilinca": {
		"base":"ilinca","tool":"folio","face":Vector3.ONE,
		"look":{"hat":"none","cloak":"54666f","trim":"bd8b51","fur":"9b8b76"},
		"period":12.5,"offset":.8,"hold":3.5,"yaw":-.36,"brow":.11,"accent":.79,
	},
	"Costea": {
		"base":"costea","tool":"toll_coin","face":Vector3.ONE,
		"look":{"shirt":"a59882","vest":"575350"},
		"period":11.2,"offset":3.4,"hold":3.2,"yaw":.45,"brow":-.35,"accent":.40,
	},
	PETRU: {
		"base":"lodge","tool":"bow","face":Vector3.ONE,"look":{},
		"period":10.2,"offset":2.9,"hold":3.0,"yaw":-.48,"brow":-.09,"accent":.55,
	},
}
