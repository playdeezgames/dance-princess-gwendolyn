#+build !js
package dpg

import "core:strings"
import "core:testing"

// ---------------------------------------------------------------- helpers

@(private = "file")
Slot :: struct {
	name: [24]u8,
	nlen: int,
	data: [SAVE_CAP]u8,
	dlen: int,
}

@(private = "file")
slots: [8]Slot

@(private = "file")
reset_slots :: proc() {
	for &s in slots {
		s.nlen = 0
		s.dlen = 0
	}
}

@(private = "file")
mem_get :: proc(name: string, buf: []u8) -> int {
	for &s in slots {
		if s.nlen > 0 && string(s.name[:s.nlen]) == name {
			if s.dlen > len(buf) {
				return -1
			}
			return copy(buf, s.data[:s.dlen])
		}
	}
	return -1
}

@(private = "file")
mem_set :: proc(name: string, data: []u8) -> bool {
	for &s in slots {
		if s.nlen == 0 || string(s.name[:s.nlen]) == name {
			s.nlen = copy(s.name[:], name)
			s.dlen = copy(s.data[:], data)
			return true
		}
	}
	return false
}

@(private = "file")
mem_list :: proc(buf: []u8) -> int {
	n := 0
	for &s in slots {
		if s.nlen > 0 {
			n += copy(buf[n:], s.name[:s.nlen])
			if n < len(buf) {
				buf[n] = '\n'
				n += 1
			}
		}
	}
	return n
}

@(private = "file")
MEM :: Storage{mem_get, mem_set, mem_list}

// One App for all tests (it is large); each test resets it.
@(private = "file")
app: App

@(private = "file")
fresh :: proc(seed: u64) -> ^App {
	reset_slots()
	app_init(&app, seed, MEM)
	return &app
}

@(private = "file")
started :: proc(seed: u64) -> ^App {
	a := fresh(seed)
	world_start(&a.game)
	ui_enter(a, .In_Play)
	return a
}

@(private = "file")
find_choice :: proc(a: ^App, label: string) -> int {
	for i in 0 ..< a.ui.choice_count {
		if choice_label(&a.ui.choices[i]) == label {
			return i
		}
	}
	return -1
}

@(private = "file")
has_prefix_choice :: proc(a: ^App, prefix: string) -> int {
	for i in 0 ..< a.ui.choice_count {
		if strings.has_prefix(choice_label(&a.ui.choices[i]), prefix) {
			return i
		}
	}
	return -1
}

@(private = "file")
choose :: proc(t: ^testing.T, a: ^App, label: string, loc := #caller_location) {
	i := find_choice(a, label)
	testing.expectf(t, i >= 0, "no choice %q on %v", label, a.ui.screen, loc = loc)
	if i >= 0 {
		ui_choose(a, i)
	}
}

@(private = "file")
said :: proc(a: ^App, text: string) -> bool {
	for i in 0 ..< a.ui.message_count {
		if strings.contains(message_text(&a.ui.messages[i]), text) {
			return true
		}
	}
	return false
}

@(private = "file")
type_text :: proc(a: ^App, s: string) {
	for ch in transmute([]u8)s {
		app_key(a, i32(ch))
	}
	app_key(a, i32(Key.Enter))
}

@(private = "file")
town_of :: proc(g: ^Game, s: Dance_Style) -> int {
	for i in 0 ..< g.location_count {
		if g.locations[i].type == .Town && g.locations[i].style == s {
			return i
		}
	}
	return -1
}

// ---------------------------------------------------------------- the world

