extends Node

## Static data specifications for 5 plant species, 5 pot types, 2048 tile stages,
## and environment & UI texture paths from res://assets/art/.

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
		"name": "Cactus",
		"water_needed": 1,
		"sun_needed": 3,
		"flower_count": 1,
		"petals_per_flower": 6,
		"description": "Drought-hardy, loves bright sunlight",
		"color": Color(0.45, 0.72, 0.42),
		"textures": {
			"seedling": "res://assets/art/plants/plant_kaktus_1.png",
			"growing": "res://assets/art/plants/plant_kaktus_2.png",
			"bloomed": "res://assets/art/plants/plant_kaktus_3.png"
		}
	},
	"orchid": {
		"id": "orchid",
		"name": "Mini Moth Orchid",
		"water_needed": 3,
		"sun_needed": 1,
		"flower_count": 5,
		"petals_per_flower": 2,
		"description": "Loves humidity and gentle shade",
		"color": Color(0.88, 0.68, 0.86),
		"textures": {
			"seedling": "res://assets/art/plants/plant_anggrek_1.png",
			"growing": "res://assets/art/plants/plant_anggrek_2.png",
			"bloomed": "res://assets/art/plants/plant_anggrek_3.png"
		}
	},
	"lavender": {
		"id": "lavender",
		"name": "Lavender",
		"water_needed": 2,
		"sun_needed": 2,
		"flower_count": 5,
		"petals_per_flower": 2,
		"description": "Balanced water and sunlight needs",
		"color": Color(0.64, 0.55, 0.84),
		"textures": {
			"seedling": "res://assets/art/plants/plant_lavender_1.png",
			"growing": "res://assets/art/plants/plant_lavender_2.png",
			"bloomed": "res://assets/art/plants/plant_lavender_3.png"
		}
	},
	"jasmine": {
		"id": "jasmine",
		"name": "Jasmine",
		"water_needed": 2,
		"sun_needed": 3,
		"flower_count": 16,
		"petals_per_flower": 1,
		"description": "Needs extra sunlight to bloom",
		"color": Color(0.95, 0.94, 0.82),
		"textures": {
			"seedling": "res://assets/art/plants/plant_melati_1.png",
			"growing": "res://assets/art/plants/plant_melati_2.png",
			"bloomed": "res://assets/art/plants/plant_melati_3.png"
		}
	},
	"violet": {
		"id": "violet",
		"name": "African Violet",
		"water_needed": 3,
		"sun_needed": 2,
		"flower_count": 9,
		"petals_per_flower": 2,
		"description": "Thrives with extra moisture",
		"color": Color(0.55, 0.42, 0.78),
		"textures": {
			"seedling": "res://assets/art/plants/plant_violet_1.png",
			"growing": "res://assets/art/plants/plant_violet_2.png",
			"bloomed": "res://assets/art/plants/plant_violet_3.png"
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
		"name": "Classic Terracotta Pot",
		"price": 0,
		"description": "5 free pots at the start",
		"color": Color(0.78, 0.45, 0.33),
		"texture": "res://assets/art/pots/pot_terakota.png"
	},
	"ceramic_white": {
		"id": "ceramic_white",
		"name": "Minimalist Cream Ceramic Pot",
		"price": 10,
		"description": "Tier 2",
		"color": Color(0.93, 0.92, 0.89),
		"texture": "res://assets/art/pots/pot_keramik.png"
	},
	"vintage_teacup": {
		"id": "vintage_teacup",
		"name": "Vintage Teacup Pot",
		"price": 25,
		"description": "Tier 3",
		"color": Color(0.85, 0.76, 0.65),
		"texture": "res://assets/art/pots/pot_vintage.png"
	},
	"rattan_knit": {
		"id": "rattan_knit",
		"name": "Woven Rattan Pot",
		"price": 40,
		"description": "Tier 4",
		"color": Color(0.76, 0.62, 0.44),
		"texture": "res://assets/art/pots/pot_rotan.png"
	},
	"pastel_cat": {
		"id": "pastel_cat",
		"name": "Pastel Cat Pot",
		"price": 60,
		"description": "Tier 5",
		"color": Color(0.94, 0.78, 0.80),
		"texture": "res://assets/art/pots/pot_kucing.png"
	}
}

const NURSERY_TILES: Dictionary = {
	2: {
		"level": 2,
		"name": "Seed",
		"color": Color(0.86, 0.80, 0.70),
		"texture": "res://assets/art/tiles/tile_nursery_2.png"
	},
	4: {
		"level": 4,
		"name": "Sprout",
		"color": Color(0.78, 0.85, 0.68),
		"texture": "res://assets/art/tiles/tile_nursery_4.png"
	},
	8: {
		"level": 8,
		"name": "Tiny Shoot",
		"color": Color(0.66, 0.82, 0.62),
		"texture": "res://assets/art/tiles/tile_nursery_8.png"
	},
	16: {
		"level": 16,
		"name": "Leafy Stem",
		"color": Color(0.54, 0.76, 0.54),
		"texture": "res://assets/art/tiles/tile_nursery_16.png"
	},
	32: {
		"level": 32,
		"name": "Budding Plant",
		"color": Color(0.45, 0.70, 0.50),
		"texture": "res://assets/art/tiles/tile_nursery_32.png"
	},
	64: {
		"level": 64,
		"name": "Ready Seedling",
		"color": Color(0.35, 0.64, 0.44),
		"texture": "res://assets/art/tiles/tile_nursery_64.png"
	}
}

