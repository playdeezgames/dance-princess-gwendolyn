package dpg

import "core:fmt"

// The menu state machine. Each screen is one of the original's Processor modules: some lines of
// text, a prompt, and a list of choices (Spectre.Console's SelectionPrompt) or a line to type
// (AnsiConsole.Ask). Screens that called AnsiConsole.Clear clear the text; the ones marked
// "don't clear" in the original add to what is already there.

Screen :: enum {
	Title,
	Main_Menu,
	Load_Name,
	Message, // lines and an Ok, then ui.after
	Intro,
	In_Play,
	Move,
	Profile,
	Dance_Off,
	Life_Coach,
	Recover,
	Confidence_Trainer,
	Enthusiasm_Trainer,
	Style_Trainer,
	Ice_Cream,
	Shop,
	Inventory,
	Inventory_Item,
	Ground,
	Gear,
	Gear_Detail,
	Game_Menu,
	Save_Name,
	Confirm_Abandon,
	Win,
}

Choice_Kind :: enum {
	Go, // a = Screen
	Ok, // to ui.after
	Start,
	Route, // a = route index
	Dance, // a = Dance_Style
	Give_Up,
	Train_Yes,
	Train_Skill,
	Train_Use,
	Flavor, // a = flavor index
	Buy, // a = Item_Type
	Stack, // a = item index
	Drop,
	Use,
	Equip,
	Pick_Up, // a = item index
	Slot, // a = Equip_Slot
	Unequip,
	Abandon_Yes,
	Win,
}

MAX_CHOICES :: 24
MAX_MESSAGES :: 64
MESSAGE_CAP :: 200

Choice :: struct {
	label: [64]u8,
	len:   int,
	kind:  Choice_Kind,
	a:     int,
}

Message :: struct {
	text: [MESSAGE_CAP]u8,
	len:  int,
	ink:  Ink,
}

Ui :: struct {
	screen:        Screen,
	after:         Screen, // where Message's Ok goes
	choices:       [MAX_CHOICES]Choice,
	choice_count:  int,
	cursor:        int,
	prompt:        [96]u8,
	prompt_len:    int,
	prompt_ink:    Ink,
	typing:        bool,
	text:          [24]u8,
	text_len:      int,
	scroll:        int, // wrapped lines scrolled back from the newest
	messages:      [MAX_MESSAGES]Message,
	message_count: int,
	sel_style:     Dance_Style, // the trainer being visited
	sel_item:      int, // the item being handled
	sel_slot:      Equip_Slot,
	saves:         [256]u8, // saved names for the Continue prompt
	saves_len:     int,
}

// ---------------------------------------------------------------- building a screen

clear_messages :: proc(ui: ^Ui) {
	ui.message_count = 0
}

say_ink :: proc(ui: ^Ui, ink: Ink, format: string, args: ..any) {
	if ui.message_count == MAX_MESSAGES {
		copy(ui.messages[:MAX_MESSAGES - 1], ui.messages[1:])
		ui.message_count -= 1
	}
	m := &ui.messages[ui.message_count]
	ui.message_count += 1
	s := fmt.bprintf(m.text[:], format, ..args)
	m.len = len(s)
	m.ink = ink
}

say :: proc(ui: ^Ui, format: string, args: ..any) {
	say_ink(ui, .Default, format, ..args)
}

message_text :: proc(m: ^Message) -> string {
	return string(m.text[:m.len])
}

@(private = "file")
set_prompt :: proc(ui: ^Ui, format: string, args: ..any) {
	s := fmt.bprintf(ui.prompt[:], format, ..args)
	ui.prompt_len = len(s)
}

@(private = "file")
add_choice :: proc(ui: ^Ui, kind: Choice_Kind, a: int, format: string, args: ..any) {
	if ui.choice_count >= MAX_CHOICES {
		return
	}
	c := &ui.choices[ui.choice_count]
	ui.choice_count += 1
	s := fmt.bprintf(c.label[:], format, ..args)
	c.len = len(s)
	c.kind = kind
	c.a = a
}

choice_label :: proc(c: ^Choice) -> string {
	return string(c.label[:c.len])
}

@(private = "file")
go :: proc(ui: ^Ui, label: string, s: Screen) {
	add_choice(ui, .Go, int(s), "%s", label)
}

// A result: lines already said, then Ok (Utility.OkPrompt), then the given screen.
@(private = "file")
ok_then :: proc(a: ^App, after: Screen) {
	a.ui.after = after
	ui_enter(a, .Message)
}