@(test)
world_has_the_original_shape :: proc(t: ^testing.T) {
	a := started(1)
	g := &a.game
	// 6 towns, the Capitol, and per town 11 gravel, 11 brick and 19 dirt road locations.
	testing.expect_value(t, g.location_count, 7 + 6 * (11 + 11 + 19))
	testing.expect_value(t, g.route_count, 6 * ((2 * 11 + 2) + (2 * 11 + 2) + (2 * 19 + 2)))
	seen: bit_set[Dance_Style]
	for i in 0 ..< 6 {
		testing.expect_value(t, g.locations[i].type, Location_Type.Town)
		seen += {g.locations[i].style}
	}
	testing.expect_value(t, seen, bit_set[Dance_Style]{.Ballet, .Bollywood, .Cheerleading, .Hip_Hop, .Line_Dancing, .Tap_Dancing})
	testing.expect_value(t, g.locations[6].type, Location_Type.Capitol)
	// Gwendolyn starts in the first town.
	p := player(g)
	testing.expect_value(t, p.type, Character_Type.Gwendolyn)
	testing.expect_value(t, p.location, 0)
	// Each town has its champ wearing the style's trophy; the Capitol has the Queen in the tiara.
	for i in 0 ..< 6 {
		r := rival_at(g, i)
		testing.expect(t, r >= 0)
		c := &g.characters[r]
		testing.expect_value(t, c.type, champ_for(g.locations[i].style))
		testing.expect_value(t, g.items[c.equip[.Bling] - 1].type, trophy_for(g.locations[i].style))
	}
	q := &g.characters[rival_at(g, 6)]
	testing.expect_value(t, q.type, Character_Type.Dance_Queen)
	testing.expect_value(t, g.items[q.equip[.Bling] - 1].type, Item_Type.Diamond_Tiara)
	testing.expect_value(t, max_confidence(q), 100)
}

@(test)
gwendolyn_deals_her_six_dice :: proc(t: ^testing.T) {
	for seed in u64(1) ..= 20 {
		a := started(seed)
		p := player(&a.game)
		used: bit_set[0 ..< 32]
		for s in ALL_STYLES {
			v := dance_skill(p, s)
			used += {int(v)}
			testing.expect_value(t, total_uses(p, s), 24 / v)
			testing.expect_value(t, remaining_uses(p, s), 24 / v)
		}
		testing.expect_value(t, used, bit_set[0 ..< 32]{4, 6, 8, 10, 12, 20})
		testing.expect_value(t, confidence(p), 10)
		testing.expect_value(t, enthusiasm(p), 10)
		testing.expect_value(t, p.stats[.Bux], 0)
		testing.expect_value(t, p.stats[.Sparkle], 0)
	}
}

@(test)
routes_come_out_by_destination :: proc(t: ^testing.T) {
	a := started(2)
	g := &a.game
	routes: [8]int
	n := routes_from(g, 0, routes[:])
	testing.expect_value(t, n, 5) // gravel both ways, dirt both ways, brick to the Capitol
	for i in 1 ..< n {
		testing.expect(t, g.routes[routes[i - 1]].dest < g.routes[routes[i]].dest)
	}
	testing.expect_value(t, g.routes[routes[n - 1]].dest, 6) // the Capitol last
	nb: [64]u8
	testing.expect_value(t, route_name(g, routes[n - 1], nb[:]), "Brick Road to The Capitol")
	n = routes_from(g, 6, routes[:])
	testing.expect_value(t, n, 6)
}

@(test)
entering_an_empty_road_brings_a_rival :: proc(t: ^testing.T) {
	a := started(3)
	g := &a.game
	routes: [8]int
	n := routes_from(g, 0, routes[:])
	for i in 0 ..< n {
		r := g.routes[routes[i]]
		g.characters[g.player].location = 0
		testing.expect_value(t, rival_at(g, r.to), -1)
		move_player(g, routes[i])
		testing.expect_value(t, player(g).location, r.to)
		ri := rival_at(g, r.to)
		testing.expect(t, ri >= 0)
		want: Rank
		#partial switch r.type {
		case .Gravel_Road: want = .N00b
		case .Dirt_Path:   want = .Student
		case .Brick_Road:  want = .Diva
		}
		testing.expect_value(t, CHARACTER_INFO[g.characters[ri].type].rank, want)
	}
	// Back into a town: nobody new.
	before := 0
	for c in g.characters {
		if c.alive {
			before += 1
		}
	}
	back: [8]int
	m := routes_from(g, player(g).location, back[:])
	for i in 0 ..< m {
		if g.routes[back[i]].to == 0 {
			move_player(g, back[i])
		}
	}
	after := 0
	for c in g.characters {
		if c.alive {
			after += 1
		}
	}
	testing.expect_value(t, player(g).location, 0)
	testing.expect_value(t, after, before)
}

