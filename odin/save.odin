package dpg

import "core:strconv"

// Saves are plain text: a header, then one line per location, route, living character and item.
// Every number is range-checked on load, so a damaged or foreign save is refused ("Bogus save
// file!", as the original said when the database had no player).

SAVE_HEADER :: "DPG1"
SAVE_CAP :: 1 << 18

// Large buffers live here, not on the wasm stack.
save_buf: [SAVE_CAP]u8
load_scratch: Game

@(private = "file")
Writer :: struct {
	buf: []u8,
	n:   int,
	bad: bool,
}

@(private = "file")
w_str :: proc(w: ^Writer, s: string) {
	if w.n + len(s) > len(w.buf) {
		w.bad = true
		return
	}
	copy(w.buf[w.n:], s)
	w.n += len(s)
}

@(private = "file")
w_int :: proc(w: ^Writer, v: i64) {
	tmp: [24]u8
	w_str(w, " ")
	w_str(w, strconv.write_int(tmp[:], v, 10))
}

// Writes the game into buf; returns the byte count, or 0 if it did not fit.
save_encode :: proc(g: ^Game, buf: []u8) -> int {
	w := Writer{buf = buf}
	w_str(&w, SAVE_HEADER)
	w_str(&w, "\nP")
	w_int(&w, i64(g.player))
	w_int(&w, g.stamp)
	for i in 0 ..< g.location_count {
		l := &g.locations[i]
		w_str(&w, "\nL")
		w_int(&w, i64(l.type))
		w_int(&w, i64(l.style))
	}
	for i in 0 ..< g.route_count {
		r := &g.routes[i]
		w_str(&w, "\nR")
		w_int(&w, i64(r.type))
		w_int(&w, i64(r.from))
		w_int(&w, i64(r.to))
		w_int(&w, i64(r.dest))
	}
	for i in 0 ..< MAX_CHARACTERS {
		c := &g.characters[i]
		if !c.alive {
			continue
		}
		w_str(&w, "\nC")
		w_int(&w, i64(i))
		w_int(&w, i64(c.type))
		w_int(&w, i64(c.location))
		for s in Stat {
			if s != .None {
				w_int(&w, c.stats[s])
			}
		}
		for slot in Equip_Slot {
			if slot != .None {
				w_int(&w, i64(c.equip[slot]))
			}
		}
	}
	for i in 0 ..< MAX_ITEMS {
		it := &g.items[i]
		if !it.alive {
			continue
		}
		w_str(&w, "\nI")
		w_int(&w, i64(i))
		w_int(&w, i64(it.type))
		w_int(&w, i64(it.owner))
		w_int(&w, i64(it.who))
		w_int(&w, it.stamp)
	}
	w_str(&w, "\nE\n")
	return w.bad ? 0 : w.n
}

@(private = "file")
Reader :: struct {
	s:   string,
	pos: int,
	bad: bool,
}

@(private = "file")
r_skip :: proc(r: ^Reader) {
	for r.pos < len(r.s) && r.s[r.pos] == ' ' {
		r.pos += 1
	}
}

@(private = "file")
r_int :: proc(r: ^Reader, lo, hi: i64) -> i64 {
	r_skip(r)
	start := r.pos
	if r.pos < len(r.s) && r.s[r.pos] == '-' {
		r.pos += 1
	}
	for r.pos < len(r.s) && r.s[r.pos] >= '0' && r.s[r.pos] <= '9' {
		r.pos += 1
	}
	v, ok := strconv.parse_i64(r.s[start:r.pos], 10)
	if !ok || r.pos - start > 19 || v < lo || v > hi {
		r.bad = true
		return lo
	}
	return v
}

@(private = "file")
r_line :: proc(r: ^Reader) -> u8 {
	for r.pos < len(r.s) && (r.s[r.pos] == '\n' || r.s[r.pos] == '\r') {
		r.pos += 1
	}
	if r.pos >= len(r.s) {
		r.bad = true
		return 0
	}
	c := r.s[r.pos]
	r.pos += 1
	return c
}

