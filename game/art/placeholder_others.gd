class_name PlaceholderOthers
extends RefCounted
## Stand-in figures for soldiers, civilians, ghouls, demons and witches. They face left.

const INK: String = ' stroke="#17131c" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"'
## Hair, jacket, skirt or trousers.
const CIVILIANS: Dictionary[String, Array] = {
	"civilian_1": ["#4a3a34", "#53607a", "#39435a"],
	"civilian_2": ["#d8d4d0", "#a07f9a", "#6b5a72"],
	"civilian_3": ["#6b4630", "#f2f0e6", "#c0504a"],
}


## The figure, or "" if there is none for this unit.
static func draw(unit_id: String, is_back: bool) -> String:
	if CIVILIANS.has(unit_id):
		return _person(CIVILIANS[unit_id], is_back)
	if unit_id.begins_with("soldier_"):
		return _soldier(unit_id, is_back)
	match unit_id:
		"ghoul_hulk":
			return _hulk(is_back)
		"ghoul_reacher":
			return _reacher(is_back)
		"ghoul_clerk":
			return _clerk(is_back)
		"ghoul_hummer":
			return _hummer(is_back)
		"demon_eye":
			return _eye(is_back)
		"demon_stilt":
			return _stilt(is_back)
		"demon_maw":
			return _maw(is_back)
		"demon_mother":
			return _mother(is_back)
		"puppet_thread":
			return _puppet(is_back)
		"witch_thread", "witch_thread_2":
			return _witch(is_back, false)
		"witch_thread_3":
			return _witch(is_back, true)
	return ""


static func _path(shape: String, fill: String) -> String:
	return '<path d="%s" fill="%s"%s/>' % [shape, fill, INK]


static func _line(shape: String, color: String, width: float) -> String:
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % [shape, color, width]


static func _dot(x: float, y: float, rx: float, ry: float, color: String) -> String:
	return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s"/>' % [x, y, rx, ry, color]


static func _face() -> String:
	return (
		_dot(96, 96, 6, 9, "#3a2b2b") + _dot(128, 96, 6, 9, "#3a2b2b")
		+ _line("M104 118 L116 118", "#a0564e", 3)
	)


static func _person(look: Array, is_back: bool) -> String:
	var hair: String = look[0]
	var jacket: String = look[1]
	var legs: String = look[2]
	var body: String = (
		_path("M92 220 L90 300 L78 310 L110 310 L116 222 Z M122 222 L128 310 L156 310 L148 300 L146 220 Z", legs)
		+ _path("M90 146 L70 206 L84 212 L104 170 Z M146 146 L168 206 L154 212 L134 170 Z", jacket)
		+ _path("M92 140 L146 140 L152 230 L86 230 Z", jacket)
	)
	if is_back:
		return body + _path("M72 96 C62 30 176 30 168 96 C160 134 80 134 72 96 Z", hair)
	return (
		body + _path("M76 92 C74 128 98 140 116 140 C140 140 164 128 162 92 C158 46 80 46 76 92 Z", "#f6d9c4")
		+ _face() + _path("M70 92 C64 30 174 26 168 92 C156 72 140 70 124 66 C108 76 84 72 70 92 Z", hair)
	)


static func _soldier(unit_id: String, is_back: bool) -> String:
	var cloth: String = "#5b6a56"
	var body: String = (
		_path("M90 222 L86 296 L74 310 L112 310 L116 224 Z M124 224 L128 310 L164 310 L150 296 L148 222 Z", "#465244")
		+ _path("M88 144 L62 200 L80 210 L104 172 Z M148 144 L176 200 L160 210 L134 172 Z", cloth)
		+ _path("M88 138 L150 138 L154 232 L84 232 Z", cloth)
		+ _path("M94 158 L144 158 L144 200 L94 200 Z", "#3c4638")
	)
	var tool: String = ""
	match unit_id:
		"soldier_shield":
			tool = _path("M38 140 L92 132 L96 262 L66 282 L40 264 Z", "#7f8d9b") + _line("M52 164 L84 160", "#dfe8ee", 5)
		"soldier_antiair":
			tool = _path("M34 88 L176 154 L168 176 L26 110 Z", "#707a5c") + _dot(31, 98, 7, 12, "#23261d")
		"soldier_medic":
			tool = _path("M46 196 L92 196 L92 236 L46 236 Z", "#f3f1ea") + _line("M69 204 L69 228 M57 216 L81 216", "#c8353a", 6)
		"soldier_engineer":
			tool = _line("M52 236 L84 158", "#8a5b35", 8) + _path("M66 142 L104 156 L98 172 L60 158 Z", "#a8adb5")
		_:
			tool = _path("M22 176 L120 176 L146 200 L138 212 L108 194 L22 190 Z", "#3a3f45")
	var head: String = _path("M80 96 C80 128 100 138 116 138 C138 138 158 128 158 96 Z", "#f2d2ba")
	var helmet: String = _path("M66 96 C64 34 172 32 172 92 L172 102 L60 104 Z", "#6c7b63")
	if unit_id == "soldier_medic":
		helmet += _dot(98, 70, 13, 13, "#f3f1ea") + _line("M98 62 L98 78 M90 70 L106 70", "#c8353a", 5)
	if is_back:
		return tool + body + head + helmet
	return body + head + _dot(98, 112, 5, 7, "#3a2b2b") + _dot(126, 112, 5, 7, "#3a2b2b") + helmet + tool


