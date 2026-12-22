class_name Palette
extends RefCounted
## Colors used by code (theme builder, custom drawing). Change the look of a game here,
## then run tools/build_theme.cmd to regenerate the theme resource.

const BACKGROUND_DEEP: Color = Color("0a0e19")
const BACKGROUND: Color = Color("111829")
const BACKGROUND_GLOW: Color = Color("1d2a4d")
const SURFACE: Color = Color("171f36")
const SURFACE_RAISED: Color = Color("222c4b")
const SURFACE_HOVER: Color = Color("2c3961")
const OUTLINE: Color = Color("35426d")
const OUTLINE_BRIGHT: Color = Color("5567a3")
const TEXT: Color = Color("eef2fb")
const TEXT_DIM: Color = Color("9ca8c9")
const ACCENT: Color = Color("ffb454")
const ACCENT_BRIGHT: Color = Color("ffc878")
const ACCENT_TEXT: Color = Color("1d1404")

## Set by Settings. When on, meaning is never carried by red against green.
static var color_safe: bool = false


static func positive() -> Color:
	return Color("4cc9f0") if color_safe else Color("5fd38d")


static func negative() -> Color:
	return Color("f77f00") if color_safe else Color("ff6b6b")


static func pickup() -> Color:
	return Color("4cc9f0") if color_safe else Color("59e0c2")
