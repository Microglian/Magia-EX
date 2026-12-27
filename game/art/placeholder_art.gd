class_name PlaceholderArt
extends RefCounted
## Draws simple stand-in figures for units that have no picture yet.
## All of them face left, like the real pictures.

const SKIN: String = "#ffe3d3"
## Hair, dress, accent and hair length for each girl.
const GIRLS: Dictionary[String, Array] = {
	"s1_lead": ["#2c4a86", "#f6f8ff", "#7ab8ee", 226],
	"s1_president": ["#f2b52c", "#3a2d2a", "#f08a1c", 176],
	"s1_c": ["#2a2036", "#4a2a68", "#c02a48", 108],
	"s1_d": ["#cfe0cf", "#eef4ff", "#a9b86a", 236],
	"s1_e": ["#a8794e", "#f2efdc", "#74843a", 92],
	"s2_lead": ["#f79ac0", "#fff4f8", "#e0608f", 160],
	"s2_tsundere": ["#d9402c", "#3a1f28", "#e8372a", 200],
	"s2_kuudere": ["#24477e", "#eaf3ff", "#2b74b8", 90],
	"s2_airhead": ["#e8c08a", "#fff6e2", "#ee5a68", 150],
	"s2_bookworm": ["#1f1a24", "#3a1a26", "#9c1c3a", 232],
	"s3_hero": ["#f0a04a", "#fff6ea", "#ff8a2b", 118],
	"s3_lancer": ["#2f2745", "#efeaff", "#7a4de0", 210],
	"s3_brains": ["#7fd6dc", "#f1fdff", "#2fa9c4", 104],
	"s3_brawn": ["#e2403a", "#fff0ee", "#c2182f", 150],
	"s3_heart": ["#cfe3a8", "#fbfff2", "#6fb457", 196],
}
const DEFAULT_GIRL: Array = ["#b9a3e6", "#ffffff", "#8a6fd0", 140]


## The unit's own colour, for effects such as the EX technique band.
static func accent(unit: UnitData) -> Color:
	return Color(GIRLS.get(unit.character_id, DEFAULT_GIRL)[2] as String)


static func draw(unit: UnitData, is_back: bool) -> Image:
	var body: String = PlaceholderOthers.draw(unit.id, is_back)
	match unit.id:
		"ghoul_crawler":
			body = _crawler(is_back)
		"ghoul_spitter":
			body = _spitter(is_back)
		"demon_stalker":
			body = _stalker(is_back)
		"demon_colossus":
			body = _colossus(is_back)
		_ when body == "":
			body = _girl(GIRLS.get(unit.character_id, DEFAULT_GIRL), is_back)
	var image := Image.new()
	image.load_svg_from_string(
		'<svg xmlns="http://www.w3.org/2000/svg" width="240" height="320" viewBox="0 0 240 320">'
		+ body + "</svg>", 1.6
	)
	return image