@(private = "file")
signed :: proc(buf: []u8, v: i64) -> string {
	return v >= 0 ? fmt.bprintf(buf, "+%d", v) : fmt.bprintf(buf, "%d", v)
}

ui_enter :: proc(a: ^App, screen: Screen) {
	g := &a.game
	ui := &a.ui
	ui.screen = screen
	ui.choice_count = 0
	ui.cursor = 0
	ui.scroll = 0
	ui.prompt_len = 0
	ui.prompt_ink = .Olive
	ui.typing = false
	nb: [64]u8

	switch screen {
	case .Title:
		clear_messages(ui)
		say_ink(ui, .Green, "A Game in VB.NET About Solving Disputes with Dance Instead of Violence")
		say(ui, "A Production of TheGrumpyGameDev for The Pacifist Jam (Honest Jam IV)")
		app_sfx(a, .Title)
		go(ui, "Ok", .Main_Menu)

	case .Main_Menu:
		g.started = false
		clear_messages(ui)
		set_prompt(ui, "Main Menu:")
		add_choice(ui, .Start, 0, "Start")
		go(ui, "Continue", .Load_Name)

	case .Load_Name, .Save_Name:
		// "don't clear"
		ui.typing = true
		ui.text_len = 0
		set_prompt(ui, "Filename:")
		ui.saves_len = 0
		if a.storage.list != nil {
			ui.saves_len = a.storage.list(ui.saves[:])
		}

	case .Message:
		add_choice(ui, .Ok, 0, "Ok")

	case .Intro:
		clear_messages(ui)
		say(ui, "It is a world that knows nothing of violence!")
		say(ui, "All disputes are solved with DANCE!")
		say(ui, "But true power lies within the heart of the best dancer in the land!")
		say(ui, "She is called THE DANCE QUEEN!")
		say(ui, "It is not by heredity that the title of Queen is determined, but instead by courage and enthusiasm!")
		say(ui, "You are Gwendolyn, and you have declared yourself a Dance Princess - a claimant to the Dance Throne!")
		say(ui, "You will not stop until YOU are the new Dance Queen!")
		say(ui, "But your journey will not be easy! Others also seek to become the new Queen! They are your rivals!")
		say(ui, "Outdance them! Become the Dance Queen! Make your mark on history!")
		go(ui, "Ok", .In_Play)

	case .In_Play:
		p := player(g)
		loc := p.location
		clear_messages(ui)
		say(ui, "Location: %s", location_name(g, loc, nb[:]))
		if r := rival_at(g, loc); r >= 0 {
			say(ui, "There is %s here.", char_name(&g.characters[r]))
		}
		say(ui, "Routes:")
		routes: [8]int
		n := routes_from(g, loc, routes[:])
		for i in 0 ..< n {
			say(ui, "%s", route_name(g, routes[i], nb[:]))
		}
		set_prompt(ui, "Now What?")
		if can_win(g) {
			add_choice(ui, .Win, 0, "WIN THE GAME!")
		}
		if can_do_dance_off(g) {
			go(ui, "DANCE OFF!!", .Dance_Off)
		}
		go(ui, "Move...", .Move)
		if has_inventory(g, .Character, g.player) {
			go(ui, "Inventory", .Inventory)
		}
		if has_equipment(p) {
			go(ui, "Gear", .Gear)
		}
		if can_shop(g) {
			go(ui, "Go Shopping!", .Shop)
		}
		if has_inventory(g, .Location, loc) {
			go(ui, "Ground", .Ground)
		}
		if can_recover(p) {
			go(ui, "Recover", .Recover)
		}
		if p.stats[.Sparkle] >= confidence_training_cost(p) {
			go(ui, "Visit Confidence Trainer", .Confidence_Trainer)
		}
		if p.stats[.Sparkle] >= enthusiasm_training_cost(p) {
			go(ui, "Visit Enthusiasm Trainer", .Enthusiasm_Trainer)
		}
		if can_visit_life_coach(g) {
			go(ui, "Visit Life Coach", .Life_Coach)
		}
		if can_buy_ice_cream(g) {
			go(ui, "Buy Ice Cream", .Ice_Cream)
		}
		if style := g.locations[loc].style; style != .None {
			if p.stats[.Sparkle] >= style_training_cost(p, style) {
				ui.sel_style = style
				go(ui, STYLE_TRAINER_TEXT[style], .Style_Trainer)
			}
		}
		go(ui, "Profile", .Profile)
		go(ui, "Game Menu", .Game_Menu)

	case .Move:
		// "do not clear!"
		set_prompt(ui, "Move Which Way?")
		go(ui, "Never Mind", .In_Play)
		routes: [8]int
		n := routes_from(g, player(g).location, routes[:])
		for i in 0 ..< n {
			add_choice(ui, .Route, routes[i], "%s", route_name(g, routes[i], nb[:]))
		}

	case .Profile:
		p := player(g)
		clear_messages(ui)
		say(ui, "Name: %s", char_name(p))
		say(ui, "")
		say(ui, "Confidence: %d/%d", confidence(p), max_confidence(p))
		say(ui, "Enthusiasm: %d/%d", enthusiasm(p), max_enthusiasm(p))
		say(ui, "")
		say(ui, "Dance Skills:")
		for s in ALL_STYLES {
			say(ui, "%s: d%d%s (%d/%d)", STYLE_NAME[s], dance_skill(p, s), signed(nb[:], stat_buff(g, p, s)), remaining_uses(p, s), total_uses(p, s))
		}
		say(ui, "")
		say(ui, "Bux: %d", p.stats[.Bux])
		say(ui, "Sparkle: %d", p.stats[.Sparkle])
		ok_then(a, .In_Play)

	case .Dance_Off:
		p := player(g)
		r := rival_at(g, p.location)
		clear_messages(ui)
		say(ui, "%s is having a DANCE OFF with %s!", char_name(p), char_name(&g.characters[r]))
		set_prompt(ui, "Now what?")
		for s in ALL_STYLES {
			if remaining_uses(p, s) > 0 {
				add_choice(ui, .Dance, int(s), "Use a %s move d%d%s (%d remaining)!", STYLE_NAME[s], dance_skill(p, s), signed(nb[:], stat_buff(g, p, s)), remaining_uses(p, s))
			}
		}
		add_choice(ui, .Give_Up, 0, "Give Up!")

	case .Life_Coach:
		// LifeCoachProcessor: no clear
		p := player(g)
		style := life_coach(g)
		say(ui, "%s visits the life coach!", char_name(p))
		say(ui, "%s restores confidence!", char_name(p))
		if style != .None {
			say(ui, "%s restores uses of %s", char_name(p), STYLE_NAME[style])
		}
		app_sfx(a, .Recovery)
		ok_then(a, .In_Play)

	case .Recover:
		p := player(g)
		restored, style := recover(g)
		app_sfx(a, .Recovery)
		say(ui, "%s recovers!", char_name(p))
		if restored {
			say(ui, "%s now has %d confidence!", char_name(p), confidence(p))
		}
		if style != .None {
			say(ui, "%s recovers some uses of %s!", char_name(p), STYLE_NAME[style])
		}
		ok_then(a, .In_Play)

	case .Confidence_Trainer:
		p := player(g)
		clear_messages(ui)
		say(ui, "%s visits the confidence trainer!", char_name(p))
		say(ui, "%s has a maximum confidence of %d!", char_name(p), max_confidence(p))
		say(ui, "An additional point of confidence will cost %d sparkle!", confidence_training_cost(p))
		set_prompt(ui, "Pay for training?")
		go(ui, "No", .In_Play)
		add_choice(ui, .Train_Yes, 0, "Yes")

	case .Enthusiasm_Trainer:
		p := player(g)
		clear_messages(ui)
		say(ui, "%s visits the enthusiasm trainer!", char_name(p))
		say(ui, "%s has a maximum enthusiasm of %d!", char_name(p), max_enthusiasm(p))
		// The original says "confidence" here too.
		say(ui, "An additional point of confidence will cost %d sparkle!", enthusiasm_training_cost(p))
		set_prompt(ui, "Pay for training?")
		go(ui, "No", .In_Play)
		add_choice(ui, .Train_Yes, 0, "Yes")

	case .Style_Trainer:
		p := player(g)
		s := ui.sel_style
		clear_messages(ui)
		say(ui, "%s visits the %s Trainer!", char_name(p), STYLE_NAME[s])
		say(ui, "%s has a skill of %d!", char_name(p), dance_skill(p, s))
		say(ui, "%s has a maximum uses of %d!", char_name(p), total_uses(p, s))
		say(ui, "An additional point of skill or another use will cost %d sparkle!", style_training_cost(p, s))
		set_prompt(ui, "Now what?")
		go(ui, "Never Mind", .In_Play)
		add_choice(ui, .Train_Skill, 0, "Increase Skill")
		add_choice(ui, .Train_Use, 0, "Add Use")

	case .Ice_Cream:
		p := player(g)
		clear_messages(ui)
		say(ui, "%s goes to the ice cream shoppe!", char_name(p))
		say(ui, "They have an assortment of flavors. Each cone costs 1 Bux.")
		set_prompt(ui, "What flavor would %s like?", char_name(p))
		go(ui, "Never Mind", .In_Play)
		for f, i in ICE_CREAM_FLAVORS {
			add_choice(ui, .Flavor, i, "%s", f)
		}

	case .Shop:
		p := player(g)
		clear_messages(ui)
		say(ui, "%s goes shopping!", char_name(p))
		say(ui, "%s has %d Bux to spend!", char_name(p), p.stats[.Bux])
		set_prompt(ui, "What Should %s Buy?", char_name(p))
		go(ui, "Never Mind", .In_Play)
		for t in SHOPPE_ITEMS[g.locations[p.location].style] {
			if t != .None {
				add_choice(ui, .Buy, int(t), "%s (%d Bux)", ITEM_INFO[t].name, ITEM_INFO[t].price)
			}
		}

	case .Inventory:
		stacks: [MAX_CHOICES]Stack
		n := inventory_stacks(g, .Character, g.player, stacks[:])
		if n == 0 {
			ui_enter(a, .In_Play)
			return
		}
		clear_messages(ui)
		set_prompt(ui, "%s's Inventory:", char_name(player(g)))
		go(ui, "Never Mind", .In_Play)
		for i in 0 ..< n {
			add_choice(ui, .Stack, stacks[i].first, "%s(x%d)", ITEM_INFO[stacks[i].type].name, stacks[i].count)
		}

	case .Inventory_Item:
		t := g.items[ui.sel_item].type
		set_prompt(ui, "What should %s do with the %s?", char_name(player(g)), ITEM_INFO[t].name)
		go(ui, "Never Mind", .Inventory)
		add_choice(ui, .Drop, 0, "Drop")
		if t == .Snax {
			add_choice(ui, .Use, 0, "Use")
		}
		if ITEM_INFO[t].slot != .None {
			add_choice(ui, .Equip, 0, "Equip")
		}

	case .Ground:
		stacks: [MAX_CHOICES]Stack
		n := inventory_stacks(g, .Location, player(g).location, stacks[:])
		if n == 0 {
			ui_enter(a, .In_Play)
			return
		}
		clear_messages(ui)
		set_prompt(ui, "On the ground:")
		go(ui, "Never Mind", .In_Play)
		for i in 0 ..< n {
			add_choice(ui, .Pick_Up, stacks[i].first, "%s(x%d)", ITEM_INFO[stacks[i].type].name, stacks[i].count)
		}

	case .Gear:
		p := player(g)
		if !has_equipment(p) {
			ui_enter(a, .In_Play)
			return
		}
		clear_messages(ui)
		set_prompt(ui, "%s's Gear", char_name(p))
		go(ui, "Never Mind", .In_Play)
		for slot in Equip_Slot {
			if p.equip[slot] != 0 {
				add_choice(ui, .Slot, int(slot), "%s: %s", SLOT_NAME[slot], ITEM_INFO[g.items[p.equip[slot] - 1].type].name)
			}
		}

	case .Gear_Detail:
		p := player(g)
		t := g.items[p.equip[ui.sel_slot] - 1].type
		say(ui, "Gear Type: %s", SLOT_NAME[ui.sel_slot])
		say(ui, "Gear: %s", ITEM_INFO[t].name)
		set_prompt(ui, "What should %s do with the %s?", char_name(p), ITEM_INFO[t].name)
		go(ui, "Never Mind", .Gear)
		add_choice(ui, .Unequip, 0, "Unequip")

	case .Game_Menu:
		// "don't clear"
		set_prompt(ui, "Game Menu:")
		go(ui, "Never Mind", .In_Play)
		go(ui, "Save...", .Save_Name)
		go(ui, "Abandon Game", .Confirm_Abandon)

	case .Confirm_Abandon:
		say(ui, "")
		set_prompt(ui, "Are you sure you want to abandon the game?")
		ui.prompt_ink = .Red
		go(ui, "No", .In_Play)
		add_choice(ui, .Abandon_Yes, 0, "Yes")

	case .Win:
		p := player(g)
		clear_messages(ui)
		say(ui, "%s has put on the %s and become the new %s!", char_name(p), ITEM_INFO[.Diamond_Tiara].name, CHARACTER_INFO[.Dance_Queen].name)
		say(ui, "Congratulations!")
		app_sfx(a, .Win)
		ok_then(a, .Main_Menu)
	}
}

