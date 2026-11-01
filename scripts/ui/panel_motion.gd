extends RefCounted
class_name PanelMotion


static func reveal(card: Control, settings: GameSettings) -> void:
	if card == null:
		return
	if card.has_meta("reveal"):
		var old: Variant = card.get_meta("reveal")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		card.remove_meta("reveal")
	card.scale = Vector2.ONE
	if not GameSettings.allows_motion(settings):
		return
	var pivot := card.size * 0.5
	if card.size.x < 2.0:
		pivot = card.custom_minimum_size * 0.5
	card.pivot_offset = pivot
	card.scale = Vector2(0.97, 0.97)
	var tween := card.create_tween()
	tween.tween_property(card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	card.set_meta("reveal", tween)
