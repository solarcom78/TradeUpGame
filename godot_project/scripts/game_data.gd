extends Node
## Master database of Sunnybrook Elementary trade items, NPCs, preferences, and valuation math.

const TIER_NAMES := {
	1: "Common",
	2: "Uncommon",
	3: "Rare",
	4: "Epic",
	5: "Legendary",
	6: "Mythic",
}

const TIER_COLORS := {
	1: Color("#7D8A96"),
	2: Color("#3A9B78"),
	3: Color("#3278C8"),
	4: Color("#8C4EC4"),
	5: Color("#E29A24"),
	6: Color("#E64A32"),
}

const GROUP_COLORS := {
	"Student": Color("#2A9D8F"),
	"Teacher": Color("#E08E2B"),
	"Administrator": Color("#A82C3C"),
	"Staff": Color("#3D8A56"),
}

var ITEMS: Dictionary = {}
var NPCS: Dictionary = {}
var MISSIONS: Array[Dictionary] = []


func _ready() -> void:
	_init_items()
	_init_npcs()
	_init_missions()


func _add_item(id: String, display_name: String, tier: int, value: int, category: String, desc: String) -> void:
	ITEMS[id] = {
		"id": id,
		"name": display_name,
		"tier": tier,
		"value": value,
		"category": category,
		"desc": desc,
		"model": "res://assets/models/items/%s.glb" % id,
		"tier_name": TIER_NAMES[tier],
		"tier_color": TIER_COLORS[tier],
	}


