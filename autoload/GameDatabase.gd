extends Node

## Data statis spesifikasi 5 spesies tanaman, 5 jenis pot, dan tahapan tile 2048.

const PLANT_ORDER: Array[String] = [
	"cactus",
	"orchid",
	"lavender",
	"jasmine",
	"violet"
]

const PLANTS: Dictionary = {
	"cactus": {
		"id": "cactus",
		"name": "Kaktus",
		"water_needed": 1,
		"sun_needed": 3,
		"description": "Hemat air, butuh banyak cahaya",
		"color": Color(0.45, 0.72, 0.42),
		"textures": {
			"seedling": "res://assets/art/plants/cactus_seedling.png",
			"growing": "res://assets/art/plants/cactus_growing.png",
			"bloomed": "res://assets/art/plants/cactus_bloomed.png"
		}
	},
	"orchid": {
		"id": "orchid",
		"name": "Anggrek Bulan Mini",
		"water_needed": 3,
		"sun_needed": 1,
		"description": "Suka lembap, cahaya teduh",
		"color": Color(0.88, 0.68, 0.86),
		"textures": {
			"seedling": "res://assets/art/plants/orchid_seedling.png",
			"growing": "res://assets/art/plants/orchid_growing.png",
			"bloomed": "res://assets/art/plants/orchid_bloomed.png"
		}
	},
	"lavender": {
		"id": "lavender",
		"name": "Lavender",
		"water_needed": 2,
		"sun_needed": 2,
		"description": "Seimbang",
		"color": Color(0.64, 0.55, 0.84),
		"textures": {
			"seedling": "res://assets/art/plants/lavender_seedling.png",
			"growing": "res://assets/art/plants/lavender_growing.png",
			"bloomed": "res://assets/art/plants/lavender_bloomed.png"
		}
	},
	"jasmine": {
		"id": "jasmine",
		"name": "Melati",
		"water_needed": 2,
		"sun_needed": 3,
		"description": "Butuh ekstra cahaya untuk mekar",
		"color": Color(0.95, 0.94, 0.82),
		"textures": {
			"seedling": "res://assets/art/plants/jasmine_seedling.png",
			"growing": "res://assets/art/plants/jasmine_growing.png",
			"bloomed": "res://assets/art/plants/jasmine_bloomed.png"
		}
	},
	"violet": {
		"id": "violet",
		"name": "African Violet",
		"water_needed": 3,
		"sun_needed": 2,
		"description": "Butuh ekstra kelembapan",
		"color": Color(0.55, 0.42, 0.78),
		"textures": {
			"seedling": "res://assets/art/plants/violet_seedling.png",
			"growing": "res://assets/art/plants/violet_growing.png",
			"bloomed": "res://assets/art/plants/violet_bloomed.png"
		}
	}
}

const POT_ORDER: Array[String] = [
	"terracotta",
	"ceramic_white",
	"vintage_teacup",
	"rattan_knit",
	"pastel_cat"
]

const POTS: Dictionary = {
	"terracotta": {
		"id": "terracotta",
		"name": "Pot Terakota Klasik",
		"price": 0,
		"description": "Gratis 5 buah di awal permainan",
		"color": Color(0.78, 0.45, 0.33),
		"texture": "res://assets/art/pots/terracotta.png"
	},
	"ceramic_white": {
		"id": "ceramic_white",
		"name": "Pot Keramik Putih Minimalis",
		"price": 10,
		"description": "Tier 2",
		"color": Color(0.93, 0.92, 0.89),
		"texture": "res://assets/art/pots/ceramic_white.png"
	},
	"vintage_teacup": {
		"id": "vintage_teacup",
		"name": "Pot Cangkir Teh Vintage",
		"price": 25,
		"description": "Tier 3",
		"color": Color(0.85, 0.76, 0.65),
		"texture": "res://assets/art/pots/vintage_teacup.png"
	},
	"rattan_knit": {
		"id": "rattan_knit",
		"name": "Pot Anyaman Rotan / Rajut",
		"price": 40,
		"description": "Tier 4",
		"color": Color(0.76, 0.62, 0.44),
		"texture": "res://assets/art/pots/rattan_knit.png"
	},
	"pastel_cat": {
		"id": "pastel_cat",
		"name": "Pot Kucing Lukis Pastel",
		"price": 60,
		"description": "Tier 5",
		"color": Color(0.94, 0.78, 0.80),
		"texture": "res://assets/art/pots/pastel_cat.png"
	}
}

