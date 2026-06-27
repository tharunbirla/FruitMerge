class_name GameGlobals

# Fruit details: texture path, radius, scale, mass, score, name, particle_color
const FRUIT_DATA = {
	0: {
		"name": "Strawberry",
		"texture": "res://models/strawberry.png",
		"radius": 20.0,
		"scale": 0.07,
		"mass": 1.0,
		"score": 1,
		"color": Color(0.9, 0.1, 0.2) # Red
	},
	1: {
		"name": "Blackberry",
		"texture": "res://models/black-berry-light.png",
		"radius": 28.0,
		"scale": 0.11,
		"mass": 2.0,
		"score": 3,
		"color": Color(0.3, 0.1, 0.5) # Purple/Black
	},
	2: {
		"name": "Plum",
		"texture": "res://models/plum.png",
		"radius": 38.0,
		"scale": 0.11,
		"mass": 4.0,
		"score": 6,
		"color": Color(0.5, 0.1, 0.4) # Dark violet
	},
	3: {
		"name": "Lemon",
		"texture": "res://models/lemon.png",
		"radius": 48.0,
		"scale": 0.11,
		"mass": 7.0,
		"score": 10,
		"color": Color(0.9, 0.9, 0.1) # Yellow
	},
	4: {
		"name": "Orange",
		"texture": "res://models/orange.png",
		"radius": 60.0,
		"scale": 0.14,
		"mass": 11.0,
		"score": 15,
		"color": Color(1.0, 0.5, 0.0) # Orange
	},
	5: {
		"name": "Apple",
		"texture": "res://models/red-apple.png",
		"radius": 74.0,
		"scale": 0.17,
		"mass": 16.0,
		"score": 21,
		"color": Color(0.8, 0.05, 0.1) # Bright Red
	},
	6: {
		"name": "Pear",
		"texture": "res://models/pear.png",
		"radius": 90.0,
		"scale": 0.18,
		"mass": 22.0,
		"score": 28,
		"color": Color(0.7, 0.8, 0.2) # Greenish Yellow
	},
	7: {
		"name": "Peach",
		"texture": "res://models/peach.png",
		"radius": 108.0,
		"scale": 0.31,
		"mass": 30.0,
		"score": 36,
		"color": Color(1.0, 0.6, 0.5) # Peach Pink
	},
	8: {
		"name": "Watermelon",
		"texture": "res://models/watermelon.png",
		"radius": 128.0,
		"scale": 0.28,
		"mass": 42.0,
		"score": 45,
		"color": Color(0.1, 0.7, 0.2) # Green
	}
}

const MAX_LEVEL = 8
const SPAWN_MAX_LEVEL = 4 # Max level fruit that can spawn in the dropper (0 to 4)

# Score Save File
const SAVE_PATH = "user://highscore.save"