func _init_items() -> void:
	# Tier 1: Common (3 - 6)
	_add_item("red_paperclip", "Red Paperclip", 1, 3, "Stationery",
		"A glossy crimson paperclip. Legend says someone once traded one of these for a house.")
	_add_item("neon_eraser", "Dual-Tone Neon Eraser", 1, 5, "Stationery",
		"Pink side erases pencil. Cyan side supposedly erases ink (and sometimes the paper too).")
	_add_item("origami_crane", "Origami Crane", 1, 5, "Art",
		"Precision-folded from shimmering coral craft paper. Crisp creases, zero glue.")
	_add_item("friendship_bracelet", "Woven Bracelet", 1, 6, "Collectibles",
		"Five-strand braided yarn with real cedar beads. High social currency at recess.")
	_add_item("pudding_cup", "Choco-Swirl Pudding", 1, 6, "Snacks",
		"Unopened double-swirl pudding cup with a red tasting spoon. Cafeteria gold.")

	# Tier 2: Uncommon (10 - 16)
	_add_item("prism_markers", "24-Color Prism Markers", 2, 10, "Art",
		"Every cap clicks tight and not a single tip is frayed. Every artist's dream set.")
	_add_item("marble_bag", "Velvet Marble Pouch", 2, 10, "Collectibles",
		"Drawstring pouch rattling with swirled cat's-eye glass marbles.")
	_add_item("gold_star_roll", "Gold Star Sticker Roll", 2, 10, "School Spirit",
		"An entire uncut roll of metallic teacher-grade foil stars. Unlimited power.")
	_add_item("coffee_mug", "Ceramic '#1 Office' Mug", 2, 13, "Snacks",
		"Glazed teal ceramic mug with a gold rim. Keeps cocoa or espresso piping hot.")
	_add_item("cinnamon_roll", "Secret Cinnamon Roll", 2, 15, "Snacks",
		"Chef Rosa's legendary warm frosted spiral roll. Only baked on Fridays.")
	_add_item("vip_hall_pass", "Brass-Trimmed VIP Pass", 2, 15, "School Spirit",
		"Official oak hall pass on a royal-blue lanyard. Grants total hallway immunity.")

	# Tier 3: Rare (22 - 34)
	_add_item("desk_plant", "Terracotta Desk Plant", 3, 22, "School Spirit",
		"Lush miniature indoor plant in a glazed pot. Instant calm for any busy desk.")
	_add_item("foil_dino_card", "Holographic Dino Card", 3, 24, "Collectibles",
		"Mint-condition 1st-edition Holo T-Rex sealed in a rigid collector sleeve.")
	_add_item("solar_calculator", "Solar Pocket Calculator", 3, 24, "Gadgets",
		"Clicky retro-modern calculator powered purely by classroom window sunlight.")
	_add_item("deluxe_yoyo", "Anodized Pro Yo-Yo", 3, 26, "Collectibles",
		"Ball-bearing cobalt-and-gold aluminum yo-yo. Sleeps for a full minute.")
	_add_item("first_aid_tin", "Vintage First-Aid Tin", 3, 28, "Prestige",
		"Enamel cream-and-crimson collector's tin with chrome clasps. Spotless condition.")
	_add_item("signed_kickball", "Signed Recess Kickball", 3, 28, "Sports",
		"Official tournament red rubber kickball autographed by the 5th-grade champs.")
	_add_item("star_map", "Glow-in-the-Dark Star Map", 3, 30, "Books",
		"Rolled midnight-blue celestial chart whose constellations shimmer in the dark.")
	_add_item("stamp_kit", "Executive Brass Stamp Kit", 3, 30, "Stationery",
		"Turned hardwood rubber stamp paired with a crimson velvet ink tin.")
	_add_item("referee_whistle", "Chrome Referee Whistle", 3, 34, "Sports",
		"Mirror-finished steel pea whistle. One blast can freeze the entire playground.")

	# Tier 4: Epic (48 - 78)
	_add_item("adventure_novel", "1st-Edition Adventure Novel", 4, 48, "Books",
		"Clothbound collector's edition with gilded page edges and silk ribbon bookmark.")
	_add_item("pro_stopwatch", "Precision Split Stopwatch", 4, 54, "Sports",
		"Chrome athletic chronometer accurate to a hundredth of a second.")
	_add_item("magnifying_glass", "Brass Magnifying Glass", 4, 56, "Prestige",
		"Turned mahogany handle with polished brass bezel and crystal-clear lens.")
	_add_item("walkie_talkie", "Dual-Band Walkie-Talkie", 4, 64, "Gadgets",
		"Heavy-duty school radio with crisp reception from the cafeteria to the roof.")
	_add_item("master_keychain", "Custodian's Brass Keyring", 4, 76, "Gadgets",
		"Heavy brass ring jingling with vintage keys (strictly ceremonial — mostly).")
	_add_item("retro_handheld", "Retro Pocket Console", 4, 78, "Gadgets",
		"Translucent violet classic handheld with crisp pixel display and clicky D-pad.")

	# Tier 5: Legendary (86 - 150)
	_add_item("golden_lunch_pass", "Golden Ticket Lunch Pass", 5, 86, "Snacks",
		"Engraved solid-gold cafeteria VIP ticket: free dessert & front-of-line forever!")
	_add_item("antique_globe", "Antique Brass Desk Globe", 5, 125, "Prestige",
		"Turned walnut base and engraved brass meridian cradling a vintage ocean globe.")
	_add_item("golden_fountain_pen", "24k Gold Fountain Pen", 5, 150, "Prestige",
		"Ebony lacquer and gleaming gold nib resting in a crimson velvet case.")

	# Tier 6: Mythic Grand Prize (250)
	_add_item("school_trophy", "1985 Golden Owl Trophy", 6, 250, "Prestige",
		"The crown jewel of Sunnybrook Elementary! Gleaming gold chalice on tiered mahogany.")

	# Exclusive Mission Reward Items (Tier 4 & Tier 5)
	_add_item("golden_compass", "Golden Owl Compass", 4, 68, "Prestige",
		"Engraved brass pocket compass awarded by Mr. Finch to Sunnybrook's sharpest explorers.")
	_add_item("mystery_lunchbox", "Vintage Collector's Lunchbox", 4, 72, "Collectibles",
		"Glossy retro tin lunchbox with a gleaming gold Owl crest. Chef Rosa's secret prize.")
	_add_item("principal_medal", "Honor Roll Gold Medallion", 5, 115, "School Spirit",
		"Draped in school teal-and-crimson ribbon. Awarded by Ms. Maple for mastering school economics.")
	_add_item("rainbow_crystal", "Science Fair Prism Crystal", 5, 140, "Art",
		"Multi-faceted shimmering quartz cluster on a brass stand. Gus's proudest lost-and-found treasure.")


func _add_npc(cfg: Dictionary) -> void:
	cfg["model"] = "res://assets/models/characters/%s.glb" % cfg["id"]
	cfg["group_color"] = GROUP_COLORS[cfg["group"]]
	if not cfg.has("locked_trades"):
		cfg["locked_trades"] = {}
	NPCS[cfg["id"]] = cfg


