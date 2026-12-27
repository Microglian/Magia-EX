class_name ShopScreen
extends RunScreen
## Spending money.

var _offers := GridContainer.new()
var _leave_button: Button


func find_parts(id: String) -> Array[Control]:
	match id:
		"offers":
			return [_offers]
		"leave":
			return [_leave_button]
	return []



func build() -> void:
	heading(tr("SHOP_TITLE"), tr("SHOP_HINT"))
	var grid: GridContainer = _offers
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i: int in run.stock.size():
		grid.add_child(_offer(i))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(grid)
	add_child(center)
	var leave: Button = RunWidgets.main_button(tr("SHOP_LEAVE"), _leave)
	_leave_button = leave
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(leave)


func _offer(index: int) -> Button:
	var offer: Dictionary = run.stock[index]
	var kind: String = offer["kind"]
	var rules: RunRules = Content.run_rules()
	var title: String = tr("SHOP_%s" % kind.to_upper())
	var details: String = ""
	var color := Color("ff9fc8")
	match kind:
		"item":
			var item: ItemData = Content.item(offer["id"] as String)
			title = "%s\n%s" % [RunText.stars(item.rarity), tr(item.name_key)]
			details = RunText.item(item)
			color = RunWidgets.rarity_color(item.rarity)
		"ticket":
			title += " ×%d" % offer["left"]
			details = tr("SHOP_TICKET_HINT")
		"heal":
			details = tr("SHOP_HEAL_HINT").format({"amount": rules.heal_percent})
		"revive":
			details = tr("SHOP_REVIVE_HINT").format({"amount": rules.revive_percent})
	var words: VBoxContainer = RunWidgets.column(3)
	var name_label: Label = RunWidgets.wrapped(title, 17, 250)
	name_label.add_theme_font_override("font", GameTheme.BOLD_FONT)
	words.add_child(name_label)
	var more: Label = RunWidgets.wrapped(details, 13, 250, GameTheme.SOFT)
	more.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_child(more)
	var price: String = tr("RUN_MONEY").format({"amount": offer["price"]})
	if offer["left"] <= 0:
		price = tr("SHOP_SOLD")
	words.add_child(GameTheme.label(price, 18, true, Color("ffd873")))
	var result: Button = RunWidgets.card(words, color, Vector2(284, 180), buy.bind(index))
	result.disabled = not run.can_buy(index)
	if result.disabled:
		result.modulate.a = 0.6
	return result


func buy(index: int) -> void:
	if run.stock[index]["kind"] == "revive":
		pick_member(tr("PICK_RETIRED"), func(member: RunMember) -> bool: return member.retired,
			func(member: RunMember) -> void: _buy(index, member))
	else:
		_buy(index, null)


func _buy(index: int, target: RunMember) -> void:
	if run.buy(index, target):
		changed.emit()


func _leave() -> void:
	if run.leave():
		changed.emit()
