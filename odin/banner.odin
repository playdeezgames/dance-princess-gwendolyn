package dpg

// The title. The original drew "Dance Princess Gwendolyn" as FIGlet text in pink; this draws it in
// block glyphs, one word to a line, when the grid is wide enough, and as plain text otherwise.

@(private = "file")
GLYPH_H :: 5

@(private = "file")
glyph :: proc(ch: u8) -> [GLYPH_H]string {
	switch ch {
	case 'A': return {" ## ", "#  #", "####", "#  #", "#  #"}
	case 'C': return {" ###", "#   ", "#   ", "#   ", " ###"}
	case 'D': return {"### ", "#  #", "#  #", "#  #", "### "}
	case 'E': return {"####", "#   ", "### ", "#   ", "####"}
	case 'G': return {" ###", "#   ", "# ##", "#  #", " ###"}
	case 'I': return {"###", " # ", " # ", " # ", "###"}
	case 'L': return {"#   ", "#   ", "#   ", "#   ", "####"}
	case 'N': return {"#  #", "## #", "# ##", "#  #", "#  #"}
	case 'O': return {" ## ", "#  #", "#  #", "#  #", " ## "}
	case 'P': return {"### ", "#  #", "### ", "#   ", "#   "}
	case 'R': return {"### ", "#  #", "### ", "# # ", "#  #"}
	case 'S': return {" ###", "#   ", " ## ", "   #", "### "}
	case 'W': return {"#   #", "#   #", "# # #", "## ##", "#   #"}
	case 'Y': return {"#  #", "#  #", " ## ", " ## ", " ## "}
	}
	return {"    ", "    ", "    ", "    ", "    "}
}

@(private = "file")
BANNER_WORDS := [3]string{"DANCE", "PRINCESS", "GWENDOLYN"}

@(private = "file")
word_width :: proc(w: string) -> int {
	width := 0
	for i in 0 ..< len(w) {
		width += len(glyph(w[i])[0]) + 1
	}
	return width - 1
}

// Draws the title at the top; returns the first free row below it.
draw_banner :: proc(grid: ^Grid, cols: int) -> int {
	widest := 0
	for w in BANNER_WORDS {
		widest = max(widest, word_width(w))
	}
	ink := u8(Ink.Pink)
	if widest > cols - 2 {
		grid_text_centered(grid, 2, "Dance Princess Gwendolyn", ink)
		return 3
	}
	row := 1
	for w in BANNER_WORDS {
		x0 := (cols - word_width(w)) / 2
		for i in 0 ..< len(w) {
			rows := glyph(w[i])
			for y in 0 ..< GLYPH_H {
				for x in 0 ..< len(rows[y]) {
					if rows[y][x] == '#' {
						grid_put(grid, x0 + x, row + y, 0xDB, ink)
					}
				}
			}
			x0 += len(rows[0]) + 1
		}
		row += GLYPH_H + 1
	}
	return row
}