// Reads a save into g; false (with g unspecified) if it is not a whole, sound save.
save_decode :: proc(g: ^Game, text: string) -> bool {
	g^ = {}
	if len(text) < len(SAVE_HEADER) || text[:len(SAVE_HEADER)] != SAVE_HEADER {
		return false
	}
	r := Reader{s = text, pos = len(SAVE_HEADER)}
	BIG :: i64(1) << 50
	if r_line(&r) != 'P' {
		return false
	}
	g.player = int(r_int(&r, 0, MAX_CHARACTERS - 1))
	g.stamp = r_int(&r, 0, BIG)
	for !r.bad {
		kind := r_line(&r)
		switch kind {
		case 'L':
			if g.location_count >= MAX_LOCATIONS {
				return false
			}
			l := &g.locations[g.location_count]
			l.type = Location_Type(r_int(&r, 1, i64(max(Location_Type))))
			l.style = Dance_Style(r_int(&r, 0, i64(max(Dance_Style))))
			g.location_count += 1
		case 'R':
			if g.route_count >= MAX_ROUTES {
				return false
			}
			rt := &g.routes[g.route_count]
			rt.type = Location_Type(r_int(&r, i64(Location_Type.Gravel_Road), i64(max(Location_Type))))
			rt.from = int(r_int(&r, 0, MAX_LOCATIONS - 1))
			rt.to = int(r_int(&r, 0, MAX_LOCATIONS - 1))
			rt.dest = int(r_int(&r, 0, MAX_LOCATIONS - 1))
			g.route_count += 1
		case 'C':
			i := int(r_int(&r, 0, MAX_CHARACTERS - 1))
			c := &g.characters[i]
			if c.alive {
				return false
			}
			c.alive = true
			c.type = Character_Type(r_int(&r, 1, i64(max(Character_Type))))
			c.location = int(r_int(&r, 0, MAX_LOCATIONS - 1))
			for s in Stat {
				if s != .None {
					c.stats[s] = r_int(&r, -BIG, BIG)
				}
			}
			for slot in Equip_Slot {
				if slot != .None {
					c.equip[slot] = int(r_int(&r, 0, MAX_ITEMS))
				}
			}
		case 'I':
			i := int(r_int(&r, 0, MAX_ITEMS - 1))
			it := &g.items[i]
			if it.alive {
				return false
			}
			it.alive = true
			it.type = Item_Type(r_int(&r, 1, i64(max(Item_Type))))
			it.owner = Owner(r_int(&r, 1, i64(max(Owner))))
			it.who = int(r_int(&r, 0, max(MAX_LOCATIONS, MAX_CHARACTERS) - 1))
			it.stamp = r_int(&r, 0, BIG)
		case 'E':
			return !r.bad && save_valid(g)
		case:
			return false
		}
	}
	return false
}

// Cross-checks a loaded save: every index points at something that exists.
@(private = "file")
save_valid :: proc(g: ^Game) -> bool {
	if g.location_count == 0 || g.route_count == 0 {
		return false
	}
	p := &g.characters[g.player]
	if !p.alive || p.type != .Gwendolyn {
		return false
	}
	for i in 0 ..< g.route_count {
		r := &g.routes[i]
		if r.from >= g.location_count || r.to >= g.location_count || r.dest >= g.location_count {
			return false
		}
	}
	for i in 0 ..< MAX_CHARACTERS {
		c := &g.characters[i]
		if !c.alive {
			continue
		}
		if c.location >= g.location_count {
			return false
		}
		for slot in Equip_Slot {
			e := c.equip[slot]
			if e == 0 {
				continue
			}
			it := &g.items[e - 1]
			if !it.alive || it.owner != .Equipped || it.who != i || ITEM_INFO[it.type].slot != slot {
				return false
			}
		}
	}
	for i in 0 ..< MAX_ITEMS {
		it := &g.items[i]
		if !it.alive {
			continue
		}
		switch it.owner {
		case .None:
			return false
		case .Location:
			if it.who >= g.location_count {
				return false
			}
		case .Character, .Equipped:
			if it.who >= MAX_CHARACTERS || !g.characters[it.who].alive {
				return false
			}
			if it.owner == .Equipped && g.characters[it.who].equip[ITEM_INFO[it.type].slot] != i + 1 {
				return false
			}
		}
	}
	g.started = true
	return true
}