// ---------------------------------------------------------------- statistics

@(test)
stats_clamp_like_the_original :: proc(t: ^testing.T) {
	a := started(4)
	p := player(&a.game)
	change_stat(p, .Anxiety, 100)
	testing.expect_value(t, p.stats[.Anxiety], 10) // capped at maximum confidence
	testing.expect_value(t, confidence(p), 0)
	change_stat(p, .Bux, -5)
	testing.expect_value(t, p.stats[.Bux], 0)
	set_stat(p, .Ballet_Skill, 1)
	testing.expect_value(t, p.stats[.Ballet_Skill], 4)
	set_stat(p, .Ballet_Max_Uses, 0)
	testing.expect_value(t, p.stats[.Ballet_Max_Uses], 1)
	set_stat(p, .Ballet_Uses, 50)
	testing.expect_value(t, p.stats[.Ballet_Uses], 1)
}

@(test)
bollywood_trains_like_the_other_styles :: proc(t: ^testing.T) {
	// The original capped Bollywood at its maximum uses; fixed December 17, 2026 (QUIRKS.md).
	a := started(5)
	p := player(&a.game)
	p.stats[.Sparkle] = 1000
	for s in ALL_STYLES {
		p.stats[style_skill(s)] = 12
		p.stats[style_max_uses(s)] = 2
		train_style_skill(p, s)
		testing.expect_value(t, p.stats[style_skill(s)], 13)
	}
	testing.expect_value(t, p.stats[.Sparkle], 1000 - 6 * 24)
	train_style_use(p, .Ballet)
	testing.expect_value(t, p.stats[.Ballet_Max_Uses], 3)
}

@(test)
recover_halves :: proc(t: ^testing.T) {
	a := started(6)
	g := &a.game
	p := player(g)
	testing.expect(t, !can_recover(p))
	p.stats[.Anxiety] = 9
	s := ALL_STYLES[0]
	p.stats[style_uses(s)] = total_uses(p, s)
	restored, style := recover(g)
	testing.expect(t, restored)
	testing.expect_value(t, style, s)
	testing.expect_value(t, p.stats[.Anxiety], 4)
	testing.expect_value(t, p.stats[style_uses(s)], total_uses(p, s) / 2)
	testing.expect_value(t, enthusiasm(p), 9)
	p.stats[.Ennui] = 10
	testing.expect(t, !can_recover(p))
}

@(test)
training_costs :: proc(t: ^testing.T) {
	a := started(7)
	p := player(&a.game)
	testing.expect_value(t, confidence_training_cost(p), 100)
	testing.expect_value(t, enthusiasm_training_cost(p), 200)
	p.stats[.Sparkle] = 100
	train_confidence(p)
	testing.expect_value(t, max_confidence(p), 11)
	testing.expect_value(t, p.stats[.Sparkle], 0)
	train_enthusiasm(p)
	testing.expect_value(t, max_enthusiasm(p), 10)
}

// ---------------------------------------------------------------- items

@(test)
shopping_and_gear :: proc(t: ^testing.T) {
	a := started(8)
	g := &a.game
	p := player(g)
	p.stats[.Bux] = 300
	testing.expect(t, buy(g, .Leotard))
	testing.expect(t, buy(g, .Hoodie))
	testing.expect(t, buy(g, .Snax))
	testing.expect(t, buy(g, .Snax))
	testing.expect_value(t, p.stats[.Bux], 300 - 100 - 100 - 20)
	stacks: [8]Stack
	n := inventory_stacks(g, .Character, g.player, stacks[:])
	testing.expect_value(t, n, 3)
	testing.expect_value(t, stacks[0].type, Item_Type.Leotard)
	testing.expect_value(t, stacks[2].type, Item_Type.Snax)
	testing.expect_value(t, stacks[2].count, 2)
	testing.expect(t, !buy(g, .Leotard)) // 60 bux left
	// Equip, check the buff, unequip.
	equip(g, g.player, stacks[0].first)
	testing.expect_value(t, stat_buff(g, p, .Ballet), 6)
	testing.expect_value(t, stat_buff(g, p, .Cheerleading), -12)
	unequip(g, .Outfit)
	testing.expect(t, !has_equipment(p))
	n = inventory_stacks(g, .Character, g.player, stacks[:])
	testing.expect_value(t, stacks[n - 1].type, Item_Type.Leotard) // back in, at the end
}