static func _girl(look: Array, is_back: bool) -> String:
	var hair: String = look[0]
	var dress: String = look[1]
	var accent: String = look[2]
	var length: int = look[3]
	var ink: String = ' stroke="#33233f" stroke-width="3" stroke-linejoin="round"'
	var long_hair: String = (
		'<path d="M74 70 C52 120 66 %d 84 %d C120 %d 150 %d 164 %d C182 %d 186 110 164 66 Z" fill="%s"%s/>'
		% [length, length + 20, length + 6, length + 6, length + 22, length, hair, ink]
	)
	var legs: String = (
		'<path d="M98 228 L92 296 L80 306 L108 306 L114 230 Z" fill="%s"%s/>' % [SKIN, ink]
		+ '<path d="M126 228 L132 298 L122 308 L150 308 L148 228 Z" fill="%s"%s/>' % [SKIN, ink]
		+ '<path d="M94 272 L90 298 L78 308 L110 308 L111 272 Z" fill="%s"%s/>' % [accent, ink]
		+ '<path d="M129 272 L131 299 L120 310 L152 310 L149 272 Z" fill="%s"%s/>' % [accent, ink]
	)
	var clothes: String = (
		'<path d="M90 146 L66 196 L76 202 L104 164 Z" fill="%s"%s/>' % [SKIN, ink]
		+ '<path d="M146 146 L174 192 L164 200 L134 164 Z" fill="%s"%s/>' % [SKIN, ink]
		+ '<path d="M96 136 L144 136 L142 186 L180 240 C140 256 98 256 60 240 L98 186 Z" fill="%s"%s/>' % [dress, ink]
		+ '<path d="M60 240 C98 256 140 256 180 240 L172 228 C138 242 100 242 68 228 Z" fill="%s"/>' % accent
		+ '<path d="M97 180 L143 180 L143 190 L97 190 Z" fill="%s"/>' % accent
	)
	var bow: String = (
		'<path d="M120 150 L98 138 L98 164 Z M120 150 L142 138 L142 164 Z" fill="%s"%s/>' % [accent, ink]
	)
	var fringe: String = (
		'<path d="M70 86 C62 26 176 18 172 88 C164 74 156 66 148 60 C142 74 132 76 126 62 C116 78 104 80 98 66 C90 80 78 82 70 86 Z" fill="%s"%s/>'
		% [hair, ink]
	)
	var face: String = (
		'<path d="M76 84 C72 124 96 138 114 138 C138 138 166 124 166 84 C160 40 82 40 76 84 Z" fill="%s"%s/>' % [SKIN, ink]
		+ '<ellipse cx="94" cy="98" rx="7" ry="12" fill="%s"/><ellipse cx="132" cy="98" rx="8" ry="12" fill="%s"/>' % [accent, accent]
		+ '<circle cx="92" cy="93" r="3" fill="#fff"/><circle cx="130" cy="93" r="3" fill="#fff"/>'
		+ '<path d="M85 88 Q94 80 102 88 M122 88 Q132 79 142 88" fill="none" stroke="#33233f" stroke-width="4"/>'
		+ '<path d="M104 121 Q110 126 117 121" fill="none" stroke="#b04a5a" stroke-width="3"/>'
	)
	if is_back:
		var cap: String = '<path d="M72 92 C60 20 178 18 170 92 C160 124 84 126 72 92 Z" fill="%s"%s/>' % [hair, ink]
		return legs + clothes + bow.replace("150", "184").replace("138", "170").replace("164", "200") + long_hair + cap
	return long_hair + legs + clothes + bow + face + fringe


static func _crawler(is_back: bool) -> String:
	var ink: String = ' stroke="#17131c" stroke-width="4" stroke-linejoin="round"'
	var body: String = (
		'<path d="M150 170 L196 250 L190 312 L214 312 L216 244 L178 160 Z" fill="#7d7a74"%s/>' % ink
		+ '<path d="M96 110 C150 84 200 116 196 190 C180 232 120 226 104 196 Z" fill="#8b8780"%s/>' % ink
		+ '<path d="M108 150 L58 228 L22 304 L34 312 L46 290 L50 312 L62 292 L72 238 L128 178 Z" fill="#7d7a74"%s/>' % ink
		+ '<path d="M140 210 L128 262 L140 312 L162 312 L150 262 L168 214 Z" fill="#6c6963"%s/>' % ink
		+ '<path d="M36 118 C34 66 96 60 112 94 C124 132 96 160 68 158 C48 156 36 142 36 118 Z" fill="#a09b92"%s/>' % ink
	)
	if is_back:
		return body
	return body + (
		'<ellipse cx="58" cy="110" rx="10" ry="7" fill="#26222b"/><ellipse cx="88" cy="106" rx="7" ry="10" fill="#26222b"/>'
		+ '<circle cx="58" cy="110" r="2" fill="#d8d4c8"/><circle cx="88" cy="106" r="2" fill="#d8d4c8"/>'
		+ '<path d="M50 138 L92 134" stroke="#26222b" stroke-width="5"/>'
	)


