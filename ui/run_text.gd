class_name RunText
extends RefCounted
## Words for items, results and girls in a run, written from the data.


static func text(key: String, values: Dictionary = {}) -> String:
	return String(TranslationServer.translate(key)).format(values)


static func stars(rarity: int) -> String:
	return "★".repeat(rarity)


static func unit_name(unit_id: String) -> String:
	return text(Content.unit(unit_id).name_key)


## The speaker of a line: a girl's name, or the name written in the scene.
static func speaker_name(speaker: String) -> String:
	if EventData.is_character(speaker):
		for unit: UnitData in Content.units():
			if unit.character_id == speaker:
				return text(unit.name_key)
	return text(speaker)


static func stat_line(stat: String, amount: int, is_percent: bool) -> String:
	return "%s %+d%s" % [text("STAT_%s" % stat.to_upper()), amount, "%" if is_percent else ""]


static func item(data: ItemData) -> String:
	var lines: PackedStringArray = []
	for stat: String in data.stat_percent:
		lines.append(stat_line(stat, data.stat_percent[stat], true))
	for stat: String in data.stat_add:
		lines.append(stat_line(stat, data.stat_add[stat], false))
	for id: String in data.passive_ids:
		lines.append(passive(Content.passive(id)))
	for line: String in data.use:
		lines.append(preview(line))
	return "\n".join(lines)


## When it happens, and what then happens to whom.
static func passive(data: PassiveData) -> String:
	var trigger: String = PassiveData.Trigger.find_key(data.trigger)
	var effects: PackedStringArray = []
	for effect: EffectData in data.effects:
		var shown: EffectData = effect
		if effect.to == EffectData.To.SELF:
			shown = effect.duplicate()
			shown.to = EffectData.To.TARGETS
		var line: String = AbilityText.effect_line(shown)
		if effect.to == EffectData.To.TARGETS and data.trigger != PassiveData.Trigger.TURN_STARTED:
			line = text("CAUSED_%s" % trigger, {"effect": line})
		effects.append(line)
	return text("TRIGGER_%s%s" % [trigger, "_NEAR" if data.within > 0 else ""], {
		"effects": ", ".join(effects), "within": data.within,
	})


## What a result line will do, shown before choosing. See RunResult.
static func preview(line: String) -> String:
	var words: PackedStringArray = line.split(" ", false)
	var amount: int = words[-1].to_int()
	var values: Dictionary = {"amount": absi(amount), "sign": "+" if amount >= 0 else "−"}
	if words[0] in RunResult.WITH_WHO:
		values["who"] = _who(words[1])
	match words[0]:
		"boost":
			values["stat"] = stat_line(words[2], amount, words[2] not in RunMember.PLAIN_STATS)
		"learn":
			values["name"] = text(Content.ability(words[2]).name_key)
			values["details"] = AbilityText.describe(Content.ability(words[2])).replace("\n", ". ")
		"item":
			values["name"] = text(Content.item(words[1]).name_key)
		"soldier":
			values["name"] = unit_name(words[1])
		"random_item", "girl":
			values["stars"] = stars(amount)
		"fight":
			return text("RESULT_FIGHT_%s" % words[1].to_upper())
	return text("RESULT_%s" % words[0].to_upper(), values)


static func _who(who: String) -> String:
	match who:
		"all", "lead", "weakest", "target":
			return text("WHO_%s" % who.to_upper())
	return speaker_name(who)


## What a result did. `happened` comes from RunResult.apply().
static func happened(event: Dictionary) -> String:
	var amount: int = event.get("amount", 0)
	var id: String = event.get("id", "")
	var names: PackedStringArray = []
	for unit_id: String in event.get("who", []):
		names.append(unit_name(unit_id))
	var values: Dictionary = {
		"amount": absi(amount), "sign": "+" if amount >= 0 else "−", "who": ", ".join(names),
	}
	match event["what"]:
		"boost":
			values["stat"] = stat_line(id, amount, id not in RunMember.PLAIN_STATS)
		"learn":
			values["name"] = text(Content.ability(id).name_key)
			return text("DONE_LEARN", values)
		"item":
			values["name"] = "%s %s" % [stars(Content.item(id).rarity), text(Content.item(id).name_key)]
		"girl", "soldier":
			values["name"] = unit_name(id)
			return text("DONE_JOINED", values)
		"fight":
			return text("RESULT_FIGHT_ANY")
		"train_soldiers":
			return text("RESULT_TRAIN_SOLDIERS", values)
	if event.has("who") and names.is_empty():
		return ""
	return text("RESULT_%s" % String(event["what"]).to_upper(), values)
