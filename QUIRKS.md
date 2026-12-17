# Quirks

What the July 2022 original does that may look odd, and is kept on purpose in the port. The rules are a port of the VB.NET original (`src/`, removed from the tree on December 17, 2026; read it from history at commit `e7c0009` when in doubt). Then the things the port changed.

## Kept

- **A rival out of moves gives up**, leaves, and Gwendolyn gets no sparkle, bux or trophy for it.
- **Give Up plays no sound.**
- **The enthusiasm trainer's offer** says "An additional point of confidence" (the original's wording; it trains enthusiasm).
- **"Visit TapDancing Trainer"** has no space, and the ice cream flavour is spelled "Pistacchio", as in the original.
- **Gwendolyn's six dice** (d4, d6, d8, d10, d12, d20) are dealt to the six styles at random each game, with 24 divided by the die size as the uses.
- **Losing** costs a sixth to a third of Gwendolyn's bux; rivals who lose drop their dice-rolled bux, and champs their trophy.

## Changed

- **Bollywood trains like the other styles** (fixed December 17, 2026, at the author's word). The original capped the Bollywood skill at the Bollywood *maximum uses* (a copy-paste slip in `BollywoodSkillDescriptor`), so training could lower a d12 to a d4.
- **Equipping into an occupied slot returns the old piece to the inventory** (fixed December 17, 2026, at the author's word). The original's store replaced the slot's row, and the old outfit, bling or footwear was lost.
- No Quit on the main menu (a web page cannot quit).
- Saves are named slots in the browser's storage (the original wrote files next to the program). The filename prompt lists the saves there are, and saving says where it saved.
- The tunes the original played with `Console.Beep` play as a soft square wave in the browser, and the footer has a sound on/off switch. The title tune waits for the first key or tap (browsers allow no sound before one).
- Escape picks "Never Mind" or "No" where that is the first choice; the menus also take number and letter keys, the arrow keys and taps.
- The title is drawn in block letters in the game's font instead of the original's FIGlet banner, and on a narrow phone screen it falls back to one line.