@(test)
equipping_over_gear_keeps_the_old_piece :: proc(t: ^testing.T) {
	// The original's REPLACE dropped the outfit that was on; fixed December 17, 2026 (QUIRKS.md).
	a := started(9)
	g := &a.game
	p := player(g)
	p.stats[.Bux] = 200
	buy(g, .Leotard)
	buy(g, .Hoodie)
	items: [8]int
	inventory_items(g, .Character, g.player, items[:])
	equip(g, g.player, items[0])
	equip(g, g.player, items[1])
	testing.expect_value(t, g.items[p.equip[.Outfit] - 1].type, Item_Type.Hoodie)
	testing.expect(t, g.items[items[0]].alive)
	n := inventory_items(g, .Character, g.player, items[:])
	testing.expect_value(t, n, 1)
	testing.expect_value(t, g.items[items[0]].type, Item_Type.Leotard)
	// Swap back: the hoodie returns too, and nothing is lost.
	equip(g, g.player, items[0])
	n = inventory_items(g, .Character, g.player, items[:])
	testing.expect_value(t, n, 1)
	testing.expect_value(t, g.items[items[0]].type, Item_Type.Hoodie)
	testing.expect_value(t, g.items[p.equip[.Outfit] - 1].type, Item_Type.Leotard)
}

@(test)
drop_and_pick_up :: proc(t: ^testing.T) {
	a := started(10)
	g := &a.game
	player(g).stats[.Bux] = 10
	buy(g, .Snax)
	ui_enter(a, .In_Play)
	choose(t, a, "Inventory")
	choose(t, a, "Snax(x1)")
	choose(t, a, "Drop")
	testing.expect(t, said(a, "Gwendolyn drops the Snax!"))
	choose(t, a, "Ok")
	testing.expect_value(t, a.ui.screen, Screen.In_Play) // nothing left: back to play
	choose(t, a, "Ground")
	choose(t, a, "Snax(x1)")
	testing.expect_value(t, a.ui.screen, Screen.In_Play)
	testing.expect(t, has_inventory(g, .Character, g.player))
	choose(t, a, "Inventory")
	choose(t, a, "Snax(x1)")
	player(g).stats[.Ennui] = 5
	choose(t, a, "Use")
	testing.expect(t, said(a, "Gwendolyn eats the Snax and feels more enthusiastic!"))
	testing.expect_value(t, enthusiasm(player(g)), 10)
}

// ---------------------------------------------------------------- the dance off

@(test)
dance_rolls_explode_and_use_moves :: proc(t: ^testing.T) {
	a := started(11)
	g := &a.game
	p := player(g)
	for s in ALL_STYLES {
		p.stats[style_skill(s)] = 4
		p.stats[style_max_uses(s)] = 1000
	}
	exploded := false
	for _ in 0 ..< 500 {
		r := dance_roll(g, g.player, .Ballet)
		testing.expect(t, r.total >= 1)
		sum: i64
		for i in 0 ..< min(r.count, MAX_SHOWN_ROLLS) {
			sum += r.dice[i]
			testing.expect_value(t, r.totals[i], sum)
			if i < r.count - 1 {
				testing.expect_value(t, r.dice[i], 4)
			}
		}
		if r.count > 1 {
			exploded = true
		}
	}
	testing.expect(t, exploded)
	testing.expect_value(t, p.stats[.Ballet_Uses], 500)
}

