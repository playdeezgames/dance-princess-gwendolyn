package dpg

import "core:fmt"

// The rules: the original's SQLite store (SPLORR.Data and DancePrincessGwendolyn.Data) becomes
// flat arrays on one Game struct, and the Game project's classes become procedures on it.
// Orders that the database decided are kept: routes come out sorted by destination (the table's
// unique index on From and Destination), gear by slot (the unique index on Character and Slot),
// inventories in the order items were put in (row order; a REPLACE gives an item a new row).

MAX_LOCATIONS :: 260
MAX_ROUTES :: 540
MAX_CHARACTERS :: 400
MAX_ITEMS :: 4000

Location :: struct {
	type:  Location_Type,
	style: Dance_Style, // towns only
}

Route :: struct {
	type:           Location_Type, // Gravel_Road, Brick_Road or Dirt_Path
	from, to, dest: int,
}

Character :: struct {
	alive:    bool,
	type:     Character_Type,
	location: int,
	stats:    [Stat]i64,
	equip:    [Equip_Slot]int, // item index + 1; 0 is empty
}

Owner :: enum u8 {
	None,
	Character, // in a character's inventory
	Location, // on the ground
	Equipped,
}

Item :: struct {
	alive: bool,
	type:  Item_Type,
	owner: Owner,
	who:   int, // character or location index
	stamp: i64, // order within an inventory
}

Game :: struct {
	rng:            Rng,
	started:        bool,
	location_count: int,
	locations:      [MAX_LOCATIONS]Location,
	route_count:    int,
	routes:         [MAX_ROUTES]Route,
	characters:     [MAX_CHARACTERS]Character,
	items:          [MAX_ITEMS]Item,
	player:         int,
	stamp:          i64,
}

// ---------------------------------------------------------------- world creation (World.vb)

world_start :: proc(g: ^Game) {
	rng := g.rng
	g^ = {}
	g.rng = rng
	g.started = true

	// CreateTownLocations: one town per style, styles dealt at random.
	pool: [6]Dance_Style = ALL_STYLES
	pool_n := 6
	towns: [6]int
	for i in 0 ..< 6 {
		k := rng_range(&g.rng, 0, pool_n - 1)
		style := pool[k]
		for j in k ..< pool_n - 1 {
			pool[j] = pool[j + 1]
		}
		pool_n -= 1
		towns[i] = new_location(g, .Town)
		g.locations[towns[i]].style = style
	}
	capitol := new_location(g, .Capitol)
	for i in 0 ..< 6 {
		make_road(g, .Gravel_Road, towns[i], towns[(i + 1) % 6], 11)
		make_road(g, .Brick_Road, towns[i], capitol, 11)
		make_road(g, .Dirt_Path, towns[i], towns[(i + 2) % 6], 19)
	}
	for t in towns {
		new_character(g, champ_for(g.locations[t].style), t)
	}
	new_character(g, .Dance_Queen, capitol)
	g.player = new_character(g, .Gwendolyn, towns[0])
}

@(private = "file")
new_location :: proc(g: ^Game, t: Location_Type) -> int {
	i := g.location_count
	g.locations[i] = {type = t}
	g.location_count += 1
	return i
}

@(private = "file")
new_route :: proc(g: ^Game, t: Location_Type, from, to, dest: int) {
	g.routes[g.route_count] = {t, from, to, dest}
	g.route_count += 1
}

@(private = "file")
make_road :: proc(g: ^Game, t: Location_Type, from, to: int, count: int) {
	road: [19]int
	for i in 0 ..< count {
		road[i] = new_location(g, t)
	}
	new_route(g, t, from, road[0], to)
	new_route(g, t, road[0], from, from)
	new_route(g, t, road[count - 1], to, to)
	new_route(g, t, to, road[count - 1], from)
	for i in 0 ..< count - 1 {
		new_route(g, t, road[i], road[i + 1], to)
		new_route(g, t, road[i + 1], road[i], from)
	}
}