static func _hulk(is_back: bool) -> String:
	var body: String = (
		_path("M66 250 L58 312 L104 312 L110 262 Z M132 262 L138 312 L190 312 L178 246 Z", "#646a5e")
		+ _path("M44 120 C60 66 184 70 202 130 C222 210 196 276 122 276 C48 276 22 200 44 120 Z", "#80867a")
		+ _path("M48 128 L14 200 L20 262 L46 262 L50 206 L78 160 Z M196 130 L226 206 L218 266 L192 264 L190 210 L168 164 Z", "#747a6e")
		+ _path("M92 86 C84 40 146 36 144 86 C140 108 98 108 92 86 Z", "#99a092")
		+ _line("M70 170 C90 184 92 210 78 230 M160 150 C146 170 152 196 170 206 M110 130 L124 156 L112 180", "#4e3b56", 4)
	)
	if is_back:
		return body
	return body + _dot(106, 76, 4, 6, "#1b181f") + _dot(130, 72, 7, 4, "#1b181f") + _line("M100 92 L136 90", "#1b181f", 5)


static func _reacher(is_back: bool) -> String:
	var body: String = (
		_path("M106 206 L92 312 L112 312 L124 214 Z M128 210 L140 312 L160 312 L148 206 Z", "#6e6a70")
		+ _path("M100 104 L152 104 L148 216 L104 216 Z", "#8a868c")
		+ _line("M104 114 L44 60 L20 170 L8 286 M8 286 L2 306 M8 286 L14 308 M8 286 L26 304", "#17131c", 19)
		+ _line("M104 114 L44 60 L20 170 L8 286 M8 286 L2 306 M8 286 L14 308 M8 286 L26 304", "#8a868c", 11)
		+ _line("M148 114 L204 48 L220 170 L228 290 M228 290 L218 308 M228 290 L236 308", "#17131c", 19)
		+ _line("M148 114 L204 48 L220 170 L228 290 M228 290 L218 308 M228 290 L236 308", "#7b777d", 11)
		+ _path("M100 74 C98 22 154 22 152 74 L142 112 L112 112 Z", "#a5a1a7")
	)
	if is_back:
		return body
	return body + _dot(114, 66, 6, 11, "#1b181f") + _dot(138, 66, 6, 11, "#1b181f") + _dot(126, 96, 5, 9, "#1b181f")


static func _clerk(is_back: bool) -> String:
	var body: String = (
		_path("M112 214 L106 312 L132 312 L138 220 Z M142 216 L148 312 L176 312 L168 210 Z", "#2f3038")
		+ _path("M70 128 C96 90 176 98 180 160 L176 222 L108 224 L104 180 Z", "#3b3d48")
		+ _path("M96 160 L66 230 L78 240 L118 184 Z", "#34363f")
		+ _path("M30 118 C36 74 98 78 96 124 C94 164 60 176 42 158 C32 148 28 136 30 118 Z", "#a29d93")
		+ _path("M34 104 C44 64 102 70 98 116 C82 98 58 94 34 104 Z", "#26232a")
		+ _path("M54 228 L92 220 L96 246 L58 254 Z", "#ece6d6")
	)
	if is_back:
		return body
	return body + _line("M38 128 C44 122 48 122 52 128 M62 130 C68 124 74 124 78 130", "#1b181f", 4) + _line("M42 146 C52 158 66 158 76 146", "#7a1f28", 5)


static func _hummer(is_back: bool) -> String:
	var body: String = (
		_path("M98 232 L92 312 L114 312 L118 236 Z M130 236 L134 312 L158 312 L150 232 Z", "#77766c")
		+ _path("M92 150 L152 150 L166 244 L78 244 Z", "#b7b1a0")
		+ _path("M96 158 L70 120 L82 90 L96 96 L92 120 L114 150 Z M148 158 L176 122 L166 92 L152 98 L154 122 L132 150 Z", "#97958a")
		+ _path("M78 88 C74 30 170 30 166 88 C162 136 82 136 78 88 Z", "#a9a79c")
	)
	if is_back:
		return body
	return body + (
		_line("M94 80 L110 76 M134 76 L150 80", "#1b181f", 5) + _dot(122, 106, 11, 15, "#2b2029")
		+ _line("M46 60 C34 74 34 98 46 112 M28 48 C10 70 10 102 28 124", "#c9a4d8", 5)
	)


