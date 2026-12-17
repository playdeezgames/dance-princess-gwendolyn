package dpg

// The original's descriptor classes (src/DancePrincessGwendolyn.Game/*/Descriptor in git history,
// commit e7c0009), flattened into tables. Enum orders match the VB enums, and the VB dictionaries'
// key orders (which decide menu order) are kept in the *_ORDER arrays where they differ.

Dance_Style :: enum u8 {
	None,
	Ballet,
	Bollywood,
	Cheerleading,
	Hip_Hop,
	Line_Dancing,
	Tap_Dancing,
}

// AllDanceStyles: the descriptor dictionary's key order.
ALL_STYLES := [6]Dance_Style{.Ballet, .Bollywood, .Cheerleading, .Hip_Hop, .Line_Dancing, .Tap_Dancing}

STYLE_NAME := [Dance_Style]string {
	.None         = "",
	.Ballet       = "Ballet",
	.Bollywood    = "Bollywood",
	.Cheerleading = "Cheerleading",
	.Hip_Hop      = "Hip Hop",
	.Line_Dancing = "Line Dancing",
	.Tap_Dancing  = "Tap Dancing",
}

// The in-play menu's trainer labels (MenuItemTexts.vb; "TapDancing" has no space there).
STYLE_TRAINER_TEXT := [Dance_Style]string {
	.None         = "",
	.Ballet       = "Visit Ballet Trainer",
	.Bollywood    = "Visit Bollywood Trainer",
	.Cheerleading = "Visit Cheerleading Trainer",
	.Hip_Hop      = "Visit Hip Hop Trainer",
	.Line_Dancing = "Visit Line Dancing Trainer",
	.Tap_Dancing  = "Visit TapDancing Trainer",
}

Stat :: enum u8 {
	None,
	Confidence,
	Enthusiasm,
	Anxiety,
	Ennui,
	Ballet_Skill,
	Bollywood_Skill,
	Cheerleading_Skill,
	Hip_Hop_Skill,
	Line_Dancing_Skill,
	Tap_Dancing_Skill,
	Ballet_Uses,
	Bollywood_Uses,
	Cheerleading_Uses,
	Hip_Hop_Uses,
	Line_Dancing_Uses,
	Tap_Dancing_Uses,
	Ballet_Max_Uses,
	Bollywood_Max_Uses,
	Cheerleading_Max_Uses,
	Hip_Hop_Max_Uses,
	Line_Dancing_Max_Uses,
	Tap_Dancing_Max_Uses,
	Sparkle,
	Bux,
}

style_skill :: proc(s: Dance_Style) -> Stat {
	return Stat(int(Stat.Ballet_Skill) + int(s) - 1)
}

style_uses :: proc(s: Dance_Style) -> Stat {
	return Stat(int(Stat.Ballet_Uses) + int(s) - 1)
}

style_max_uses :: proc(s: Dance_Style) -> Stat {
	return Stat(int(Stat.Ballet_Max_Uses) + int(s) - 1)
}

Character_Type :: enum u8 {
	None,
	Gwendolyn,
	Ballet_N00b,
	Bollywood_N00b,
	Cheerleading_N00b,
	Hip_Hop_N00b,
	Line_Dancing_N00b,
	Tap_Dancing_N00b,
	Ballet_Student,
	Bollywood_Student,
	Cheerleading_Student,
	Hip_Hop_Student,
	Line_Dancing_Student,
	Tap_Dancing_Student,
	Ballet_Diva,
	Bollywood_Diva,
	Cheerleading_Diva,
	Hip_Hop_Playa,
	Line_Dancing_Diva,
	Tap_Dancing_Diva,
	Ballet_Champ,
	Bollywood_Champ,
	Cheerleading_Champ,
	Hip_Hop_Champ,
	Line_Dancing_Champ,
	Tap_Dance_Champ,
	Dance_Queen,
}

Rank :: enum u8 {
	Player,
	N00b,
	Student,
	Diva,
	Champ,
	Queen,
}

Character_Info :: struct {
	name:  string,
	rank:  Rank,
	style: Dance_Style, // the style a rival favours (None for Gwendolyn and the Queen)
}