@(test)
beating_a_rival_pays :: proc(t: ^testing.T) {
	a := started(12)
	g := &a.game
	p := player(g)
	// Fight the town's champ with a huge die and a champ down to one confidence.
	ri := rival_at(g, 0)
	champ := g.characters[ri].type
	trophy := g.items[g.characters[ri].equip[.Bling] - 1].type
	g.characters[ri].stats[.Anxiety] = 49
	for s in ALL_STYLES {
		p.stats[style_skill(s)] = 1 << 20
	}
	ui_enter(a, .In_Play)
	choose(t, a, "DANCE OFF!!")
	testing.expect_value(t, a.ui.screen, Screen.Dance_Off)
	ui_choose(a, 0)
	testing.expect(t, said(a, "has been defeated!"))
	testing.expect(t, said(a, "Gwendolyn receives 50 sparkle, and now has a total of 50 sparkle!"))
	testing.expect_value(t, p.stats[.Sparkle], 50)
	testing.expect(t, p.stats[.Bux] >= 8 && p.stats[.Bux] <= 48)
	testing.expect_value(t, rival_at(g, 0), -1)
	_ = champ
	stacks: [4]Stack
	n := inventory_stacks(g, .Character, g.player, stacks[:])
	testing.expect_value(t, n, 1)
	testing.expect_value(t, stacks[0].type, trophy)
	choose(t, a, "Ok")
	testing.expect_value(t, a.ui.screen, Screen.In_Play)
	testing.expect_value(t, find_choice(a, "DANCE OFF!!"), -1)
}

@(test)
losing_costs_bux :: proc(t: ^testing.T) {
	a := started(13)
	g := &a.game
	p := player(g)
	p.stats[.Bux] = 600
	p.stats[.Anxiety] = 9 // one confidence left
	for s in ALL_STYLES {
		p.stats[style_skill(s)] = 4
	}
	ri := rival_at(g, 0)
	for s in ALL_STYLES {
		g.characters[ri].stats[style_skill(s)] = 1 << 20
	}
	ui_enter(a, .In_Play)
	choose(t, a, "DANCE OFF!!")
	ui_choose(a, 0)
	testing.expect(t, said(a, "Gwendolyn has been defeated!"))
	testing.expect(t, p.stats[.Bux] >= 600 - 200 && p.stats[.Bux] <= 600 - 100)
	choose(t, a, "Ok")
	testing.expect_value(t, find_choice(a, "DANCE OFF!!"), -1) // no confidence
	choose(t, a, "Visit Life Coach")
	testing.expect_value(t, confidence(p), 10)
}

@(test)
a_rival_out_of_moves_gives_up :: proc(t: ^testing.T) {
	a := started(14)
	g := &a.game
	ri := rival_at(g, 0)
	for s in ALL_STYLES {
		g.characters[ri].stats[style_uses(s)] = g.characters[ri].stats[style_max_uses(s)]
	}
	ui_enter(a, .In_Play)
	choose(t, a, "DANCE OFF!!")
	ui_choose(a, 0)
	testing.expect(t, said(a, "is out of moves and gives up!"))
	testing.expect_value(t, rival_at(g, 0), -1)
	testing.expect_value(t, player(g).stats[.Sparkle], 0) // no reward for that
}

@(test)
winning :: proc(t: ^testing.T) {
	a := started(15)
	g := &a.game
	tiara := new_item(g, .Diamond_Tiara)
	add_to_inventory(g, tiara, .Character, g.player)
	ui_enter(a, .In_Play)
	testing.expect_value(t, find_choice(a, "WIN THE GAME!"), -1)
	equip(g, g.player, tiara)
	ui_enter(a, .In_Play)
	testing.expect_value(t, find_choice(a, "WIN THE GAME!"), 0)
	ui_choose(a, 0)
	testing.expect(t, said(a, "Gwendolyn has put on the Diamond Tiara and become the new Dance Queen!"))
	choose(t, a, "Ok")
	testing.expect_value(t, a.ui.screen, Screen.Main_Menu)
}

// ---------------------------------------------------------------- screens