const WEATHER_WATER_TILES: Dictionary = {
	2: {
		"level": 2,
		"name": "Dew",
		"color": Color(0.82, 0.90, 0.96),
		"texture": "res://assets/art/tiles/tile_water_2.png"
	},
	4: {
		"level": 4,
		"name": "Water Drop",
		"color": Color(0.70, 0.84, 0.94),
		"texture": "res://assets/art/tiles/tile_water_4.png"
	},
	8: {
		"level": 8,
		"name": "Water Cup",
		"color": Color(0.58, 0.76, 0.92),
		"texture": "res://assets/art/tiles/tile_water_8.png"
	},
	16: {
		"level": 16,
		"name": "Mini Watering Can",
		"color": Color(0.46, 0.68, 0.88),
		"texture": "res://assets/art/tiles/tile_water_16.png"
	},
	32: {
		"level": 32,
		"name": "Rain Cloud",
		"color": Color(0.36, 0.58, 0.84),
		"texture": "res://assets/art/tiles/tile_water_32.png"
	}
}

const WEATHER_SUN_TILES: Dictionary = {
	2: {
		"level": 2,
		"name": "Light Spark",
		"color": Color(0.98, 0.93, 0.76),
		"texture": "res://assets/art/tiles/tile_sun_2.png"
	},
	4: {
		"level": 4,
		"name": "Warm Ray",
		"color": Color(0.98, 0.88, 0.64),
		"texture": "res://assets/art/tiles/tile_sun_4.png"
	},
	8: {
		"level": 8,
		"name": "Solar Orb",
		"color": Color(0.96, 0.80, 0.50),
		"texture": "res://assets/art/tiles/tile_sun_8.png"
	},
	16: {
		"level": 16,
		"name": "Grow Lamp",
		"color": Color(0.95, 0.72, 0.38),
		"texture": "res://assets/art/tiles/tile_sun_16.png"
	},
	32: {
		"level": 32,
		"name": "Full Sun",
		"color": Color(0.94, 0.62, 0.28),
		"texture": "res://assets/art/tiles/tile_sun_32.png"
	}
}

const UI_TEXTURES: Dictionary = {
	"dewdrop": "res://assets/art/ui/icon_dewdrop.png",
	"petal": "res://assets/art/ui/icon_petal.png",
	"switch_screen": "res://assets/art/ui/icon_switch_screen.png",
	"shop": "res://assets/art/ui/icon_shop.png",
	"catalog": "res://assets/art/ui/icon_catalog.png",
	"settings": "res://assets/art/ui/icon_settings.png",
	"inventory": "res://assets/art/ui/icon_inventory.png",
	"day": "res://assets/art/ui/icon_day.png",
	"night": "res://assets/art/ui/icon_night.png",
	"card_weather": "res://assets/art/ui/ui_card_weather.png",
	"panel_hud_topleft": "res://assets/art/ui/ui_panel_hud_topleft.png",
	"panel_shelf_bottom": "res://assets/art/ui/ui_panel_shelf_bottom.png",
	"panel_sidebar_puzzle": "res://assets/art/ui/ui_panel_sidebar_puzzle.png",
	"title_game": "res://assets/art/ui/title_game.png"
}

const ENVIRONMENT_TEXTURES: Dictionary = {
	"window_frame": "res://assets/art/environment/window_frame.png",
	"sky_day": "res://assets/art/environment/sky_day.png",
	"sky_night": "res://assets/art/environment/sky_night.png",
	"bg_puzzle_desk": "res://assets/art/environment/bg_puzzle_desk.png",
	"bg_home_screen": "res://assets/art/environment/bg_home_screen.png"
}

var _texture_cache: Dictionary = {}

func get_plant_data(species_id: String) -> Dictionary:
	return PLANTS.get(species_id, {})

func get_bloom_flower_count(species_id: String) -> int:
	var p_data: Dictionary = get_plant_data(species_id)
	return maxi(1, int(p_data.get("flower_count", 1)))

func get_bloom_sell_reward(species_id: String) -> int:
	var p_data: Dictionary = get_plant_data(species_id)
	var flowers: int = maxi(1, int(p_data.get("flower_count", 1)))
	var per_flower: int = maxi(1, int(p_data.get("petals_per_flower", 1)))
	return flowers * per_flower

func get_pot_data(pot_id: String) -> Dictionary:
	return POTS.get(pot_id, {})

func get_random_plant_species() -> String:
	var idx: int = randi() % PLANT_ORDER.size()
	return PLANT_ORDER[idx]

func load_texture_safe(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _texture_cache.has(res_path):
		return _texture_cache[res_path] as Texture2D
	if ResourceLoader.exists(res_path):
		var tex: Texture2D = load(res_path) as Texture2D
		if tex != null:
			_texture_cache[res_path] = tex
			return tex
	return null

func get_plant_stage_texture(species_id: String, stage_key: String) -> Texture2D:
	var p_data: Dictionary = get_plant_data(species_id)
	var tex_dict: Dictionary = p_data.get("textures", {})
	var path: String = str(tex_dict.get(stage_key, ""))
	return load_texture_safe(path)

func get_pot_texture(pot_id: String) -> Texture2D:
	var pot_data: Dictionary = get_pot_data(pot_id)
	var path: String = str(pot_data.get("texture", ""))
	return load_texture_safe(path)

func get_tile_texture(mode: String, level: int) -> Texture2D:
	var data: Dictionary = {}
	if mode == "nursery":
		data = NURSERY_TILES.get(level, {})
	elif mode == "water":
		data = WEATHER_WATER_TILES.get(level, {})
	elif mode == "sun":
		data = WEATHER_SUN_TILES.get(level, {})
	return load_texture_safe(str(data.get("texture", "")))

func get_ui_texture(key: String) -> Texture2D:
	return load_texture_safe(str(UI_TEXTURES.get(key, "")))

func get_environment_texture(key: String) -> Texture2D:
	return load_texture_safe(str(ENVIRONMENT_TEXTURES.get(key, "")))
