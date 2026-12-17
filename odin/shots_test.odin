#+build !js
package dpg

import "core:fmt"
import "core:os"
import "core:testing"

// Writes the itch.io screenshots' frames as grid dumps (tools/make_shots.sh renders them to PNG).
// Off unless built with -define:SHOTS=true.
SHOTS :: #config(SHOTS, false)

@(private = "file")
shot_app: App

@(private = "file")
dump :: proc(a: ^App, name: string) {
	grid: Grid
	app_draw(a, &grid)
	buf := make([dynamic]u8, 0, 2 + grid.cols * grid.rows * 2)
	defer delete(buf)
	append(&buf, u8(grid.cols), u8(grid.rows))
	for r in 0 ..< grid.rows {
		for c in 0 ..< grid.cols {
			append(&buf, grid.cells[r][c].ch, grid.cells[r][c].attr)
		}
	}
	path := fmt.tprintf("build/shots/%s.grid", name)
	_ = os.write_entire_file(path, buf[:])
}

@(private = "file")
pick :: proc(a: ^App, label: string) {
	for i in 0 ..< a.ui.choice_count {
		if choice_label(&a.ui.choices[i]) == label {
			ui_choose(a, i)
			return
		}
	}
}

@(test)
screenshots :: proc(t: ^testing.T) {
	when !SHOTS {
		return
	}
	os.make_directory("build/shots")
	a := &shot_app
	app_init(a, 2022, {})
	dump(a, "1-title")
	pick(a, "Ok")
	pick(a, "Start")
	dump(a, "2-intro")
	pick(a, "Ok")
	dump(a, "3-town")
	pick(a, "DANCE OFF!!")
	dump(a, "4-dance-off")
	ui_choose(a, 0)
	dump(a, "5-dance-move")
	pick(a, "Ok")
	if a.ui.screen == .Dance_Off {
		pick(a, "Give Up!")
	}
	pick(a, "Profile")
	dump(a, "6-profile")
	pick(a, "Ok")
	player(&a.game).stats[.Bux] = 120
	pick(a, "Go Shopping!")
	dump(a, "7-shop")
}