new_character :: proc(g: ^Game, t: Character_Type, location: int) -> int {
	id := -1
	for i in 0 ..< MAX_CHARACTERS {
		if !g.characters[i].alive {
			id = i
			break
		}
	}
	if id < 0 {
		return -1
	}
	c := &g.characters[id]
	c^ = {alive = true, type = t, location = location}
	info := CHARACTER_INFO[t]
	rs := RANK_STATS[info.rank]
	c.stats[.Confidence] = rs.confidence
	c.stats[.Sparkle] = rs.sparkle
	switch info.rank {
	case .Player:
		c.stats[.Enthusiasm] = 10
		pool := GWEN_SKILL_VALUES
		pool_n := len(pool)
		for s in ALL_STYLES {
			k := rng_range(&g.rng, 0, pool_n - 1)
			v := pool[k]
			for j in k ..< pool_n - 1 {
				pool[j] = pool[j + 1]
			}
			pool_n -= 1
			c.stats[style_skill(s)] = v
			c.stats[style_max_uses(s)] = GWEN_USAGE_DIVIDEND / v
			c.stats[style_uses(s)] = 0
		}
	case .N00b, .Student, .Diva, .Champ, .Queen:
		for s in ALL_STYLES {
			fav := s == info.style || info.rank == .Queen
			c.stats[style_skill(s)] = fav ? rs.fav_skill : rs.other_skill
			c.stats[style_max_uses(s)] = fav ? rs.fav_uses : rs.other_uses
			c.stats[style_uses(s)] = 0
		}
		if info.rank == .Champ {
			equip(g, id, new_item(g, trophy_for(info.style)))
		} else if info.rank == .Queen {
			equip(g, id, new_item(g, .Diamond_Tiara))
		}
	}
	return id
}

new_item :: proc(g: ^Game, t: Item_Type) -> int {
	for i in 0 ..< MAX_ITEMS {
		if !g.items[i].alive {
			g.items[i] = {alive = true, type = t}
			return i
		}
	}
	return -1
}

items_full :: proc(g: ^Game) -> bool {
	for i in 0 ..< MAX_ITEMS {
		if !g.items[i].alive {
			return false
		}
	}
	return true
}

// ---------------------------------------------------------------- statistics (Character.vb)

stat_minimum :: proc(s: Stat) -> i64 {
	#partial switch s {
	case .Ballet_Skill ..= .Tap_Dancing_Skill:
		return 4
	case .Ballet_Max_Uses ..= .Tap_Dancing_Max_Uses:
		return 1
	}
	return 0
}

stat_maximum :: proc(c: ^Character, s: Stat) -> i64 {
	#partial switch s {
	case .Anxiety:
		return c.stats[.Confidence]
	case .Ennui:
		return c.stats[.Enthusiasm]
	case .Ballet_Uses ..= .Tap_Dancing_Uses:
		return c.stats[Stat(int(s) - int(Stat.Ballet_Uses) + int(Stat.Ballet_Max_Uses))]
	case .Bollywood_Skill:
		// BollywoodSkillDescriptor.vb caps the skill at its maximum uses (QUIRKS.md).
		return c.stats[.Bollywood_Max_Uses]
	}
	return max(i64)
}

set_stat :: proc(c: ^Character, s: Stat, v: i64) {
	c.stats[s] = max(min(v, stat_maximum(c, s)), stat_minimum(s))
}

change_stat :: proc(c: ^Character, s: Stat, delta: i64) {
	set_stat(c, s, c.stats[s] + delta)
}

max_confidence :: proc(c: ^Character) -> i64 {
	return c.stats[.Confidence]
}

confidence :: proc(c: ^Character) -> i64 {
	m := c.stats[.Confidence]
	return min(max(0, m - c.stats[.Anxiety]), m)
}

max_enthusiasm :: proc(c: ^Character) -> i64 {
	return c.stats[.Enthusiasm]
}

enthusiasm :: proc(c: ^Character) -> i64 {
	m := c.stats[.Enthusiasm]
	return min(max(0, m - c.stats[.Ennui]), m)
}

total_uses :: proc(c: ^Character, s: Dance_Style) -> i64 {
	return c.stats[style_max_uses(s)]
}

remaining_uses :: proc(c: ^Character, s: Dance_Style) -> i64 {
	t := total_uses(c, s)
	return min(max(0, t - c.stats[style_uses(s)]), t)
}

dance_skill :: proc(c: ^Character, s: Dance_Style) -> i64 {
	return c.stats[style_skill(s)]
}