route_name :: proc(g: ^Game, route: int, buf: []u8) -> string {
	r := &g.routes[route]
	nb: [48]u8
	return fmt.bprintf(buf, "%s to %s", LOCATION_NAME[r.type], location_name(g, r.dest, nb[:]))
}

// ---------------------------------------------------------------- choosing

ui_choose :: proc(a: ^App, index: int) {
	ui := &a.ui
	if index < 0 || index >= ui.choice_count {
		return
	}
	g := &a.game
	c := ui.choices[index]
	p := player(g)
	switch c.kind {
	case .Go:
		ui_enter(a, Screen(c.a))
	case .Ok:
		ui_enter(a, ui.after)
	case .Start:
		world_start(g)
		ui_enter(a, .Intro)
	case .Route:
		move_player(g, c.a)
		ui_enter(a, .In_Play)
	case .Dance:
		dance_move(a, Dance_Style(c.a))
	case .Give_Up:
		ui_enter(a, .In_Play)
	case .Train_Yes:
		app_sfx(a, .Recovery)
		if ui.screen == .Confidence_Trainer {
			train_confidence(p)
			say(ui, "%s now has a maximum confidence of %d!", char_name(p), max_confidence(p))
		} else {
			train_enthusiasm(p)
			say(ui, "%s now has a maximum enthusiasm of %d!", char_name(p), max_enthusiasm(p))
		}
		ok_then(a, .In_Play)
	case .Train_Skill:
		app_sfx(a, .Recovery)
		train_style_skill(p, ui.sel_style)
		say(ui, "%s now has a skill of %d!", char_name(p), dance_skill(p, ui.sel_style))
		ok_then(a, .In_Play)
	case .Train_Use:
		app_sfx(a, .Recovery)
		train_style_use(p, ui.sel_style)
		say(ui, "%s now has a maximum uses of %d!", char_name(p), total_uses(p, ui.sel_style))
		ok_then(a, .In_Play)
	case .Flavor:
		app_sfx(a, .Recovery)
		buy_ice_cream(g)
		say(ui, "%s loves the %s! %s feels more enthusiastic!", char_name(p), ICE_CREAM_FLAVORS[c.a], char_name(p))
		ok_then(a, .In_Play)
	case .Buy:
		t := Item_Type(c.a)
		if p.stats[.Bux] < ITEM_INFO[t].price {
			say(ui, "%s cannot afford that!", char_name(p))
		} else if !buy(g, t) {
			say(ui, "%s cannot carry any more!", char_name(p))
		} else {
			say(ui, "%s buys %s!", char_name(p), ITEM_INFO[t].name)
		}
		ok_then(a, .Shop)
	case .Stack:
		ui.sel_item = c.a
		ui_enter(a, .Inventory_Item)
	case .Drop:
		say(ui, "%s drops the %s!", char_name(p), ITEM_INFO[g.items[ui.sel_item].type].name)
		add_to_inventory(g, ui.sel_item, .Location, p.location)
		ok_then(a, .Inventory)
	case .Use:
		say(ui, "%s eats the %s and feels more enthusiastic!", char_name(p), ITEM_INFO[g.items[ui.sel_item].type].name)
		use_item(g, ui.sel_item)
		ok_then(a, .Inventory)
	case .Equip:
		say(ui, "%s equips the %s!", char_name(p), ITEM_INFO[g.items[ui.sel_item].type].name)
		equip(g, g.player, ui.sel_item)
		ok_then(a, .Inventory)
	case .Pick_Up:
		t := g.items[c.a].type
		add_to_inventory(g, c.a, .Character, g.player)
		ui_enter(a, .Ground)
		if ui.screen == .Ground {
			say(ui, "%s picks up %s!", char_name(p), ITEM_INFO[t].name)
		}
	case .Slot:
		ui.sel_slot = Equip_Slot(c.a)
		ui_enter(a, .Gear_Detail)
	case .Unequip:
		t := g.items[p.equip[ui.sel_slot] - 1].type
		unequip(g, ui.sel_slot)
		say(ui, "%s unequips the %s!", char_name(p), ITEM_INFO[t].name)
		ok_then(a, .Gear)
	case .Abandon_Yes:
		ui_enter(a, .Main_Menu)
	case .Win:
		ui_enter(a, .Win)
	}
}

