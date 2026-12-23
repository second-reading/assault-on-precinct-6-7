-- Assault on Precinct 6-7 (Roblox edition): shared settings.
-- Everything you might want to tweak lives here.

local Config = {}

----------------------------------------------------------------------
-- AUDIO
-- Roblox can't play a WAV straight from the place file. Upload
-- roblox/assets/six-seven.wav at https://create.roblox.com (Creations >
-- Audio), then paste its id here, e.g. "rbxassetid://1234567890".
----------------------------------------------------------------------
Config.SIX_SEVEN_SOUND_ID = ""
Config.SIX_SEVEN_SPEED = 1.15 -- same speed/pitch bump as the browser game
Config.MUSIC_ID = "" -- optional looping background track

-- Built-in engine sounds (ship with every Roblox client).
Config.SFX = {
	whoosh = "rbxasset://sounds/swordslash.wav",
	heavy = "rbxasset://sounds/swordlunge.wav",
	pickup = "rbxasset://sounds/electronicpingshort.wav",
	ko = "rbxasset://sounds/uuhhh.mp3",
}

----------------------------------------------------------------------
-- STAGE (studs). The precinct runs along +X; the back wall is at -Z and
-- the camera looks in from +Z, like a side-scrolling brawler.
----------------------------------------------------------------------
Config.STAGE_LEN = 720
Config.BACK_Z = -20
Config.FRONT_Z = 20
Config.PLAY_BACK_Z = -12 -- furniture lives behind this line
Config.SECTIONS = {
	{ name = "OUTSIDE", from = 0, to = 150 },
	{ name = "RECEPTION", from = 150, to = 320 },
	{ name = "CID", from = 320, to = 530 },
	{ name = "CUSTODY", from = 530, to = 720 },
}

----------------------------------------------------------------------
-- OFFICERS
----------------------------------------------------------------------
Config.OFFICERS = {
	Sutton = {
		title = "PC SUTTON",
		blurb = "GRIZZLED 67-YEAR-OLD VETERAN",
		hat = "helmet",
		walk = 16,
		dmg = 1.15,
		atkSpd = 1,
		power = 5,
		speed = 3,
	},
	Shearer = {
		title = "PC SHEARER",
		blurb = "FRESH-FACED ROOKIE",
		hat = "bowler",
		walk = 18.5,
		dmg = 0.95,
		atkSpd = 1.15,
		power = 3,
		speed = 5,
	},
}
Config.OFFICER_ORDER = { "Sutton", "Shearer" }

Config.MOVES = {
	punch = { dmg = 6, range = 4.5, cool = 0.28 },
	punch3 = { dmg = 10, range = 5, cool = 0.45 },
	kick = { dmg = 10, range = 5.5, cool = 0.55 },
	jumpkick = { dmg = 12, range = 5.5, cool = 0.6 },
	special = { dmg = 14, radius = 8, cool = 1.0, cost = 6 },
}
Config.COMBO_WINDOW = 0.55
Config.BUST_BONUS = 300 -- for hitting a goon mid 6-7

----------------------------------------------------------------------
-- GOONS (stats carried over from the browser game, speeds in studs/s)
----------------------------------------------------------------------
Config.SKINS = {
	Color3.fromHex("f0c19a"),
	Color3.fromHex("d9a27a"),
	Color3.fromHex("b67a52"),
	Color3.fromHex("8a5634"),
	Color3.fromHex("5e3a22"),
}

Config.TYPES = {
	hoodie = {
		scale = 1,
		hp = 26,
		walk = 11,
		dmg = 7,
		reach = 4.2,
		windup = 0.38,
		score = 200,
		names = { "JAYDEN", "TYLER", "KAI", "BRANDON", "RYAN", "LIAM", "TOMMY", "CALLUM" },
		bodies = { "5d626e", "30405a", "6d2a3c", "2e5040", "4a3a63", "26262c" },
		legs = { "2a2d36", "3a3f4b", "1d2230", "4b5263" },
	},
	tracky = {
		scale = 0.97,
		hp = 22,
		walk = 13.5,
		dmg = 8,
		reach = 4.8,
		windup = 0.3,
		score = 250,
		kick = true,
		names = { "DECLAN", "CONNOR", "MASON", "ROBBIE", "KIERAN", "SHANE" },
		bodies = { "6b2fa3", "1f7f8c", "b0262f", "24408f", "1d1d22", "2f7a3a" },
		caps = { "111111", "f2f2f2", "cc2222", "1f3fbf" },
	},
	big = {
		scale = 1.35,
		hp = 64,
		walk = 7,
		dmg = 13,
		reach = 5.2,
		windup = 0.55,
		score = 500,
		heavy = true,
		names = { "BIG DAZ", "TANK", "MASSIVE STEVE", "CHUNK" },
		-- replica football shirts: { body, trim }
		kits = {
			{ "c8102e", "ffffff" },
			{ "6cabdd", "1c2c5b" },
			{ "1f4fbf", "ffffff" },
			{ "f6d10a", "1a7a3a" },
			{ "7a1f3d", "8fc4e8" },
			{ "1a1a1a", "f6d10a" },
		},
		legs = { "3b4f78", "2f3a52" },
	},
	boss = {
		scale = 1.6,
		hp = 300,
		walk = 9,
		dmg = 15,
		reach = 6,
		windup = 0.45,
		score = 5000,
		heavy = true,
		boss = true,
		names = { "SILLY SAUSAGE" },
	},
}