stat_buff :: proc(g: ^Game, c: ^Character, s: Dance_Style) -> i64 {
	total: i64
	for slot in Equip_Slot {
		if c.equip[slot] != 0 {
			total += ITEM_INFO[g.items[c.equip[slot] - 1].type].buffs[int(s) - 1]
		}
	}
	return total
}

char_name :: proc(c: ^Character) -> string {
	return CHARACTER_INFO[c.type].name
}

player :: proc(g: ^Game) -> ^Character {
	return &g.characters[g.player]
}

// ---------------------------------------------------------------- places

location_name :: proc(g: ^Game, loc: int, buf: []u8) -> string {
	l := &g.locations[loc]
	if l.type == .Town {
		return fmt.bprintf(buf, "Town of %s", STYLE_NAME[l.style])
	}
	return LOCATION_NAME[l.type]
}

// Routes out of a location, sorted by destination (the order the database gave them).
routes_from :: proc(g: ^Game, loc: int, out: []int) -> int {
	n := 0
	for i in 0 ..< g.route_count {
		if g.routes[i].from == loc && n < len(out) {
			out[n] = i
			n += 1
		}
	}
	for i in 1 ..< n {
		j := i
		for j > 0 && g.routes[out[j - 1]].dest > g.routes[out[j]].dest {
			out[j - 1], out[j] = out[j], out[j - 1]
			j -= 1
		}
	}
	return n
}

// The one rival at a location (NonPlayerCharacters.First), or -1.
rival_at :: proc(g: ^Game, loc: int) -> int {
	for i in 0 ..< MAX_CHARACTERS {
		c := &g.characters[i]
		if c.alive && i != g.player && c.location == loc {
			return i
		}
	}
	return -1
}

// Character.Location's setter: entering an empty road brings a rival (OnRefresh).
move_player :: proc(g: ^Game, route: int) {
	to := g.routes[route].to
	p := player(g)
	if to == p.location {
		return
	}
	t := g.locations[to].type
	if !location_is_settled(t) && rival_at(g, to) < 0 {
		rivals := ROAD_RIVALS[t]
		new_character(g, rivals[rng_range(&g.rng, 0, 5)], to)
	}
	p.location = to
}

// ---------------------------------------------------------------- inventories

add_to_inventory :: proc(g: ^Game, item: int, owner: Owner, who: int) {
	it := &g.items[item]
	if it.owner == .Equipped {
		c := &g.characters[it.who]
		for slot in Equip_Slot {
			if c.equip[slot] == item + 1 {
				c.equip[slot] = 0
			}
		}
	}
	g.stamp += 1
	it.owner = owner
	it.who = who
	it.stamp = g.stamp
}

// Items in an inventory, in the order they were put there.
inventory_items :: proc(g: ^Game, owner: Owner, who: int, out: []int) -> int {
	n := 0
	for i in 0 ..< MAX_ITEMS {
		it := &g.items[i]
		if it.alive && it.owner == owner && it.who == who && n < len(out) {
			out[n] = i
			n += 1
		}
	}
	for i in 1 ..< n {
		j := i
		for j > 0 && g.items[out[j - 1]].stamp > g.items[out[j]].stamp {
			out[j - 1], out[j] = out[j], out[j - 1]
			j -= 1
		}
	}
	return n
}

Stack :: struct {
	type:  Item_Type,
	count: int,
	first: int, // the item a choice acts on
}

// ItemStacks: grouped by type in order of first appearance.
inventory_stacks :: proc(g: ^Game, owner: Owner, who: int, out: []Stack) -> int {
	items: [MAX_ITEMS]int
	n := inventory_items(g, owner, who, items[:])
	s := 0
	outer: for i in 0 ..< n {
		t := g.items[items[i]].type
		for k in 0 ..< s {
			if out[k].type == t {
				out[k].count += 1
				continue outer
			}
		}
		if s < len(out) {
			out[s] = {t, 1, items[i]}
			s += 1
		}
	}
	return s
}

has_inventory :: proc(g: ^Game, owner: Owner, who: int) -> bool {
	for i in 0 ..< MAX_ITEMS {
		it := &g.items[i]
		if it.alive && it.owner == owner && it.who == who {
			return true
		}
	}
	return false
}

has_equipment :: proc(c: ^Character) -> bool {
	for slot in Equip_Slot {
		if c.equip[slot] != 0 {
			return true
		}
	}
	return false
}