// DoDanceMoveProcessor.Run: Gwendolyn's move, the rival's answer, and what came of it.
@(private = "file")
dance_move :: proc(a: ^App, style: Dance_Style) {
	g := &a.game
	ui := &a.ui
	p := player(g)
	ri := rival_at(g, p.location)
	rival := &g.characters[ri]
	clear_messages(ui)
	say(ui, "%s does a %s move!", char_name(p), STYLE_NAME[style])
	pr := dance_roll(g, g.player, style)
	say_rolls(ui, char_name(p), &pr)
	rs := pick_rival_style(g, ri)
	if rs == .None {
		say(ui, "%s is out of moves and gives up!", char_name(rival))
		app_sfx(a, .Rival_Defeat)
		destroy_character(g, ri)
		ok_then(a, .In_Play)
		return
	}
	say(ui, "%s does a %s move!", char_name(rival), STYLE_NAME[rs])
	rr := dance_roll(g, ri, rs)
	say_rolls(ui, char_name(rival), &rr)
	if pr.total == rr.total {
		say(ui, "It's a tie! No confidence lost on either side!")
		app_sfx(a, .Tie)
		ok_then(a, .Dance_Off)
		return
	}
	if pr.total > rr.total {
		app_sfx(a, .Player_Success)
		if react(a, ri, pr.total / rr.total) {
			rival_defeat(a, ri)
			ok_then(a, .In_Play)
		} else {
			ok_then(a, .Dance_Off)
		}
		return
	}
	app_sfx(a, .Rival_Success)
	if react(a, g.player, rr.total / pr.total) {
		bux := defeat_bux(g, g.player)
		change_stat(p, .Bux, -bux)
		say(ui, "%s loses %d bux, and now has a total of %d bux!", char_name(p), bux, p.stats[.Bux])
		app_sfx(a, .Player_Defeat)
		ok_then(a, .In_Play)
	} else {
		ok_then(a, .Dance_Off)
	}
}