----------------------------------------------------------------------
-- WAVES. trigger = x the lead officer must reach; gate = police tape
-- that holds everyone in until the wave is cleared.
----------------------------------------------------------------------
Config.WAVES = {
	{ trigger = 30, gate = 92, groups = { { "hoodie", "hoodie" } } },
	{ trigger = 110, gate = 170, groups = { { "hoodie", "tracky", "hoodie" } } },
	{ trigger = 208, gate = 268, groups = { { "tracky", "hoodie" }, { "hoodie", "tracky", "hoodie" } } },
	{ trigger = 298, gate = 358, groups = { { "big", "hoodie" }, { "hoodie", "tracky" } } },
	{ trigger = 393, gate = 453, groups = { { "tracky", "tracky", "hoodie" }, { "big", "hoodie" } } },
	{ trigger = 478, gate = 538, groups = { { "hoodie", "tracky", "hoodie" }, { "big", "tracky" } } },
	{ trigger = 578, gate = 638, groups = { { "tracky", "hoodie", "tracky" }, { "big", "hoodie", "hoodie" } } },
	{ trigger = 660, gate = 719, groups = { { "boss", "hoodie" } }, boss = true },
}

----------------------------------------------------------------------
-- BREAKABLES AND PICKUPS
----------------------------------------------------------------------
Config.PROPS = {
	{ x = 75, z = -10, kind = "bin", drop = "tea" },
	{ x = 190, z = 12, kind = "box", drop = "vape" },
	{ x = 295, z = -10, kind = "bin", drop = "tea" },
	{ x = 370, z = -10, kind = "cabinet", drop = "barm" },
	{ x = 425, z = 12, kind = "box", drop = "phone" },
	{ x = 500, z = -10, kind = "bin", drop = "tea" },
	{ x = 595, z = -9, kind = "box", drop = "barm" },
	{ x = 650, z = 12, kind = "cabinet", drop = "tea" },
	{ x = 685, z = -9, kind = "box", drop = "tea" },
}

Config.PICKUPS = {
	tea = { hp = 30, label = "BREW!" },
	barm = { hp = 60, label = "CHIP BARM!" },
	vape = { score = 500, label = "CONFISCATED!" },
	phone = { score = 1000, label = "EVIDENCE!" },
}

----------------------------------------------------------------------
-- TEXT
----------------------------------------------------------------------
Config.STORY = {
	"6TH OF JULY 2067.",
	"THE UK ECONOMY IS IN RUINS. AN ESTIMATED 6 TO 7 MILLION PEOPLE ARE UNEMPLOYED AS A RESULT OF THEIR 6-7 OBSESSION. THIS HAS LED TO CIVIL UNREST.",
	"CHIEF CONSTABLE DALGLISH HAS ORDERED A CRACKDOWN TO DEAL WITH IT.",
	"HE HAS SENT IN TWO OF HIS BEST OFFICERS, GRIZZLED 67-YEAR-OLD VETERAN PC SUTTON AND FRESH-FACED ROOKIE PC SHEARER, JUST 6 OR 7 MONTHS INTO THE JOB.",
	"TOGETHER, THEY MUST DEFEND THE PRECINCT.",
}
Config.STORY_HIGHLIGHT = { "6TH OF JULY 2067.", "PC", "SUTTON", "SHEARER", "CHIEF", "CONSTABLE", "DALGLISH" }

Config.BOSS_INTRO = "WE'RE ALL TRYING TO FIND\nTHE SIX WHO SEVEN THIS!"
Config.BOSS_SUMMON = "FIND THE SIX WHO SEVEN THIS!"

Config.YELLOW = Color3.fromHex("d4ef00")
Config.PINK = Color3.fromHex("ff3f8e")
Config.CYAN = Color3.fromHex("5fe3ff")

return Config