@(test)
from_title_to_play :: proc(t: ^testing.T) {
	a := fresh(16)
	testing.expect_value(t, a.ui.screen, Screen.Title)
	testing.expect_value(t, a.sfx[0], Sfx.Title)
	app_key(a, i32(Key.Enter))
	testing.expect_value(t, a.ui.screen, Screen.Main_Menu)
	testing.expect_value(t, find_choice(a, "Quit"), -1)
	choose(t, a, "Start")
	testing.expect(t, said(a, "She is called THE DANCE QUEEN!"))
	choose(t, a, "Ok")
	testing.expect_value(t, a.ui.screen, Screen.In_Play)
	testing.expect(t, said(a, "Location: Town of "))
	testing.expect(t, said(a, "Champ here."))
	testing.expect(t, said(a, "Brick Road to The Capitol"))
	for label in ([]string{"DANCE OFF!!", "Move...", "Go Shopping!", "Profile", "Game Menu"}) {
		testing.expectf(t, find_choice(a, label) >= 0, "missing %s", label)
	}
	testing.expect_value(t, find_choice(a, "Recover"), -1)
	testing.expect_value(t, find_choice(a, "Buy Ice Cream"), -1) // no bux
}

@(test)
profile_shows_dice_and_buffs :: proc(t: ^testing.T) {
	a := started(17)
	choose(t, a, "Profile")
	testing.expect(t, said(a, "Confidence: 10/10"))
	testing.expect(t, said(a, "Dance Skills:"))
	testing.expect(t, said(a, "+0 ("))
	testing.expect(t, said(a, "Bux: 0"))
}

@(test)
move_screen_keeps_the_text :: proc(t: ^testing.T) {
	a := started(18)
	before := a.ui.message_count
	choose(t, a, "Move...")
	testing.expect_value(t, a.ui.message_count, before)
	testing.expect_value(t, choice_label(&a.ui.choices[0]), "Never Mind")
	ui_choose(a, 1)
	testing.expect_value(t, a.ui.screen, Screen.In_Play)
	testing.expect(t, said(a, "There is "))
}

@(test)
ice_cream_and_trainers :: proc(t: ^testing.T) {
	a := started(19)
	g := &a.game
	p := player(g)
	p.stats[.Bux] = 5
	p.stats[.Ennui] = 3
	p.stats[.Sparkle] = 1000
	ui_enter(a, .In_Play)
	choose(t, a, "Buy Ice Cream")
	choose(t, a, "Moose Tracks")
	testing.expect(t, said(a, "Gwendolyn loves the Moose Tracks!"))
	testing.expect_value(t, enthusiasm(p), 10)
	testing.expect_value(t, p.stats[.Bux], 4)
	choose(t, a, "Ok")
	trainer := STYLE_TRAINER_TEXT[g.locations[0].style]
	choose(t, a, trainer)
	choose(t, a, "Add Use")
	testing.expect(t, said(a, "now has a maximum uses of"))
	choose(t, a, "Ok")
	choose(t, a, "Visit Confidence Trainer")
	choose(t, a, "Yes")
	testing.expect_value(t, max_confidence(p), 11)
}

@(test)
save_and_continue :: proc(t: ^testing.T) {
	a := started(20)
	g := &a.game
	player(g).stats[.Bux] = 77
	buy(g, .Snax)
	move_player(g, 0) // somewhere new, with a rival
	ui_enter(a, .In_Play)
	choose(t, a, "Game Menu")
	choose(t, a, "Save...")
	testing.expect(t, a.ui.typing)
	type_text(a, "slot one")
	testing.expect(t, said(a, "Saved as \"slot one\"."))
	choose(t, a, "Ok")
	choose(t, a, "Game Menu")
	choose(t, a, "Abandon Game")
	choose(t, a, "Yes")
	testing.expect_value(t, a.ui.screen, Screen.Main_Menu)
	choose(t, a, "Continue")
	testing.expect(t, a.ui.saves_len > 0)
	type_text(a, "nope")
	testing.expect(t, said(a, "Bogus save file!"))
	choose(t, a, "Ok")
	choose(t, a, "Continue")
	type_text(a, "slot one")
	testing.expect_value(t, a.ui.screen, Screen.In_Play)
	testing.expect_value(t, player(&a.game).stats[.Bux], 67)
	testing.expect(t, has_inventory(&a.game, .Character, a.game.player))
}