@(private = "file")
say_rolls :: proc(ui: ^Ui, name: string, r: ^Roll) {
	for i in 0 ..< min(r.count, MAX_SHOWN_ROLLS) {
		say(ui, "%s rolls a %d for a total of %d!", name, r.dice[i], r.totals[i])
		if i < r.count - 1 {
			say(ui, "Maximum roll! The die explodes and %s gets to re-roll!", name)
		}
	}
}

// HandleReaction: the loser of the exchange loses confidence; true when they are out of it.
@(private = "file")
react :: proc(a: ^App, who: int, anxiety: i64) -> bool {
	c := &a.game.characters[who]
	say(&a.ui, "%s loses %d confidence!", char_name(c), anxiety)
	change_stat(c, .Anxiety, anxiety)
	say(&a.ui, "%s has %d confidence remaining!", char_name(c), confidence(c))
	if confidence(c) < 1 {
		say(&a.ui, "%s has been defeated!", char_name(c))
		return true
	}
	return false
}

@(private = "file")
rival_defeat :: proc(a: ^App, ri: int) {
	g := &a.game
	ui := &a.ui
	p := player(g)
	rival := &g.characters[ri]
	sparkle := rival.stats[.Sparkle]
	change_stat(p, .Sparkle, sparkle)
	say(ui, "%s receives %d sparkle, and now has a total of %d sparkle!", char_name(p), sparkle, p.stats[.Sparkle])
	bux := defeat_bux(g, ri)
	change_stat(p, .Bux, bux)
	say(ui, "%s receives %d bux, and now has a total of %d bux!", char_name(p), bux, p.stats[.Bux])
	for slot in Equip_Slot {
		if item := rival.equip[slot]; item != 0 {
			say(ui, "%s receives %s's %s!", char_name(p), char_name(rival), ITEM_INFO[g.items[item - 1].type].name)
			add_to_inventory(g, item - 1, .Character, g.player)
		}
	}
	app_sfx(a, .Rival_Defeat)
	destroy_character(g, ri)
}