func _init_npcs() -> void:
	# ===================== STUDENTS (5) =====================
	_add_npc({
		"id": "npc_leo",
		"name": "Leo",
		"role": "5th Grade Collector",
		"group": "Student",
		"room": "Classroom 101",
		"pos": Vector3(-7.6, 0.0, -5.8),
		"rot_y": deg_to_rad(25.0),
		"loved": ["Collectibles", "Gadgets"],
		"disliked": ["Books"],
		"wishlist": "red_paperclip",
		"items": ["neon_eraser", "friendship_bracelet", "foil_dino_card"],
		"haggle_weakness": "rarity",
		"greeting": "Yo! Doing the Paperclip-to-Trophy challenge? Wait—is that an actual glossy Red Paperclip?! Let's talk trades!",
		"rumor": "Tip: Maya's totally obsessed with art supplies and crisp stationery—especially a Dual-Tone Neon Eraser.",
		"accept": "Sick trade! You've got serious deal-making skills.",
		"reject": "Nah, I'd be taking an L on that trade. Bump the value or offer something I'm hyped about!",
	})

	_add_npc({
		"id": "npc_maya",
		"name": "Maya",
		"role": "Class Artist",
		"group": "Student",
		"room": "Classroom 101",
		"pos": Vector3(-11.8, 0.0, -8.5),
		"rot_y": deg_to_rad(130.0),
		"loved": ["Art", "Stationery"],
		"disliked": ["Sports"],
		"wishlist": "neon_eraser",
		"items": ["origami_crane", "prism_markers"],
		"haggle_weakness": "passion",
		"greeting": "Hey! Just sketching ideas for the art fair. Got any neat stationery or craft pieces to trade?",
		"rumor": "Word is Chef Rosa loves colorful artwork and markers—she might even trade one of her famous cinnamon rolls!",
		"accept": "Ooh, I love this! Pleasure doing business with you!",
		"reject": "Hmm, that doesn't quite feel fair for my art gear. Try matching what I love!",
	})

	_add_npc({
		"id": "npc_toby",
		"name": "Toby",
		"role": "Snack Strategist",
		"group": "Student",
		"room": "Cafeteria",
		"pos": Vector3(-7.4, 0.0, 6.2),
		"rot_y": deg_to_rad(-25.0),
		"loved": ["Snacks", "Gadgets"],
		"disliked": ["Stationery"],
		"wishlist": "marble_bag",
		"items": ["pudding_cup", "marble_bag"],
		"haggle_weakness": "charm",
		"greeting": "Welcome to the lunchroom exchange! Snacks, marbles, gadgets—if it's cool, I'm trading.",
		"rumor": "Psst! Gus the custodian is a total sucker for Chef Rosa's Secret Cinnamon Roll.",
		"accept": "Boom! Best lunch period trade all week!",
		"reject": "Whoa, hold up—that's a little light for me. Got any tasty snacks or rare collectibles?",
	})

	_add_npc({
		"id": "npc_chloe",
		"name": "Chloe",
		"role": "Recess Captain",
		"group": "Student",
		"room": "Sunny Courtyard",
		"pos": Vector3(8.5, 0.0, 7.2),
		"rot_y": deg_to_rad(-130.0),
		"loved": ["Sports", "Collectibles"],
		"disliked": ["Books"],
		"wishlist": "foil_dino_card",
		"items": ["signed_kickball"],
		"haggle_weakness": "rarity",
		"greeting": "Awesome day out in the courtyard! Want to shoot hoops, or are you here to make a bold trade?",
		"rumor": "Coach Rivera is always hunting for authentic sports gear—he'd go wild for a Signed Recess Kickball!",
		"accept": "Score! That's a championship-level swap!",
		"reject": "Not quite enough to beat my defense! Bring something rare or sporty.",
	})

	_add_npc({
		"id": "npc_sam",
		"name": "Sam",
		"role": "Library Tech Whiz",
		"group": "Student",
		"room": "Library Nook",
		"pos": Vector3(-1.4, 0.0, -7.8),
		"rot_y": deg_to_rad(155.0),
		"loved": ["Books", "Gadgets"],
		"disliked": ["Snacks"],
		"wishlist": "adventure_novel",
		"items": ["star_map", "retro_handheld"],
		"haggle_weakness": "passion",
		"greeting": "Hey! According to my calculations, trading smartly by category multipliers beats raw luck every time.",
		"rumor": "Mr. Finch would practically trade his best antique books for a Glow-in-the-Dark Star Map!",
		"accept": "Mathematically optimal! I'll happily accept that trade.",
		"reject": "My calculations show a value deficit. Try offering Books or Gadgets—I value those way higher!",
	})

	# ===================== TEACHERS (3) =====================
	_add_npc({
		"id": "npc_maple",
		"name": "Ms. Maple",
		"role": "5th Grade Teacher",
		"group": "Teacher",
		"room": "Classroom 101",
		"pos": Vector3(-9.2, 0.0, -9.8),
		"rot_y": deg_to_rad(180.0),
		"loved": ["Art", "School Spirit"],
		"disliked": ["Gadgets"],
		"wishlist": "golden_lunch_pass",
		"items": ["gold_star_roll", "antique_globe"],
		"locked_trades": {
			"antique_globe": {
				"required_item": "golden_lunch_pass",
				"reason": "Only the legendary Golden Ticket Lunch Pass could convince me to part with my Antique Globe!",
			},
		},
		"haggle_weakness": "passion",
		"greeting": "Good morning! Teaching practical economics through trading? I love the initiative—let's see what you have.",
		"rumor": "Principal Vance has admired my Antique Brass Desk Globe for years... though I'd only part with it for something truly golden!",
		"accept": "A+ negotiation! You've earned every bit of this trade.",
		"reject": "A thoughtful offer, but let's check the value math again—try bringing Art or School Spirit items!",
	})

	_add_npc({
		"id": "npc_finch",
		"name": "Mr. Finch",
		"role": "Head Librarian",
		"group": "Teacher",
		"room": "Library Nook",
		"pos": Vector3(1.5, 0.0, -8.8),
		"rot_y": deg_to_rad(-145.0),
		"loved": ["Books", "Prestige"],
		"disliked": ["Sports"],
		"wishlist": "star_map",
		"items": ["adventure_novel", "magnifying_glass"],
		"haggle_weakness": "rarity",
		"greeting": "Ah, welcome to the Library Nook! Keep your voice mellow, but feel free to make bold offers.",
		"rumor": "Sam over there has been trying to find a 1st-Edition Adventure Novel—he might even trade his Retro Pocket Console for it!",
		"accept": "Splendid! A truly cultured exchange.",
		"reject": "I'm afraid that falls a chapter short of a fair deal. Books and Prestigious curios catch my eye!",
	})

	_add_npc({
		"id": "npc_rivera",
		"name": "Coach Rivera",
		"role": "P.E. Teacher",
		"group": "Teacher",
		"room": "Sunny Courtyard",
		"pos": Vector3(12.2, 0.0, 6.4),
		"rot_y": deg_to_rad(-115.0),
		"loved": ["Sports", "Snacks"],
		"disliked": ["Stationery"],
		"wishlist": "signed_kickball",
		"items": ["referee_whistle", "pro_stopwatch"],
		"haggle_weakness": "charm",
		"greeting": "Hustle up! Great trading takes energy, timing, and knowing your teammate's strengths!",
		"rumor": "Vice Principal Grant secretly loves high-tech Gadgets and official school Prestige items.",
		"accept": "Now THAT'S teamwork! Deal sealed!",
		"reject": "Gotta bring more hustle than that! Sports gear or great snacks will get my attention.",
	})

	# ===================== ADMINISTRATORS (3) =====================
	_add_npc({
		"id": "npc_vance",
		"name": "Principal Vance",
		"role": "School Principal",
		"group": "Administrator",
		"room": "Principal's Office",
		"pos": Vector3(11.4, 0.0, -8.5),
		"rot_y": deg_to_rad(-165.0),
		"loved": ["Prestige", "School Spirit"],
		"disliked": ["Snacks"],
		"wishlist": "antique_globe",
		"items": ["golden_fountain_pen", "school_trophy"],
		"locked_trades": {
			"school_trophy": {
				"required_item": "antique_globe",
				"reason": "The 1985 Golden Owl Trophy can only be traded for Ms. Maple's Antique Brass Desk Globe!",
			},
		},
		"haggle_weakness": "rarity",
		"greeting": "Ah, our enterprising 5th grader! Eyeing the 1985 Golden Owl Trophy? Impress me with an extraordinary trade.",
		"rumor": "Only the finest Prestigious heirloom—like Ms. Maple's Antique Brass Desk Globe—could rival my office collection.",
		"accept": "Remarkable! Sunnybrook has never seen a sharper young negotiator.",
		"reject": "An ambitious proposal, but the Principal's collection demands true Prestige or a legendary heirloom.",
	})

	_add_npc({
		"id": "npc_grant",
		"name": "VP Grant",
		"role": "Vice Principal",
		"group": "Administrator",
		"room": "Main Hallway",
		"pos": Vector3(1.8, 0.0, -1.6),
		"rot_y": deg_to_rad(-180.0),
		"loved": ["Gadgets", "Prestige"],
		"disliked": ["Art"],
		"wishlist": "vip_hall_pass",
		"items": ["deluxe_yoyo", "walkie_talkie"],
		"locked_trades": {
			"walkie_talkie": {
				"required_item": "vip_hall_pass",
				"reason": "Official hallway gear only—bring me a Brass-Trimmed VIP Pass!",
			},
		},
		"haggle_weakness": "rarity",
		"greeting": "Walking—not running—in my hallway, good. Yes, I confiscate... I mean, 'collect' rare items. Want to trade?",
		"rumor": "If you ever snag a Brass-Trimmed VIP Pass or a Custodian's Keyring, bring it straight to me.",
		"accept": "Orderly, fair, and efficient. Approved.",
		"reject": "Declined! Bring me serious Gadgets, Prestige items, or official hallway gear.",
	})

	_add_npc({
		"id": "npc_evelyn",
		"name": "Ms. Evelyn",
		"role": "Office Administrator",
		"group": "Administrator",
		"room": "Front Reception",
		"pos": Vector3(5.8, 0.0, -6.5),
		"rot_y": deg_to_rad(180.0),
		"loved": ["Stationery", "School Spirit"],
		"disliked": ["Sports"],
		"wishlist": "gold_star_roll",
		"items": ["coffee_mug", "vip_hall_pass", "stamp_kit"],
		"haggle_weakness": "charm",
		"greeting": "Welcome to the Front Office! Everything at Sunnybrook runs on organization—and the occasional clever swap.",
		"rumor": "Nurse Penny runs on caffeine—she'd trade practically anything for a nice Ceramic '#1 Office' Mug!",
		"accept": "Stamped, filed, and officially traded! Wonderful doing business.",
		"reject": "Oh, sweetie, I balance the whole school budget—you'll need a bit more value for that!",
	})

	# ===================== OTHER STAFF MEMBERS (3) =====================
	_add_npc({
		"id": "npc_rosa",
		"name": "Chef Rosa",
		"role": "Head Cafeteria Chef",
		"group": "Staff",
		"room": "Cafeteria",
		"pos": Vector3(-11.5, 0.0, 9.2),
		"rot_y": deg_to_rad(0.0),
		"loved": ["Art", "Gadgets"],
		"disliked": ["Snacks"],
		"wishlist": "prism_markers",
		"items": ["cinnamon_roll", "golden_lunch_pass"],
		"locked_trades": {
			"golden_lunch_pass": {
				"required_item": "retro_handheld",
				"reason": "My nephew's birthday is tomorrow—I'll ONLY trade this for a Retro Pocket Console!",
			},
		},
		"haggle_weakness": "passion",
		"greeting": "Hola, kiddo! Smell those fresh cinnamon rolls? Bring me colorful art or cool gadgets—my nephew loves retro games!",
		"rumor": "If you find Sam's Retro Pocket Console, bring it right here—I'll trade my Golden Ticket Lunch Pass for it!",
		"accept": "Delicioso! Enjoy your treat—and tell your friends!",
		"reject": "Ay, I've got plenty of snacks already! Bring me Art supplies or a cool Gadget and we'll make a deal.",
	})

	_add_npc({
		"id": "npc_gus",
		"name": "Gus",
		"role": "Head Custodian",
		"group": "Staff",
		"room": "Custodian's Corner",
		"pos": Vector3(2.2, 0.0, 6.8),
		"rot_y": deg_to_rad(-160.0),
		"loved": ["Snacks", "Gadgets"],
		"disliked": ["Art"],
		"wishlist": "cinnamon_roll",
		"items": ["solar_calculator", "master_keychain"],
		"haggle_weakness": "charm",
		"greeting": "Hey there, pal! You find all sorts of treasures sweeping these halls. Care to make a trade?",
		"rumor": "Between us, a warm Secret Cinnamon Roll from Chef Rosa is worth double to me—and a Walkie-Talkie is always handy!",
		"accept": "Ha! Now that's a solid trade. Take good care of it!",
		"reject": "Heh, nice try, kid! Toss in a good Snack or Gadget and you'll have my ear.",
	})

	_add_npc({
		"id": "npc_penny",
		"name": "Nurse Penny",
		"role": "School Nurse",
		"group": "Staff",
		"room": "Main Hallway",
		"pos": Vector3(-3.8, 0.0, 1.4),
		"rot_y": deg_to_rad(15.0),
		"loved": ["Snacks", "Books"],
		"disliked": ["Sports"],
		"wishlist": "coffee_mug",
		"items": ["desk_plant", "first_aid_tin"],
		"haggle_weakness": "charm",
		"greeting": "Hi there! Feeling healthy? No ice pack needed today—just here for a friendly trade?",
		"rumor": "Ms. Evelyn at Reception loves Gold Star Sticker Rolls, and Ms. Maple adores cozy plants for her classroom!",
		"accept": "Just what the nurse ordered! Happy trading!",
		"reject": "Hmm, let's keep things balanced—I especially appreciate a good Book or cozy Snack item.",
	})


