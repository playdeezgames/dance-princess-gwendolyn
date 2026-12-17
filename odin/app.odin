package dpg

// Special key codes passed from the page; anything >= 32 is a printable character code.
Key :: enum i32 {
	None      = 0,
	Up        = 1,
	Down      = 2,
	Left      = 3,
	Right     = 4,
	Enter     = 5,
	Escape    = 6,
	Backspace = 7,
	Page_Up   = 8,
	Page_Down = 9,
}

// Named saves (the original's "Filename:" prompts). The platform supplies these: localStorage on
// the web, a table in the tests. get returns the byte count, or -1 when there is no such save.
Storage :: struct {
	get:  proc(name: string, buf: []u8) -> int,
	set:  proc(name: string, data: []u8) -> bool,
	list: proc(buf: []u8) -> int, // saved names, one per line
}

MAX_SFX :: 4

// Everything the platform owns: the game, the screen state, and the sounds the last event asked for.
App :: struct {
	game:      Game,
	ui:        Ui,
	cols:      int, // grid size in use (a layout from screen.odin)
	rows:      int,
	storage:   Storage,
	sfx:       [MAX_SFX]Sfx, // played in order by the platform, which then clears them
	sfx_count: int,
}

app_init :: proc(a: ^App, seed: u64, storage: Storage) {
	a^ = {}
	a.cols = LANDSCAPE_COLS
	a.rows = LANDSCAPE_ROWS
	a.storage = storage
	rng_seed(&a.game.rng, seed)
	ui_enter(a, .Title)
}

app_sfx :: proc(a: ^App, s: Sfx) {
	if a.sfx_count < MAX_SFX {
		a.sfx[a.sfx_count] = s
		a.sfx_count += 1
	}
}

// The page tells us the window is tall (phone in portrait) or wide.
app_set_layout :: proc(a: ^App, portrait: bool) {
	a.cols = portrait ? PORTRAIT_COLS : LANDSCAPE_COLS
	a.rows = portrait ? PORTRAIT_ROWS : LANDSCAPE_ROWS
}