// Character.Equip: the item leaves the inventory and takes its slot. Whatever was in the slot
// before loses its place and is gone (the original's REPLACE; QUIRKS.md).
equip :: proc(g: ^Game, who: int, item: int) {
	if item < 0 {
		return
	}
	slot := ITEM_INFO[g.items[item].type].slot
	if slot == .None {
		return
	}
	c := &g.characters[who]
	if old := c.equip[slot]; old != 0 && old - 1 != item {
		g.items[old - 1].alive = false
	}
	c.equip[slot] = item + 1
	g.items[item].owner = .Equipped
	g.items[item].who = who
}

unequip :: proc(g: ^Game, slot: Equip_Slot) {
	p := player(g)
	if item := p.equip[slot]; item != 0 {
		add_to_inventory(g, item - 1, .Character, g.player)
	}
}

can_win :: proc(g: ^Game) -> bool {
	p := player(g)
	for slot in Equip_Slot {
		if p.equip[slot] != 0 && ITEM_INFO[g.items[p.equip[slot] - 1].type].can_win {
			return true
		}
	}
	return false
}

destroy_character :: proc(g: ^Game, who: int) {
	for i in 0 ..< MAX_ITEMS {
		it := &g.items[i]
		if it.alive && it.who == who && (it.owner == .Character || it.owner == .Equipped) {
			it.alive = false
		}
	}
	g.characters[who] = {}
}

// ---------------------------------------------------------------- what Gwendolyn can do

can_recover :: proc(c: ^Character) -> bool {
	if enthusiasm(c) <= 0 {
		return false
	}
	if confidence(c) < max_confidence(c) {
		return true
	}
	for s in ALL_STYLES {
		if c.stats[style_uses(s)] > 0 {
			return true
		}
	}
	return false
}

// Character.Recover: costs a point of enthusiasm, halves the anxiety, and halves the used count
// of one style at random. Returns whether confidence was restored and which style was.
recover :: proc(g: ^Game) -> (bool, Dance_Style) {
	c := player(g)
	if !can_recover(c) {
		return false, .None
	}
	change_stat(c, .Ennui, 1)
	restored := confidence(c) < max_confidence(c)
	if restored {
		set_stat(c, .Anxiety, c.stats[.Anxiety] / 2)
	}
	styles: [6]Dance_Style
	n := 0
	for s in ALL_STYLES {
		if remaining_uses(c, s) < total_uses(c, s) {
			styles[n] = s
			n += 1
		}
	}
	style := Dance_Style.None
	if n > 0 {
		style = styles[rng_range(&g.rng, 0, n - 1)]
		set_stat(c, style_uses(style), c.stats[style_uses(style)] / 2)
	}
	return restored, style
}

can_do_dance_off :: proc(g: ^Game) -> bool {
	c := player(g)
	return confidence(c) > 0 && rival_at(g, c.location) >= 0
}

can_visit_life_coach :: proc(g: ^Game) -> bool {
	c := player(g)
	return confidence(c) < 1 && location_is_settled(g.locations[c.location].type)
}

can_buy_ice_cream :: proc(g: ^Game) -> bool {
	c := player(g)
	return enthusiasm(c) < max_enthusiasm(c) && location_is_settled(g.locations[c.location].type) && c.stats[.Bux] > 0
}

can_shop :: proc(g: ^Game) -> bool {
	return location_is_settled(g.locations[player(g).location].type)
}

CONFIDENCE_TRAINING_MULTIPLIER :: 10
ENTHUSIASM_TRAINING_MULTIPLIER :: 20

confidence_training_cost :: proc(c: ^Character) -> i64 {
	return max_confidence(c) * CONFIDENCE_TRAINING_MULTIPLIER
}

enthusiasm_training_cost :: proc(c: ^Character) -> i64 {
	return max_enthusiasm(c) * ENTHUSIASM_TRAINING_MULTIPLIER
}

style_training_cost :: proc(c: ^Character, s: Dance_Style) -> i64 {
	return c.stats[style_skill(s)] * c.stats[style_max_uses(s)]
}

train_confidence :: proc(c: ^Character) {
	cost := confidence_training_cost(c)
	if c.stats[.Sparkle] >= cost {
		change_stat(c, .Sparkle, -cost)
		change_stat(c, .Confidence, 1)
	}
}