CHARACTER_INFO := [Character_Type]Character_Info {
	.None                 = {"", .Player, .None},
	.Gwendolyn            = {"Gwendolyn", .Player, .None},
	.Ballet_N00b          = {"Ballet N00b", .N00b, .Ballet},
	.Bollywood_N00b       = {"Bollywood N00b", .N00b, .Bollywood},
	.Cheerleading_N00b    = {"Cheerleading N00b", .N00b, .Cheerleading},
	.Hip_Hop_N00b         = {"Hip Hop N00b", .N00b, .Hip_Hop},
	.Line_Dancing_N00b    = {"Line Dancing N00b", .N00b, .Line_Dancing},
	.Tap_Dancing_N00b     = {"Tap Dancing N00b", .N00b, .Tap_Dancing},
	.Ballet_Student       = {"Ballet Student", .Student, .Ballet},
	.Bollywood_Student    = {"Bollywood Student", .Student, .Bollywood},
	.Cheerleading_Student = {"Cheerleading Student", .Student, .Cheerleading},
	.Hip_Hop_Student      = {"Hip Hop Student", .Student, .Hip_Hop},
	.Line_Dancing_Student = {"Line Dancing Student", .Student, .Line_Dancing},
	.Tap_Dancing_Student  = {"Tap Dancing Student", .Student, .Tap_Dancing},
	.Ballet_Diva          = {"Ballet Diva", .Diva, .Ballet},
	.Bollywood_Diva       = {"Bollywood Diva", .Diva, .Bollywood},
	.Cheerleading_Diva    = {"Cheerleading Diva", .Diva, .Cheerleading},
	.Hip_Hop_Playa        = {"Hip Hop Playa", .Diva, .Hip_Hop},
	.Line_Dancing_Diva    = {"Line Dancing Diva", .Diva, .Line_Dancing},
	.Tap_Dancing_Diva     = {"Tap Dancing Diva", .Diva, .Tap_Dancing},
	.Ballet_Champ         = {"Ballet Champ", .Champ, .Ballet},
	.Bollywood_Champ      = {"Bollywood Champ", .Champ, .Bollywood},
	.Cheerleading_Champ   = {"Cheerleading Champ", .Champ, .Cheerleading},
	.Hip_Hop_Champ        = {"Hip Hop Champ", .Champ, .Hip_Hop},
	.Line_Dancing_Champ   = {"Line Dancing Champ", .Champ, .Line_Dancing},
	.Tap_Dance_Champ      = {"Tap Dance Champ", .Champ, .Tap_Dancing},
	.Dance_Queen          = {"Dance Queen", .Queen, .None},
}

// Per rank: starting Confidence and Sparkle (Anxiety, Ennui and Enthusiasm start at 0 for rivals),
// the favoured style's die and uses, the other styles' die and uses, and the defeat bux in d6.
Rank_Stats :: struct {
	confidence, sparkle:  i64,
	fav_skill, fav_uses:  i64,
	other_skill, other_uses: i64,
	bux_dice:             int,
}

RANK_STATS := [Rank]Rank_Stats {
	.Player  = {10, 0, 0, 0, 0, 0, 0},
	.N00b    = {5, 5, 10, 24, 4, 1, 2},
	.Student = {10, 10, 12, 20, 6, 2, 4},
	.Diva    = {25, 25, 20, 20, 8, 5, 4},
	.Champ   = {50, 50, 20, 40, 10, 10, 8},
	.Queen   = {100, 100, 20, 100, 20, 100, 16},
}

// Gwendolyn's six dice, dealt one to each style; her uses are 24 divided by the die.
GWEN_SKILL_VALUES := [6]i64{4, 6, 8, 10, 12, 20}
GWEN_USAGE_DIVIDEND :: 24

champ_for :: proc(s: Dance_Style) -> Character_Type {
	switch s {
	case .Ballet:       return .Ballet_Champ
	case .Bollywood:    return .Bollywood_Champ
	case .Cheerleading: return .Cheerleading_Champ
	case .Hip_Hop:      return .Hip_Hop_Champ
	case .Line_Dancing: return .Line_Dancing_Champ
	case .Tap_Dancing:  return .Tap_Dance_Champ
	case .None:
	}
	return .None
}

Equip_Slot :: enum u8 {
	None,
	Feet,
	Hands,
	Head,
	Outfit,
	Bling,
}

SLOT_NAME := [Equip_Slot]string {
	.None   = "",
	.Feet   = "Feet",
	.Hands  = "Hands",
	.Head   = "Head",
	.Outfit = "Outfit",
	.Bling  = "Bling",
}