const NURSERY_TILES: Dictionary = {
	2: {
		"level": 2,
		"name": "Benih",
		"color": Color(0.86, 0.80, 0.70),
		"texture": "res://assets/art/tiles/nursery_2.png"
	},
	4: {
		"level": 4,
		"name": "Kecambah",
		"color": Color(0.78, 0.85, 0.68),
		"texture": "res://assets/art/tiles/nursery_4.png"
	},
	8: {
		"level": 8,
		"name": "Tunas Kecil",
		"color": Color(0.66, 0.82, 0.62),
		"texture": "res://assets/art/tiles/nursery_8.png"
	},
	16: {
		"level": 16,
		"name": "Batang Berdaun",
		"color": Color(0.54, 0.76, 0.54),
		"texture": "res://assets/art/tiles/nursery_16.png"
	},
	32: {
		"level": 32,
		"name": "Kuncup Mekar",
		"color": Color(0.45, 0.70, 0.50),
		"texture": "res://assets/art/tiles/nursery_32.png"
	},
	64: {
		"level": 64,
		"name": "Tanaman Siap Pindah",
		"color": Color(0.35, 0.64, 0.44),
		"texture": "res://assets/art/tiles/nursery_64.png"
	}
}

const WEATHER_WATER_TILES: Dictionary = {
	2: {
		"level": 2,
		"name": "Embun",
		"color": Color(0.82, 0.90, 0.96),
		"texture": "res://assets/art/tiles/water_2.png"
	},
	4: {
		"level": 4,
		"name": "Tetes Air",
		"color": Color(0.70, 0.84, 0.94),
		"texture": "res://assets/art/tiles/water_4.png"
	},
	8: {
		"level": 8,
		"name": "Gelas Air",
		"color": Color(0.58, 0.76, 0.92),
		"texture": "res://assets/art/tiles/water_8.png"
	},
	16: {
		"level": 16,
		"name": "Gembor Mini",
		"color": Color(0.46, 0.68, 0.88),
		"texture": "res://assets/art/tiles/water_16.png"
	},
	32: {
		"level": 32,
		"name": "Awan Hujan",
		"color": Color(0.36, 0.58, 0.84),
		"texture": "res://assets/art/tiles/water_32.png"
	}
}

const WEATHER_SUN_TILES: Dictionary = {
	2: {
		"level": 2,
		"name": "Percikan Cahaya",
		"color": Color(0.98, 0.93, 0.76),
		"texture": "res://assets/art/tiles/sun_2.png"
	},
	4: {
		"level": 4,
		"name": "Sinar Hangat",
		"color": Color(0.98, 0.88, 0.64),
		"texture": "res://assets/art/tiles/sun_4.png"
	},
	8: {
		"level": 8,
		"name": "Bola Surya",
		"color": Color(0.96, 0.80, 0.50),
		"texture": "res://assets/art/tiles/sun_8.png"
	},
	16: {
		"level": 16,
		"name": "Lampu Tumbuh",
		"color": Color(0.95, 0.72, 0.38),
		"texture": "res://assets/art/tiles/sun_16.png"
	},
	32: {
		"level": 32,
		"name": "Matahari Penuh",
		"color": Color(0.94, 0.62, 0.28),
		"texture": "res://assets/art/tiles/sun_32.png"
	}
}

func get_plant_data(species_id: String) -> Dictionary:
	return PLANTS.get(species_id, {})

func get_pot_data(pot_id: String) -> Dictionary:
	return POTS.get(pot_id, {})

func get_random_plant_species() -> String:
	var idx: int = randi() % PLANT_ORDER.size()
	return PLANT_ORDER[idx]