static func _eye(is_back: bool) -> String:
	var body: String = (
		_line("M88 206 C70 240 92 260 74 306 M118 214 C126 250 104 268 120 314 M150 206 C172 236 150 262 172 300", "#17131c", 15)
		+ _line("M88 206 C70 240 92 260 74 306 M118 214 C126 250 104 268 120 314 M150 206 C172 236 150 262 172 300", "#6a2f52", 8)
		+ _path("M22 132 C30 40 210 36 220 128 C216 226 34 230 22 132 Z", "#55304f")
	)
	if is_back:
		return body + _line("M70 90 C100 120 100 160 70 190 M150 80 C130 120 140 160 176 184", "#8a4a78", 5)
	return body + (
		_dot(104, 128, 58, 46, "#efe6dc") + _dot(88, 128, 27, 34, "#c0392f") + _dot(84, 128, 9, 26, "#150a12")
		+ _dot(180, 84, 14, 10, "#efe6dc") + _dot(177, 84, 5, 7, "#c0392f") + _dot(186, 166, 11, 8, "#efe6dc")
		+ _dot(183, 166, 4, 6, "#c0392f") + _dot(120, 60, 11, 7, "#efe6dc") + _dot(117, 60, 4, 5, "#c0392f")
	)


static func _stilt(is_back: bool) -> String:
	var body: String = (
		_line("M108 112 L84 200 L92 314 M132 112 L160 196 L148 314 M100 96 L58 156 L66 240 M142 96 L186 150 L178 236", "#17131c", 13)
		+ _line("M108 112 L84 200 L92 314 M132 112 L160 196 L148 314 M100 96 L58 156 L66 240 M142 96 L186 150 L178 236", "#4a3b5c", 7)
		+ _path("M96 70 L146 70 L142 126 L102 126 Z", "#5c4a70")
		+ _path("M92 48 C92 6 150 6 150 48 L138 80 L106 80 Z", "#e8e0d6")
	)
	if is_back:
		return body
	return body + _dot(110, 44, 6, 9, "#1b0f1a") + _dot(134, 44, 6, 9, "#1b0f1a") + _line("M108 66 L134 64", "#b03040", 4)


static func _maw(is_back: bool) -> String:
	var body: String = (
		_path("M44 252 L34 312 L82 312 L92 264 Z M150 264 L158 312 L206 312 L196 250 Z", "#5a2030")
		+ _path("M14 170 C12 60 226 56 228 168 C230 296 16 298 14 170 Z", "#7a2c3c")
		+ _path("M58 92 L42 40 L88 76 Z M164 74 L204 36 L188 92 Z", "#4a1a28")
	)
	if is_back:
		return body
	var teeth: String = ""
	for i: int in 7:
		var x: int = 40 + i * 24
		teeth += _path("M%d 166 L%d 166 L%d 196 Z M%d 244 L%d 244 L%d 216 Z" % [x, x + 22, x + 11, x, x + 22, x + 11], "#efe3cf")
	return body + (
		_path("M34 164 C70 146 170 146 210 164 C214 246 180 256 122 256 C60 256 30 240 34 164 Z", "#1d0810") + teeth
		+ _dot(84, 120, 13, 8, "#ffcf4a") + _dot(150, 116, 13, 8, "#ffcf4a") + _dot(80, 120, 4, 7, "#1d0810") + _dot(146, 116, 4, 7, "#1d0810")
	)


static func _mother(is_back: bool) -> String:
	var body: String = (
		_path("M34 314 C16 214 58 150 120 150 C186 150 226 214 208 314 Z", "#57505c")
		+ _path("M92 78 L150 78 L160 176 L82 176 Z", "#8d8793")
		+ _line("M90 104 L44 150 L30 214 M152 104 L198 150 L212 212", "#17131c", 19)
		+ _line("M90 104 L44 150 L30 214 M152 104 L198 150 L212 212", "#8d8793", 11)
		+ _path("M84 60 C78 6 164 4 158 60 C190 110 172 150 176 190 C160 160 160 110 152 84 L92 84 C82 110 84 160 66 188 C68 148 52 108 84 60 Z", "#2a2530")
		+ _dot(78, 236, 21, 24, "#9d97a4") + _dot(130, 212, 17, 20, "#a7a1ae") + _dot(166, 256, 22, 25, "#938d9a") + _dot(112, 274, 19, 21, "#a7a1ae")
	)
	if is_back:
		return body
	var faces: String = ""
	for at: Vector2 in [Vector2(78, 236), Vector2(130, 212), Vector2(166, 256), Vector2(112, 274)]:
		faces += _dot(at.x - 6, at.y - 4, 3, 5, "#1b181f") + _dot(at.x + 6, at.y - 4, 3, 5, "#1b181f") + _dot(at.x, at.y + 9, 4, 6, "#1b181f")
	return body + faces + (
		_path("M96 50 C98 30 146 30 146 50 L140 80 L102 80 Z", "#b7b1bc")
		+ _dot(110, 54, 5, 8, "#1b181f") + _dot(132, 54, 5, 8, "#1b181f") + _line("M108 72 C116 66 126 66 134 72", "#6a1a2a", 4)
	)