Item_Type :: enum u8 {
	None,
	Snax,
	Ballet_Slippers,
	Sandals,
	Sneakers,
	Chux,
	Cowboy_Boots,
	Tap_Shoes,
	Leotard,
	Sari,
	Cheerleader_Outfit,
	Hoodie,
	Double_Denim,
	Tuxedo_Dress,
	Ribbon,
	Bindi,
	Headband,
	Ballcap,
	Cowboy_Hat,
	Tophat,
	Baton,
	Henna_Tattoos,
	Pom_Poms,
	Microphone,
	Bullwhip,
	Cane,
	Pearl_Necklace,
	Nose_Ring,
	Class_Ring,
	Gold_Tooth,
	Silver_Belt_Buckle,
	Platinum_Cuff_Links,
	Diamond_Tiara,
}

// buffs are in ALL_STYLES order: Ballet, Bollywood, Cheerleading, Hip Hop, Line Dancing, Tap Dancing.
Item_Info :: struct {
	name:    string,
	price:   i64,
	slot:    Equip_Slot,
	buffs:   [6]i64,
	can_win: bool,
}

ITEM_INFO := [Item_Type]Item_Info {
	.None                = {"", 0, .None, {}, false},
	.Snax                = {"Snax", 10, .None, {}, false},
	.Ballet_Slippers     = {"Ballet Slippers", 50, .Feet, {1, 0, -2, -1, 0, -1}, false},
	.Sandals             = {"Sandals", 50, .Feet, {0, 1, -1, 0, -1, -2}, false},
	.Sneakers            = {"Sneakers", 50, .Feet, {-2, -1, 1, 0, -1, 0}, false},
	.Chux                = {"Chux", 50, .Feet, {-1, 0, 0, 1, -2, -1}, false},
	.Cowboy_Boots        = {"Cowboy Boots", 50, .Feet, {0, -1, -1, -2, 1, 0}, false},
	.Tap_Shoes           = {"Tap Shoes", 50, .Feet, {-1, -2, 0, -1, 0, 1}, false},
	.Leotard             = {"Leotard", 100, .Outfit, {6, 0, -12, -6, 0, -6}, false},
	.Sari                = {"Sari", 100, .Outfit, {0, 6, -6, 0, -6, -12}, false},
	.Cheerleader_Outfit  = {"Cheerleader Outfit", 100, .Outfit, {-12, -6, 6, 0, -6, 0}, false},
	.Hoodie              = {"Hoodie", 100, .Outfit, {-6, 0, 0, 6, -12, -6}, false},
	.Double_Denim        = {"Double Denim", 100, .Outfit, {0, -6, -6, -12, 6, 0}, false},
	.Tuxedo_Dress        = {"Tuxedo Dress", 100, .Outfit, {-6, -12, 0, -6, 0, 6}, false},
	.Ribbon              = {"Ribbon", 50, .Head, {2, 0, -4, -2, 0, -2}, false},
	.Bindi               = {"Bindi", 50, .Head, {0, 2, -2, 0, -2, -4}, false},
	.Headband            = {"Headband", 50, .Head, {-4, -2, 2, 0, -2, 0}, false},
	.Ballcap             = {"Ball Cap", 50, .Head, {-2, 0, 0, 2, -4, -2}, false},
	.Cowboy_Hat          = {"Cowboy Hat", 50, .Head, {0, -2, -2, -4, 2, 0}, false},
	.Tophat              = {"Top Hat", 50, .Head, {-2, -4, 0, -2, 0, 2}, false},
	.Baton               = {"Baton", 25, .Hands, {4, 0, -8, -4, 0, -4}, false},
	.Henna_Tattoos       = {"Henna Tattoos", 25, .Hands, {0, 4, -4, 0, -4, -8}, false},
	.Pom_Poms            = {"Pom Poms", 25, .Hands, {-8, -4, 4, 0, -4, 0}, false},
	.Microphone          = {"Microphone", 25, .Hands, {-4, 0, 0, 4, -8, -4}, false},
	.Bullwhip            = {"Bullwhip", 25, .Hands, {0, -4, -4, -8, 4, 0}, false},
	.Cane                = {"Cane", 25, .Hands, {-4, -8, 0, -4, 0, 4}, false},
	.Pearl_Necklace      = {"Pearl Necklace", 0, .Bling, {10, 0, 0, 0, 0, 0}, false},
	.Nose_Ring           = {"Nose Ring", 0, .Bling, {0, 10, 0, 0, 0, 0}, false},
	.Class_Ring          = {"Class Ring", 0, .Bling, {0, 0, 10, 0, 0, 0}, false},
	.Gold_Tooth          = {"Gold Tooth", 0, .Bling, {0, 0, 0, 10, 0, 0}, false},
	.Silver_Belt_Buckle  = {"Silver Belt Buckle", 0, .Bling, {0, 0, 0, 0, 10, 0}, false},
	.Platinum_Cuff_Links = {"Platinum Cufflinks", 0, .Bling, {0, 0, 0, 0, 0, 10}, false},
	.Diamond_Tiara       = {"Diamond Tiara", 0, .Bling, {10, 10, 10, 10, 10, 10}, true},
}

