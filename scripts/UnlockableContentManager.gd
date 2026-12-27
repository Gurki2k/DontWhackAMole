class_name UnlockableContentManager
extends RefCounted

var UnlockedContent: Array[UnlockableContent] = [
	UnlockableContent.new(0, "Cowboy Hat", "It's a regular ol' cowboy hat!", false, ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy.png"), ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy_hat.tscn"), 50),
	UnlockableContent.new(1, "Cat Ears", "Please no.", false, ResourceLoader.load("res://assets/hats/cat_ears_hat_1/catears.png"), ResourceLoader.load("res://assets/hats/cat_ears_hat_1/cat_ears.tscn"), 100),
	UnlockableContent.new(2, "Monocle", "How dapper!", false, ResourceLoader.load("res://assets/hats/monocle_hat_1/monocle.png"), ResourceLoader.load("res://assets/hats/monocle_hat_1/monocle_hat.tscn"), 150),
	UnlockableContent.new(3, "Astronaut Hat", "Houston, we have a problem.", false, ResourceLoader.load("res://assets/hats/astronaut_hat_1/astro.png"), ResourceLoader.load("res://assets/hats/astronaut_hat_1/astronaut_hat.tscn"), 250),
	# Cowboy tiers. Ids are saved on the server, only add to the end.
	UnlockableContent.new(4, "Snakeskin", "No snakes were asked.", false, ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy.png"), ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy_snake.tscn"), 100, 0),
	UnlockableContent.new(5, "Solid Gold", "Heavy is the head.", false, ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy.png"), ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy_gold.tscn"), 250, 4),
	UnlockableContent.new(6, "Neon Sign", "Open 24 hours. Mostly.", false, ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy.png"), ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy_neon.tscn"), 600, 5),
	UnlockableContent.new(7, "Outlaw Inferno", "Wanted: a bucket of water.", false, ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy.png"), ResourceLoader.load("res://assets/hats/cowboy_hat_1/cowboy_inferno.tscn"), 1500, 6),
	# Cat Ears tiers
	UnlockableContent.new(8, "Tiger", "Grrreat. Legally distinct.", false, ResourceLoader.load("res://assets/hats/cat_ears_hat_1/catears.png"), ResourceLoader.load("res://assets/hats/cat_ears_hat_1/cat_tiger.tscn"), 200, 1),
	UnlockableContent.new(9, "Cyber Kitty", "Nine lives, all backed up.", false, ResourceLoader.load("res://assets/hats/cat_ears_hat_1/catears.png"), ResourceLoader.load("res://assets/hats/cat_ears_hat_1/cat_cyber.tscn"), 400, 8),
	UnlockableContent.new(10, "Ghost Cat", "Used up all nine.", false, ResourceLoader.load("res://assets/hats/cat_ears_hat_1/catears.png"), ResourceLoader.load("res://assets/hats/cat_ears_hat_1/cat_ghost.tscn"), 900, 9),
	UnlockableContent.new(11, "Galaxy Cat", "Knocks planets off tables.", false, ResourceLoader.load("res://assets/hats/cat_ears_hat_1/catears.png"), ResourceLoader.load("res://assets/hats/cat_ears_hat_1/cat_galaxy.tscn"), 2000, 10),
	# Monocle tiers
	UnlockableContent.new(12, "Rose Gold", "How dapper, but pink.", false, ResourceLoader.load("res://assets/hats/monocle_hat_1/monocle.png"), ResourceLoader.load("res://assets/hats/monocle_hat_1/glasses_rose.tscn"), 300, 2),
	UnlockableContent.new(13, "Hypno Specs", "You will not whack the mole.", false, ResourceLoader.load("res://assets/hats/monocle_hat_1/monocle.png"), ResourceLoader.load("res://assets/hats/monocle_hat_1/glasses_hypno.tscn"), 600, 12),
	UnlockableContent.new(14, "X-Ray Specs", "There is a bone in there.", false, ResourceLoader.load("res://assets/hats/monocle_hat_1/monocle.png"), ResourceLoader.load("res://assets/hats/monocle_hat_1/glasses_xray.tscn"), 1100, 13),
	UnlockableContent.new(15, "All-Seeing", "It saw the mallet coming.", false, ResourceLoader.load("res://assets/hats/monocle_hat_1/monocle.png"), ResourceLoader.load("res://assets/hats/monocle_hat_1/glasses_eye.tscn"), 2500, 14),
	# Astronaut tiers
	UnlockableContent.new(16, "Mars Dust", "Gets everywhere.", false, ResourceLoader.load("res://assets/hats/astronaut_hat_1/astro.png"), ResourceLoader.load("res://assets/hats/astronaut_hat_1/helmet_mars.tscn"), 400, 3),
	UnlockableContent.new(17, "Hologram", "Offers no protection.", false, ResourceLoader.load("res://assets/hats/astronaut_hat_1/astro.png"), ResourceLoader.load("res://assets/hats/astronaut_hat_1/helmet_holo.tscn"), 750, 16),
	UnlockableContent.new(18, "Plasma", "Do not lick.", false, ResourceLoader.load("res://assets/hats/astronaut_hat_1/astro.png"), ResourceLoader.load("res://assets/hats/astronaut_hat_1/helmet_plasma.tscn"), 1350, 17),
	UnlockableContent.new(19, "Black Hole", "Light can't escape. Can you?", false, ResourceLoader.load("res://assets/hats/astronaut_hat_1/astro.png"), ResourceLoader.load("res://assets/hats/astronaut_hat_1/helmet_blackhole.tscn"), 3000, 18),
]