func _init_missions() -> void:
	MISSIONS.clear()
	MISSIONS.append({
		"id": "m_meet_traders",
		"giver": "Mr. Finch",
		"title": "Campus Networking",
		"desc": "Meet 6 different people across Sunnybrook Elementary.",
		"goal": 6,
		"reward_item": "golden_compass",
	})
	MISSIONS.append({
		"id": "m_find_pickups",
		"giver": "Chef Rosa",
		"title": "Hallway Treasure Hunter",
		"desc": "Pick up 4 gleaming items scattered around the school.",
		"goal": 4,
		"reward_item": "mystery_lunchbox",
	})
	MISSIONS.append({
		"id": "m_cross_groups",
		"giver": "Ms. Maple",
		"title": "All-School Negotiator",
		"desc": "Complete trades with at least 3 different school groups (Student, Teacher, Administrator, Staff).",
		"goal": 3,
		"reward_item": "principal_medal",
	})
	MISSIONS.append({
		"id": "m_locker_stash",
		"giver": "Gus",
		"title": "Locker Tycoon",
		"desc": "Store at least 2 items in your Locker #104 and reach 60+ total collection value.",
		"goal": 1,
		"reward_item": "rainbow_crystal",
	})


func get_mission_by_id(mission_id: String) -> Dictionary:
	for m: Dictionary in MISSIONS:
		if String(m["id"]) == mission_id:
			return m
	return {}