trophy_for :: proc(s: Dance_Style) -> Item_Type {
	switch s {
	case .Ballet:       return .Pearl_Necklace
	case .Bollywood:    return .Nose_Ring
	case .Cheerleading: return .Class_Ring
	case .Hip_Hop:      return .Gold_Tooth
	case .Line_Dancing: return .Silver_Belt_Buckle
	case .Tap_Dancing:  return .Platinum_Cuff_Links
	case .None:
	}
	return .None
}

// A town's shoppe, in the original's list order (always ending or including Snax).
SHOPPE_ITEMS := [Dance_Style][5]Item_Type {
	.None         = {.Snax, .None, .None, .None, .None}, // The Capitol
	.Ballet       = {.Ballet_Slippers, .Baton, .Leotard, .Ribbon, .Snax},
	.Bollywood    = {.Bindi, .Henna_Tattoos, .Sandals, .Sari, .Snax},
	.Cheerleading = {.Cheerleader_Outfit, .Headband, .Pom_Poms, .Snax, .Sneakers},
	.Hip_Hop      = {.Ballcap, .Chux, .Hoodie, .Microphone, .Snax},
	.Line_Dancing = {.Bullwhip, .Cowboy_Boots, .Cowboy_Hat, .Double_Denim, .Snax},
	.Tap_Dancing  = {.Cane, .Snax, .Tap_Shoes, .Tophat, .Tuxedo_Dress},
}

Location_Type :: enum u8 {
	None,
	Town,
	Capitol,
	Gravel_Road,
	Brick_Road,
	Dirt_Path,
}

LOCATION_NAME := [Location_Type]string {
	.None        = "",
	.Town        = "Town",
	.Capitol     = "The Capitol",
	.Gravel_Road = "Gravel Road",
	.Brick_Road  = "Brick Road",
	.Dirt_Path   = "Dirt Path",
}

// Towns and the Capitol have a life coach, an ice cream shoppe and a shoppe; roads have rivals.
location_is_settled :: proc(t: Location_Type) -> bool {
	return t == .Town || t == .Capitol
}

// Rivals that turn up on an empty road: gravel roads have n00bs, dirt paths students, brick roads divas.
ROAD_RIVALS := [Location_Type][6]Character_Type {
	.None        = {},
	.Town        = {},
	.Capitol     = {},
	.Gravel_Road = {.Ballet_N00b, .Bollywood_N00b, .Cheerleading_N00b, .Hip_Hop_N00b, .Line_Dancing_N00b, .Tap_Dancing_N00b},
	.Dirt_Path   = {.Ballet_Student, .Bollywood_Student, .Cheerleading_Student, .Hip_Hop_Student, .Line_Dancing_Student, .Tap_Dancing_Student},
	.Brick_Road  = {.Ballet_Diva, .Bollywood_Diva, .Cheerleading_Diva, .Hip_Hop_Playa, .Line_Dancing_Diva, .Tap_Dancing_Diva},
}

ICE_CREAM_FLAVORS := [8]string{"Vanilla", "Chocolate", "Strawberry", "Rainbow Sherbet", "Cookie Dough", "Moose Tracks", "Mint Chocolate Chip", "Pistacchio"}

// Sound effects; the platform plays their tunes (PlayStatement.vb's note strings, in index.html).
Sfx :: enum u8 {
	None,
	Title,
	Player_Success,
	Rival_Success,
	Tie,
	Recovery,
	Player_Defeat,
	Rival_Defeat,
	Win,
}
