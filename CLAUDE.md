# CLAUDE.md

Dance Princess Gwendolyn, the Pacifist Jam (Honest Jam IV) game of July 2022 (repo unarchived and renamed from `DancePrincessGwendolyn` on December 17, 2026). The VB.NET original (`src/`, Spectre.Console, a SQLite store) and its committed Windows and Linux builds were removed on December 17, 2026; read them from history at commit `e7c0009` when the original's behaviour is in question. The game is `odin/` (one package, `dpg`: rules in `world.odin` and `data.odin`, screens in `screens.odin`, saves in `save.odin`; `web.odin` is the browser layer) and `odin/web/index.html`. Context lives in the vault: `bok-of-splorr/splorr/Games/Dance Princess Gwendolyn.md` (read `Home.md`'s standing rules first).

- Never `git push` unless the user says so. "Push" is `git push`; "ship" is itch.io (`tools/ship.sh --push`, or `shippit.sh --push`). Do not run either unless told, and check Coxswain's `ship_today` first (one ship a day).
- Read `QUIRKS.md` before "fixing" anything odd, and add new oddities there. The original's behaviour is deliberate until the user says otherwise (the Bollywood cap and the equip-over loss were fixed at the user's word, December 17, 2026).
- Tests: `tools/test.sh` (native tests plus the wasm build with vet flags). `int` is 32 bits on `js_wasm32`; keep big buffers at package level, not on the stack.
- The font is DINOBYTE (`assets/dinobyte`, CC BY 4.0, unmodified). Screenshots come from real frames: `tools/make_shots.sh`. The cover: `tools/make_cover.py`.
- The `Sfx` enum order must match `TUNES` in `odin/web/index.html`.
- The itch page (`dance-princess-gwendolyn`) has the 2022 `windows` and `linux` butler channels; the browser build is the new `html` channel. On ship day the native downloads come off the page in the dashboard (ports rule).
- The footer's "Send feedback" link stays hidden until the page gets a LootLocker game (`LL_KEY`), which is the author's call.
- GitHub Pages: from `main` `/docs` (update with `tools/pages.sh`, commit, push; push and enabling Pages only when the user says so).