train_enthusiasm :: proc(c: ^Character) {
	cost := enthusiasm_training_cost(c)
	if c.stats[.Sparkle] >= cost {
		change_stat(c, .Sparkle, -cost)
		change_stat(c, .Enthusiasm, 1)
	}
}

train_style_skill :: proc(c: ^Character, s: Dance_Style) {
	cost := style_training_cost(c, s)
	if c.stats[.Sparkle] >= cost {
		change_stat(c, .Sparkle, -cost)
		set_stat(c, style_skill(s), c.stats[style_skill(s)] + 1)
	}
}

train_style_use :: proc(c: ^Character, s: Dance_Style) {
	cost := style_training_cost(c, s)
	if c.stats[.Sparkle] >= cost {
		change_stat(c, .Sparkle, -cost)
		set_stat(c, style_max_uses(s), c.stats[style_max_uses(s)] + 1)
	}
}

life_coach :: proc(g: ^Game) -> Dance_Style {
	c := player(g)
	set_stat(c, .Anxiety, 0)
	style := g.locations[c.location].style
	if style != .None {
		set_stat(c, style_uses(style), 0)
	}
	return style
}

buy :: proc(g: ^Game, t: Item_Type) -> bool {
	c := player(g)
	price := ITEM_INFO[t].price
	if c.stats[.Bux] < price {
		return false
	}
	item := new_item(g, t)
	if item < 0 {
		return false
	}
	change_stat(c, .Bux, -price)
	add_to_inventory(g, item, .Character, g.player)
	return true
}

buy_ice_cream :: proc(g: ^Game) {
	if can_buy_ice_cream(g) {
		c := player(g)
		set_stat(c, .Ennui, 0)
		change_stat(c, .Bux, -1)
	}
}

// Snax is the only usable item: it restores enthusiasm and is eaten.
use_item :: proc(g: ^Game, item: int) {
	set_stat(player(g), .Ennui, 0)
	g.items[item].alive = false
}

// ---------------------------------------------------------------- the dance off (DoDanceMoveProcessor.vb)

MAX_SHOWN_ROLLS :: 32

Roll :: struct {
	total:  i64,
	count:  int, // dice rolled
	dice:   [MAX_SHOWN_ROLLS]i64, // the first rolls, for the messages
	totals: [MAX_SHOWN_ROLLS]i64, // the running total after each
}

// Rolls one die of the character's skill for the style, re-rolling and adding while the die
// shows its maximum, plus the gear's buff. Uses one move of the style. At least 1.
dance_roll :: proc(g: ^Game, who: int, s: Dance_Style) -> Roll {
	c := &g.characters[who]
	r: Roll
	r.total = stat_buff(g, c, s)
	die := dance_skill(c, s)
	change_stat(c, style_uses(s), 1)
	for {
		roll := i64(rng_range(&g.rng, 1, int(min(die, 1 << 30))))
		r.total += roll
		if r.count < MAX_SHOWN_ROLLS {
			r.dice[r.count] = roll
			r.totals[r.count] = r.total
		}
		r.count += 1
		if roll != die {
			break
		}
	}
	r.total = max(1, r.total)
	return r
}

// PickRandomDanceStyle: weighted by the uses each style has left.
pick_rival_style :: proc(g: ^Game, who: int) -> Dance_Style {
	c := &g.characters[who]
	weights: [6]int
	styles: [6]Dance_Style
	n := 0
	for s in ALL_STYLES {
		u := remaining_uses(c, s)
		if u > 0 {
			styles[n] = s
			weights[n] = int(min(u, 1 << 30))
			n += 1
		}
	}
	if n == 0 {
		return .None
	}
	return styles[rng_weighted(&g.rng, weights[:n])]
}

defeat_bux :: proc(g: ^Game, who: int) -> i64 {
	c := &g.characters[who]
	info := CHARACTER_INFO[c.type]
	if info.rank == .Player {
		b := c.stats[.Bux]
		return i64(rng_range(&g.rng, int(min(b / 6, 1 << 30)), int(min(b / 3, 1 << 30))))
	}
	return i64(roll_dice(&g.rng, RANK_STATS[info.rank].bux_dice, 6))
}