// ---------------------------------------------------------------- keys

choice_hotkey :: proc(i: int) -> u8 {
	if i < 9 {
		return u8('1' + i)
	}
	return u8('a' + (i - 9))
}

@(private = "file")
finish_typing :: proc(a: ^App) {
	ui := &a.ui
	g := &a.game
	name := string(ui.text[:ui.text_len])
	trimmed := 0
	for b in ui.text[:ui.text_len] {
		if b != ' ' {
			trimmed += 1
		}
	}
	if ui.screen == .Save_Name {
		if trimmed > 0 {
			n := save_encode(g, save_buf[:])
			ok := n > 0 && a.storage.set != nil && a.storage.set(name, save_buf[:n])
			clear_messages(ui)
			if ok {
				say(ui, "Saved as \"%s\".", name)
			} else {
				say_ink(ui, .Red, "Could not save!")
			}
			ok_then(a, .In_Play)
			return
		}
		ui_enter(a, .In_Play)
		return
	}
	// Continue
	if trimmed == 0 {
		ui_enter(a, .Main_Menu)
		return
	}
	n := -1
	if a.storage.get != nil {
		n = a.storage.get(name, save_buf[:])
	}
	if n > 0 && n <= len(save_buf) && save_decode(&load_scratch, string(save_buf[:n])) {
		rng := g.rng
		g^ = load_scratch
		g.rng = rng
		ui_enter(a, .In_Play)
		return
	}
	say_ink(ui, .Red, "Bogus save file!")
	ok_then(a, .Main_Menu)
}