static func _puppet(is_back: bool) -> String:
	var body: String = (
		_line("M120 0 L120 60 M64 0 L58 158 M178 0 L184 158", "#c02a3a", 3)
		+ _line("M104 226 L98 262 L94 306 M136 226 L142 262 L148 306 M96 146 L70 154 L58 164 M146 146 L172 152 L184 164", "#17131c", 17)
		+ _line("M104 226 L98 262 L94 306 M136 226 L142 262 L148 306 M96 146 L70 154 L58 164 M146 146 L172 152 L184 164", "#cfa77a", 9)
		+ _path("M94 134 L148 134 L164 232 L78 232 Z", "#8f3b46")
		+ _path("M82 94 C82 46 160 46 160 94 C158 132 84 132 82 94 Z", "#e4c39a")
	)
	if is_back:
		return body
	return body + (
		_line("M96 84 L110 98 M110 84 L96 98 M130 84 L144 98 M144 84 L130 98", "#2a1b1b", 5)
		+ _line("M104 112 L138 112 M110 106 L110 118 M121 106 L121 118 M132 106 L132 118", "#2a1b1b", 3)
	)


## A woman past thirty with a heavy jaw, sunken eyes and thread in place of hair.
static func _witch(is_back: bool, is_unravelled: bool) -> String:
	var dress: String = "#3a1a2c" if not is_unravelled else "#5a1420"
	var threads: String = (
		"M84 40 C40 60 30 130 44 200 M92 34 C60 70 56 150 70 210 M150 34 C184 70 192 140 178 210 M158 42 C206 70 214 130 198 196"
	)
	if is_unravelled:
		threads += (
			" M84 40 C30 30 8 80 4 150 M158 42 C210 26 236 80 238 150 M60 230 C20 240 6 280 10 316"
			+ " M180 230 C220 240 236 280 230 316 M100 24 C80 6 60 4 40 12 M140 24 C164 4 190 6 206 16"
		)
	var body: String = (
		_line(threads, "#2a0d16", 9) + _line(threads, "#b0283a", 5)
		+ _path("M88 126 L154 126 C160 180 200 240 204 314 L36 314 C42 240 82 180 88 126 Z", dress)
		+ _line("M94 140 L58 190 L84 214 M148 140 L186 186 L160 214", "#17131c", 19)
		+ _line("M94 140 L58 190 L84 214 M148 140 L186 186 L160 214", dress, 12)
		+ _line("M60 268 L180 268 M52 290 L190 290", "#8a6a2c", 3)
	)
	var hair: String = _path("M74 78 C58 8 184 6 168 78 L172 110 C160 70 146 54 122 52 C98 54 82 70 70 110 Z", "#7c1c2c")
	if is_back:
		return body + _path("M72 84 C60 12 182 12 170 84 C166 132 76 132 72 84 Z", "#7c1c2c")
	return body + (
		_path("M80 74 C78 104 88 136 118 140 C150 136 162 104 160 74 C156 40 84 40 80 74 Z", "#d8c3b2")
		+ _dot(100, 86, 11, 9, "#8a6a78") + _dot(136, 86, 11, 9, "#8a6a78") + _dot(99, 87, 6, 3.5, "#f4e6c8") + _dot(135, 87, 6, 3.5, "#f4e6c8")
		+ _dot(97, 87, 2, 3, "#9a1020") + _dot(133, 87, 2, 3, "#9a1020") + _line("M86 74 L110 80 M150 72 L126 80", "#4a1420", 4)
		+ _line("M118 88 L110 106 L118 108", "#9a7a6c", 3) + _line("M98 120 C110 114 126 114 142 120", "#7a1426", 5)
		+ _line("M88 104 L96 114 M152 104 L144 114 M104 66 L132 66", "#a88c7c", 2) + hair
		+ _path("M42 178 L52 182 L86 236 L74 240 Z M88 178 L78 182 L46 236 L58 240 Z", "#b9bec8")
	)