func get_locked_trade_req(npc_id: String, npc_item_id: String) -> Dictionary:
	## Returns `{}` if unlocked, or `{required_item, reason}` if this NPC requires a specific item.
	if not NPCS.has(npc_id):
		return {}
	var npc: Dictionary = NPCS[npc_id]
	var locked_var: Variant = npc.get("locked_trades", {})
	if locked_var is Dictionary:
		var locked: Dictionary = locked_var as Dictionary
		if locked.has(npc_item_id) and locked[npc_item_id] is Dictionary:
			return (locked[npc_item_id] as Dictionary).duplicate()
	return {}


func evaluate_item_for_npc(item_id: String, npc_id: String) -> Dictionary:
	## Returns detailed valuation of `item_id` when offered TO `npc_id`.
	var item: Dictionary = ITEMS[item_id]
	var npc: Dictionary = NPCS[npc_id]
	var base: float = float(item["value"])
	var mult := 1.0
	var tag := ""
	var tag_color := Color("#7C8894")

	if npc["wishlist"] == item_id:
		mult = 2.10
		tag = "WISHLIST 2.1x!"
		tag_color = Color("#E89B22")
	elif item["category"] in npc["loved"]:
		mult = 1.55
		tag = "LOVES %s 1.55x" % item["category"]
		tag_color = Color("#2D9A6E")
	elif item["category"] in npc["disliked"]:
		mult = 0.72
		tag = "Dislikes %s 0.7x" % item["category"]
		tag_color = Color("#C8524A")

	var final_val := int(round(base * mult))
	return {
		"base": int(base),
		"mult": mult,
		"value": final_val,
		"tag": tag,
		"tag_color": tag_color,
	}
