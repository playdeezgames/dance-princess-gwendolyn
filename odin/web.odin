#+build js
package dpg

import "base:runtime"

foreign import host "env"

@(default_calling_convention = "contextless")
foreign host {
	// Hands the grid to the page, which blits glyphs from the font sheet.
	present :: proc(cells: [^]Cell, cols, rows, stride: i32) ---
	// Milliseconds since the epoch, used only to seed the RNG.
	now_ms :: proc() -> f64 ---
	// Plays one of the original's beep tunes (Sfx); the page queues them one after another.
	play_sfx :: proc(sfx: i32) ---
	// Named saves in localStorage. save_get returns the byte length, or -1 for none.
	save_get :: proc(name: [^]u8, name_len: i32, buf: [^]u8, cap: i32) -> i32 ---
	save_set :: proc(name: [^]u8, name_len: i32, data: [^]u8, len: i32) -> bool ---
	save_list :: proc(buf: [^]u8, cap: i32) -> i32 ---
}

@(private = "file")
app: App
@(private = "file")
grid: Grid
@(private = "file")
dirty: bool

@(private = "file")
web_get :: proc(name: string, buf: []u8) -> int {
	return int(save_get(raw_data(name), i32(len(name)), raw_data(buf), i32(len(buf))))
}

@(private = "file")
web_set :: proc(name: string, data: []u8) -> bool {
	return save_set(raw_data(name), i32(len(name)), raw_data(data), i32(len(data)))
}

@(private = "file")
web_list :: proc(buf: []u8) -> int {
	return max(int(save_list(raw_data(buf), i32(len(buf)))), 0)
}

main :: proc() {
	t := now_ms()
	app_init(&app, u64(t), Storage{get = web_get, set = web_set, list = web_list})
	after_event()
}

// odin.js calls this every animation frame.
@(export)
step :: proc(dt: f64) -> bool {
	context = runtime.default_context()
	if dirty {
		// Cleared before present: the page may call set_layout from inside present.
		dirty = false
		app_draw(&app, &grid)
		present(&grid.cells[0][0], i32(app.cols), i32(app.rows), MAX_COLS)
	}
	return true
}

@(export)
on_key :: proc "c" (key: i32) {
	context = runtime.default_context()
	app_key(&app, key)
	after_event()
}

// The window shape changed: true for a tall window (phone in portrait).
@(export)
set_layout :: proc "c" (portrait: bool) {
	context = runtime.default_context()
	app_set_layout(&app, portrait)
	dirty = true
}

// A click or tap on a grid cell.
@(export)
on_tap :: proc "c" (col, row: i32) {
	context = runtime.default_context()
	app_tap(&app, int(col), int(row))
	after_event()
}

@(export)
wants_text :: proc "c" () -> bool {
	context = runtime.default_context()
	return app_wants_text(&app)
}

@(private = "file")
after_event :: proc() {
	dirty = true
	for i in 0 ..< app.sfx_count {
		play_sfx(i32(app.sfx[i]))
	}
	app.sfx_count = 0
}