app_key :: proc(a: ^App, key: i32) {
	ui := &a.ui
	if ui.typing {
		switch Key(key) {
		case .Enter:
			finish_typing(a)
		case .Backspace:
			if ui.text_len > 0 {
				ui.text_len -= 1
			}
		case .Escape:
			ui_enter(a, ui.screen == .Save_Name ? .In_Play : .Main_Menu)
		case .Up, .Down, .Left, .Right, .Page_Up, .Page_Down, .None:
		case:
			if key >= 32 && key < 127 && ui.text_len < len(ui.text) {
				ui.text[ui.text_len] = u8(key)
				ui.text_len += 1
			}
		}
		return
	}
	switch Key(key) {
	case .Up:
		if ui.choice_count > 0 {
			ui.cursor = (ui.cursor + ui.choice_count - 1) % ui.choice_count
		}
	case .Down:
		if ui.choice_count > 0 {
			ui.cursor = (ui.cursor + 1) % ui.choice_count
		}
	case .Enter:
		ui_choose(a, ui.cursor)
	case .Escape:
		if ui.choice_count > 0 {
			label := choice_label(&ui.choices[0])
			if label == "Never Mind" || label == "No" {
				ui_choose(a, 0)
			}
		}
	case .Page_Up:
		ui.scroll += 4
	case .Page_Down:
		ui.scroll = max(ui.scroll - 4, 0)
	case .Left, .Right, .Backspace, .None:
	case:
		k := key
		if k >= 'A' && k <= 'Z' {
			k += 32
		}
		if k == ' ' {
			ui_choose(a, ui.cursor)
			return
		}
		for i in 0 ..< ui.choice_count {
			if i64(choice_hotkey(i)) == i64(k) {
				ui_choose(a, i)
				return
			}
		}
	}
}

// ---------------------------------------------------------------- drawing

MSG_LEFT :: 1

Wrapped :: struct {
	msg:        int,
	start, end: int,
}

// Where the choice list begins and how many rows it shows.
choice_layout :: proc(ui: ^Ui, grid_rows: int) -> (first_row, rows, first_index: int) {
	if ui.typing {
		return grid_rows - 2, 1, 0
	}
	rows = min(ui.choice_count, grid_rows - 8)
	first_row = grid_rows - 1 - rows
	if ui.choice_count > rows {
		first_index = clamp(ui.cursor - rows / 2, 0, ui.choice_count - rows)
	}
	return
}

