class_name AbilityText
extends RefCounted
## Writes ability descriptions from the data, so that words and numbers always agree.


static func describe(ability: AbilityData) -> String:
	var lines: PackedStringArray = [_aim_line(ability)]
	for effect: EffectData in ability.effects:
		lines.append(effect_line(effect))
	var notes: PackedStringArray = []
	if ability.is_quick:
		notes.append(_text("NOTE_QUICK"))
	if ability.winds_up:
		notes.append(_text("NOTE_WINDS_UP"))
	if ability.once_per_battle:
		notes.append(_text("NOTE_ONCE"))
	if ability.cooldown > 0:
		notes.append(_text("NOTE_COOLDOWN", {"turns": ability.cooldown}))
	if not ability.needs_sight and ability.aim != AbilityData.Aim.SELF:
		notes.append(_text("NOTE_NO_SIGHT"))
	if not notes.is_empty():
		lines.append(" ".join(notes))
	return "\n".join(lines)


static func _aim_line(ability: AbilityData) -> String:
	var affects: String = _text("AFFECTS_%s" % AbilityData.Affects.find_key(ability.affects))
	var shape: String = _text("SHAPE_%s" % GridShapes.Shape.find_key(ability.shape), {
		"reach": ability.reach, "count": ability.chain_count, "width": ability.width * 2 + 1,
	})
	match ability.aim:
		AbilityData.Aim.SELF:
			if ability.shape == GridShapes.Shape.SINGLE:
				return _text("AIM_SELF")
			return _text("AIM_AROUND", {"shape": shape, "affects": affects})
		AbilityData.Aim.DIRECTION:
			return _text("AIM_DIRECTION", {"shape": shape, "affects": affects})
	if ability.shape == GridShapes.Shape.SINGLE:
		if ability.aim == AbilityData.Aim.CELL:
			return _text("AIM_CELL", {"range": ability.attack_range})
		return _text("AIM_ONE_%s" % AbilityData.Affects.find_key(ability.affects), {
			"range": ability.attack_range,
		})
	return _text("AIM_AREA", {"range": ability.attack_range, "shape": shape, "affects": affects})


static func effect_line(effect: EffectData) -> String:
	var key: String = "EFFECT_%s" % EffectData.Kind.find_key(effect.kind)
	var values: Dictionary = {
		"power": effect.power, "turns": effect.turns, "distance": effect.distance,
		"height": effect.power_per_height,
		"stat": _text("STAT_%s" % EffectData.Stat.find_key(effect.stat)),
	}
	match effect.kind:
		EffectData.Kind.STATUS:
			var status: StatusData = Content.status(effect.status_id)
			values["status"] = _text(status.name_key)
			values["details"] = status_details(status)
		EffectData.Kind.MOVE:
			key += "_%s" % EffectData.Push.find_key(effect.push)
		EffectData.Kind.TIMELINE:
			key += "_%s" % EffectData.Shift.find_key(effect.shift)
		EffectData.Kind.TERRAIN:
			key += "_%s" % EffectData.Terrain.find_key(effect.terrain)
		EffectData.Kind.RESOURCE:
			key += "_%s" % EffectData.Gauge.find_key(effect.gauge)
			values["power"] = "%+d" % effect.power
		EffectData.Kind.SUMMON:
			values["unit"] = _text(Content.unit(effect.summon_id).name_key)
		EffectData.Kind.DAMAGE:
			if effect.power_per_height > 0:
				key += "_BY_HEIGHT"
	var line: String = _text(key, values)
	match effect.to:
		EffectData.To.SELF:
			line = _text("TO_SELF", {"effect": line})
		EffectData.To.ENEMIES:
			line = _text("TO_ENEMIES", {"effect": line})
		EffectData.To.ALLIES:
			line = _text("TO_ALLIES", {"effect": line})
	if effect.when != EffectData.When.ALWAYS:
		var status_name: String = ""
		if effect.when_status != "":
			status_name = _text(Content.status(effect.when_status).name_key)
		line = _text("WHEN_%s" % EffectData.When.find_key(effect.when), {
			"effect": line, "status": status_name,
		})
	return line


## What a status does, such as "Attack +25%, Magic +25%".
static func status_details(status: StatusData) -> String:
	var parts: PackedStringArray = []
	for stat: String in status.stat_percent:
		parts.append("%s %+d%%" % [_text("STAT_%s" % stat.to_upper()), status.stat_percent[stat]])
	if status.blocks_move:
		parts.append(_text("DETAIL_BLOCKS_MOVE"))
	if status.blocks_turn:
		parts.append(_text("DETAIL_BLOCKS_TURN"))
	if status.nullifies_spell:
		parts.append(_text("DETAIL_NULLIFIES"))
	if status.draws_attacks:
		parts.append(_text("DETAIL_DRAWS_ATTACKS"))
	if status.gives_cover:
		parts.append(_text("DETAIL_COVER"))
	if status.follow_up_power > 0:
		parts.append(_text("DETAIL_FOLLOW_UP", {"power": status.follow_up_power}))
	if status.damage_percent > 0:
		parts.append(_text("DETAIL_DAMAGE", {"power": status.damage_percent}))
	if status.ends_when_hurt:
		parts.append(_text("DETAIL_ENDS_WHEN_HURT"))
	return ", ".join(parts)


static func _text(key: String, values: Dictionary = {}) -> String:
	return String(TranslationServer.translate(key)).format(values)