static func _spitter(is_back: bool) -> String:
	var ink: String = ' stroke="#17131c" stroke-width="4" stroke-linejoin="round"'
	var body: String = (
		'<path d="M78 256 L72 312 L102 312 L108 262 Z M142 262 L146 312 L178 312 L168 252 Z" fill="#6f7263"%s/>' % ink
		+ '<path d="M56 196 C40 120 190 108 194 196 C198 280 60 288 56 196 Z" fill="#8f927c"%s/>' % ink
		+ '<circle cx="86" cy="222" r="13" fill="#b9b45a"/><circle cx="150" cy="180" r="17" fill="#b9b45a"/><circle cx="158" cy="236" r="10" fill="#b9b45a"/>'
		+ '<path d="M88 146 C70 86 74 50 104 44 C136 42 146 84 138 142 Z" fill="#a3a592"%s/>' % ink
	)
	if is_back:
		return body
	return body + (
		'<ellipse cx="92" cy="76" rx="6" ry="6" fill="#201d24"/><ellipse cx="118" cy="74" rx="9" ry="5" fill="#201d24"/>'
		+ '<ellipse cx="98" cy="112" rx="15" ry="20" fill="#3a2a2e"/><path d="M98 128 L94 168" stroke="#c9c263" stroke-width="7"/>'
	)


static func _stalker(is_back: bool) -> String:
	var ink: String = ' stroke="#0d0a12" stroke-width="4" stroke-linejoin="round"'
	var body: String = (
		'<path d="M128 130 L232 34 L220 112 L238 164 L196 158 L176 206 Z" fill="#3b2440"%s/>' % ink
		+ '<path d="M104 130 L14 58 L30 124 L6 168 L54 162 L78 204 Z" fill="#4a2c4f"%s/>' % ink
		+ '<path d="M96 112 L140 112 L150 200 L132 262 L146 314 L120 276 L102 318 L104 256 L86 196 Z" fill="#2a1b30"%s/>' % ink
		+ '<path d="M86 88 L74 36 L100 62 L118 48 L134 62 L162 30 L150 92 C140 124 98 126 86 88 Z" fill="#34213a"%s/>' % ink
	)
	if is_back:
		return body
	return body + (
		'<path d="M92 82 L110 88 L94 92 Z M124 88 L144 80 L142 92 Z M108 72 L116 72 L112 80 Z" fill="#ff3b3b"/>'
		+ '<path d="M96 104 L104 100 L110 108 L118 100 L126 108 L136 100" fill="none" stroke="#e8dcd0" stroke-width="3"/>'
	)


static func _colossus(is_back: bool) -> String:
	var ink: String = ' stroke="#120a0a" stroke-width="4" stroke-linejoin="round"'
	var body: String = (
		'<path d="M70 210 L58 314 L104 314 L112 224 Z M130 224 L140 314 L190 314 L172 208 Z" fill="#3a2323"%s/>' % ink
		+ '<path d="M48 108 C60 56 180 52 196 108 L184 226 C150 246 92 246 60 226 Z" fill="#4b2b29"%s/>' % ink
		+ '<path d="M52 108 L12 178 L8 268 L44 276 L48 196 L78 150 Z M190 108 L226 176 L234 266 L198 276 L190 196 L166 150 Z" fill="#432725"%s/>' % ink
		+ '<path d="M92 72 L70 14 L104 44 L136 44 L172 12 L150 72 C144 98 100 98 92 72 Z" fill="#5a3431"%s/>' % ink
		+ '<path d="M80 130 L104 160 L92 200 M150 126 L140 170 L160 206 M116 110 L122 150" fill="none" stroke="#ff7a2a" stroke-width="5"/>'
	)
	if is_back:
		return body
	return body + (
		'<circle cx="106" cy="64" r="5" fill="#ffb02a"/><circle cx="136" cy="62" r="5" fill="#ffb02a"/><circle cx="120" cy="54" r="4" fill="#ffb02a"/>'
		+ '<path d="M100 80 L142 78" stroke="#ff7a2a" stroke-width="6"/>'
		+ '<ellipse cx="118" cy="190" rx="22" ry="30" fill="#ff7a2a"/><ellipse cx="118" cy="194" rx="12" ry="18" fill="#ffd27a"/>'
	)