app_draw :: proc(a: ^App, grid: ^Grid) {
	ui := &a.ui
	grid_clear(grid)

	grid.cols = a.cols
	grid.rows = a.rows
	msg_width := a.cols - 2
	first_row, rows, first_index := choice_layout(ui, a.rows)
	prompt_row := first_row - 1
	if ui.typing && ui.saves_len > 0 {
		prompt_row -= 2
	}
	msg_bottom := prompt_row - 2 // blank row above the prompt
	msg_top := 1
	if ui.screen == .Title {
		msg_top = draw_banner(grid, a.cols)
	}

	// Messages: wrapped, newest at the bottom, PageUp scrolls back.
	lines: [512]Wrapped
	n := 0
	text: [MESSAGE_CAP]u8
	for i in 0 ..< ui.message_count {
		m := &ui.messages[i]
		len_ := cp437_encode(text[:], message_text(m))
		start := 0
		for {
			end, next := wrap_line(text[:len_], start, msg_width)
			if n < len(lines) {
				lines[n] = Wrapped{i, start, end}
				n += 1
			}
			if next >= len_ {
				break
			}
			start = next
		}
	}
	if ui.screen == .Title {
		// Under the banner, not at the bottom.
		row := msg_top + 1
		for li in 0 ..< n {
			w := lines[li]
			m := &ui.messages[w.msg]
			len_ := cp437_encode(text[:], message_text(m))
			seg := text[w.start:min(w.end, len_)]
			grid_bytes(grid, max((a.cols - len(seg)) / 2, 0), row, seg, u8(m.ink))
			row += 1
		}
	} else {
		avail := msg_bottom - msg_top + 1
		max_scroll := max(n - avail, 0)
		ui.scroll = min(ui.scroll, max_scroll)
		last := n - 1 - ui.scroll
		// Text that fits starts at the top, as on the original's console; more scrolls from the bottom.
		row := n <= avail ? msg_top + n - 1 : msg_bottom
		for li := last; li >= 0 && row >= msg_top; li -= 1 {
			w := lines[li]
			m := &ui.messages[w.msg]
			len_ := cp437_encode(text[:], message_text(m))
			grid_bytes(grid, MSG_LEFT, row, text[w.start:min(w.end, len_)], u8(m.ink))
			row -= 1
		}
		if ui.scroll > 0 {
			grid_text(grid, a.cols - 14, prompt_row - 1, "(PgDn: newer)", u8(Ink.Gray))
		}
		if last - avail + 1 > 0 {
			grid_text(grid, a.cols - 14, 0, "(PgUp: older)", u8(Ink.Gray))
		}
	}

	// Prompt and choices.
	if ui.prompt_len > 0 {
		grid_text(grid, MSG_LEFT, prompt_row, string(ui.prompt[:ui.prompt_len]), u8(ui.prompt_ink))
	}
	if ui.typing {
		if ui.saves_len > 0 {
			saved: [256]u8
			k := 0
			for b in ui.saves[:ui.saves_len] {
				if k < len(saved) {
					saved[k] = b == '\n' ? ',' : b
					k += 1
				}
			}
			for k > 0 && saved[k - 1] == ',' {
				k -= 1
			}
			label := "Saved: "
			grid_text(grid, MSG_LEFT, prompt_row + 1, label, u8(Ink.Gray))
			grid_bytes(grid, MSG_LEFT + len(label), prompt_row + 1, saved[:min(k, max(a.cols - 2 - len(label), 0))], u8(Ink.Gray))
		}
		row := first_row
		c := grid_text(grid, MSG_LEFT, row, "> ", u8(Ink.White))
		grid_bytes(grid, c, row, ui.text[:ui.text_len], u8(Ink.White))
		grid_put(grid, c + ui.text_len, row, '_', u8(Ink.Yellow))
		return
	}
	for r in 0 ..< rows {
		i := first_index + r
		ch := &ui.choices[i]
		attr := u8(Ink.Default)
		if i == ui.cursor {
			attr = u8(Ink.Pink) | ATTR_INVERSE
		}
		row := first_row + r
		if i == ui.cursor {
			for c in MSG_LEFT ..< a.cols - 1 {
				grid_put(grid, c, row, ' ', attr)
			}
		}
		grid_put(grid, MSG_LEFT, row, choice_hotkey(i), attr)
		grid_put(grid, MSG_LEFT + 1, row, '.', attr)
		grid_text(grid, MSG_LEFT + 3, row, choice_label(ch), attr)
	}
	if ui.choice_count > rows {
		if first_index > 0 {
			grid_put(grid, a.cols - 2, first_row, 0x18, u8(Ink.Gray))
		}
		if first_index + rows < ui.choice_count {
			grid_put(grid, a.cols - 2, first_row + rows - 1, 0x19, u8(Ink.Gray))
		}
	}
}

// A tap or click on a grid cell: selects and activates the choice under it.
app_tap :: proc(a: ^App, col, row: int) {
	ui := &a.ui
	if ui.typing {
		return
	}
	first_row, rows, first_index := choice_layout(ui, a.rows)
	if row >= first_row && row < first_row + rows {
		ui_choose(a, first_index + (row - first_row))
	}
}

// True when the page should bring up a keyboard (touch devices).
app_wants_text :: proc(a: ^App) -> bool {
	return a.ui.typing
}
