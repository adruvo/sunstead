class_name Palette
extends RefCounted
## Colours used by code (theme builder, HUD drawing). They follow docs/art-bible.md: lime
## wash paper, ink text, sun gold focus. Run tools/build_theme.cmd after a change.

const BACKGROUND_DEEP: Color = Color("17485a")
const BACKGROUND: Color = Color("2a221e")
const BACKGROUND_GLOW: Color = Color("3e9c98")
const SURFACE: Color = Color("f3e9d6")
const SURFACE_RAISED: Color = Color("fbf4e6")
const SURFACE_HOVER: Color = Color("fff9ee")
const OUTLINE: Color = Color("d9c7a6")
const OUTLINE_BRIGHT: Color = Color("b79b6c")
const TEXT: Color = Color("2a221e")
const TEXT_DIM: Color = Color("6b5a4c")
const TEXT_ON_DARK: Color = Color("fbf4e6")
const ACCENT: Color = Color("f2b33d")
const ACCENT_BRIGHT: Color = Color("ffcb5c")
const ACCENT_TEXT: Color = Color("2a221e")
const ACCENT_DEEP: Color = Color("8a5a0e")
const SHADE: Color = Color("41557f")
const EMBER: Color = Color("e0743a")
const DUSK: Color = Color("5a4775")

## Set by Settings. When on, gains and losses use orange and blue, never red against green
## (the icons stay either way).
static var color_safe: bool = false


static func positive() -> Color:
	return Color("f09a2e") if color_safe else Color("e9b640")


static func negative() -> Color:
	return Color("3f6fd8") if color_safe else Color("c2433a")


## Colour of a building's wish (sun wish gold, shade wish blue), same in both modes.
static func wish(wants_light: bool) -> Color:
	return ACCENT if wants_light else SHADE