@(test)
saves_round_trip_and_reject_damage :: proc(t: ^testing.T) {
	a := started(21)
	g := &a.game
	player(g).stats[.Bux] = 1000
	buy(g, .Leotard)
	buy(g, .Snax)
	n := save_encode(g, save_buf[:])
	testing.expect(t, n > 0)
	first := strings.clone(string(save_buf[:n]))
	defer delete(first)
	testing.expect(t, save_decode(&load_scratch, first))
	m := save_encode(&load_scratch, save_buf[:])
	testing.expect_value(t, string(save_buf[:m]), first)
	// Truncated, a bad number, a wrong header, an item pointing nowhere.
	testing.expect(t, !save_decode(&load_scratch, first[:len(first) / 2]))
	testing.expect(t, !save_decode(&load_scratch, "DPG2"))
	bad, _ := strings.replace(first, "\nL 1", "\nL 99", 1)
	defer delete(bad)
	testing.expect(t, !save_decode(&load_scratch, bad))
	idx := strings.index(first, "\nI ")
	testing.expect(t, idx > 0)
	broken := strings.concatenate({first[:idx], "\nI 3999 1 2 9999 1", first[idx:]})
	defer delete(broken)
	testing.expect(t, !save_decode(&load_scratch, broken))
}

@(test)
banner_fits_both_layouts :: proc(t: ^testing.T) {
	grid: Grid
	grid.cols, grid.rows = LANDSCAPE_COLS, LANDSCAPE_ROWS
	testing.expect_value(t, draw_banner(&grid, LANDSCAPE_COLS), 19)
	grid = {}
	grid.cols, grid.rows = PORTRAIT_COLS, PORTRAIT_ROWS
	testing.expect_value(t, draw_banner(&grid, PORTRAIT_COLS), 3)
}

@(test)
every_screen_draws :: proc(t: ^testing.T) {
	a := started(22)
	grid: Grid
	for s in Screen {
		if s == .Gear_Detail || s == .Inventory_Item || s == .Style_Trainer {
			continue // need a selection
		}
		ui_enter(a, s)
		for portrait in ([]bool{false, true}) {
			app_set_layout(a, portrait)
			app_draw(a, &grid)
		}
		app_set_layout(a, false)
		if !a.game.started {
			world_start(&a.game)
		}
	}
}

// Random keys and taps for a long time: nothing breaks and the invariants hold.
@(test)
soak :: proc(t: ^testing.T) {
	a := fresh(23)
	r: Rng
	rng_seed(&r, 99)
	grid: Grid
	keys := [?]i32{1, 2, 5, 5, 5, 6, 8, 9, '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'x', ' '}
	wins := 0
	for step in 0 ..< 300_000 {
		g := &a.game
		if g.started {
			// Help Gwendolyn along now and then, so every screen gets reached.
			if step % 997 == 0 {
				player(g).stats[.Bux] += 300
				player(g).stats[.Sparkle] += 500
			}
		}
		if a.ui.typing {
			type_text(a, rng_range(&r, 0, 1) == 0 ? "soak" : "")
		} else if rng_range(&r, 0, 9) == 0 {
			app_tap(a, rng_range(&r, 0, a.cols - 1), rng_range(&r, 0, a.rows - 1))
		} else {
			app_key(a, keys[rng_range(&r, 0, len(keys) - 1)])
		}
		a.sfx_count = 0
		if a.ui.screen == .Win {
			wins += 1
		}
		if step % 50 == 0 {
			app_draw(a, &grid)
		}
		if g.started && a.ui.screen != .Main_Menu {
			p := player(g)
			testing.expect(t, p.alive && p.type == .Gwendolyn)
			testing.expect(t, p.location >= 0 && p.location < g.location_count)
			testing.expect(t, confidence(p) >= 0 && confidence(p) <= max_confidence(p))
			testing.expect(t, enthusiasm(p) >= 0 && enthusiasm(p) <= max_enthusiasm(p))
			testing.expect(t, p.stats[.Bux] >= 0)
			if t.error_count > 0 {
				return
			}
		}
	}
	_ = wins
}
