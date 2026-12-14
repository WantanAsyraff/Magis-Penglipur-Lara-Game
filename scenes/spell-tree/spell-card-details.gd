class_name SpellCardDetails extends RefCounted
## Presentation-only summaries. SpellData and typed effect Resources remain authoritative.
const CATEGORIES := ["Projectile", "Area", "Healing", "Buff", "Decast"]
const TYPES := ["Offensive", "Defensive", "Supportive", "Area", "Healing", "Recovery", "Enhancement", "Impairment", "Movement"]
const MANIFESTS := ["Melee", "Ranged", "Protective", "Utility", "Control", "Restorative"]
const DELIVERIES := ["Legacy", "Projectile", "Self", "Direct target", "Area burst", "Persistent area", "Beam", "Trap", "Summon"]

static func category(spell: SpellData) -> String:
	return _at(CATEGORIES, spell.spell_category, "Unknown") if spell else "Unknown"

static func classification(spell: SpellData) -> Array[Dictionary]:
	if spell == null: return []
	return [
		{"label": "Category", "value": category(spell)},
		{"label": "Type", "value": _at(TYPES, spell.spell_type, "Unspecified")},
		{"label": "Manifest", "value": _at(MANIFESTS, spell.spell_manifest, "Unspecified")},
		{"label": "Archetype", "value": spell.magis_archetype},
		{"label": "Comprehension", "value": spell.magis_comprehension},
		{"label": "Delivery", "value": _at(DELIVERIES, spell.delivery, "Unspecified")}
	]

static func statistics(spell: SpellData) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if spell == null: return rows
	rows.append(_row("Mana", "%d upfront" % spell.upfront_cost))
	if spell.is_channelled and spell.mana_per_second > 0: rows.append(_row("Channel mana", "%.1f / s" % spell.mana_per_second))
	rows.append(_row("Cast", "Instant" if spell.cast_time <= 0 else "%.2f s" % spell.cast_time))
	if spell.cooldown > 0: rows.append(_row("Cooldown", "%.2f s" % spell.cooldown))
	if spell.is_channelled and spell.channel_duration > 0: rows.append(_row("Channel", "%.2f s" % spell.channel_duration))
	if spell.recovery_time > 0: rows.append(_row("Recovery", "%.2f s" % spell.recovery_time))
	if spell.delivery in [SpellData.Delivery.PROJECTILE, SpellData.Delivery.DIRECT_TARGET, SpellData.Delivery.BEAM] or spell.spell_category == SpellData.SpellCategory.PROJECTILE:
		var reach: float = spell.projectile_range if spell.delivery == SpellData.Delivery.LEGACY and spell.projectile_range > 0 else spell.target_range
		if reach > 0: rows.append(_row("Range", "%.0f" % reach))
	if spell.delivery == SpellData.Delivery.BEAM and spell.beam_width > 0: rows.append(_row("Beam width", "%.0f" % spell.beam_width))
	if spell.delivery in [SpellData.Delivery.AREA_BURST, SpellData.Delivery.PERSISTENT_AREA] or spell.spell_category == SpellData.SpellCategory.AOE:
		if spell.aoe_spell_radius > 0: rows.append(_row("Radius", "%.0f" % spell.aoe_spell_radius))
		if spell.delivery == SpellData.Delivery.PERSISTENT_AREA and spell.area_duration > 0: rows.append(_row("Area duration", "%.1f s" % spell.area_duration))
	if spell.effects.is_empty():
		_append_legacy_effects(spell, rows)
	else:
		for effect in spell.effects:
			rows.append(_effect_row(effect))
	return rows

static func incantation(spell: SpellData) -> String:
	if spell == null or spell.spell_incantation.is_empty(): return "No directional incantation"
	var result: Array[String] = []
	var icons := {"up": "↑", "down": "↓", "left": "←", "right": "→"}
	for direction in spell.spell_incantation: result.append(icons.get(direction.to_lower(), direction.capitalize()))
	return "  ".join(result)

static func _append_legacy_effects(spell: SpellData, rows: Array[Dictionary]) -> void:
	if spell.projectile_damage > 0: rows.append(_row("Damage", "%.1f" % spell.projectile_damage))
	if spell.heal_amount > 0: rows.append(_row("Healing", "%.1f" % spell.heal_amount))
	if spell.heal_over_time and spell.hot_tick_heal > 0: rows.append(_row("Heal over time", "%.1f every %.1f s for %.1f s" % [spell.hot_tick_heal, spell.hot_tick_interval, spell.hot_duration]))
	if spell.knockback_force > 0: rows.append(_row("Knockback", "%.1f" % spell.knockback_force))
	if spell.spell_category == SpellData.SpellCategory.BUFF and spell.buff_magnitude != 0: rows.append(_row("Buff", "%.2f for %.1f s" % [spell.buff_magnitude, spell.buff_duration]))
	if spell.applies_slow and spell.slow_duration > 0: rows.append(_row("Slow", "%.2f for %.1f s" % [spell.slow_factor, spell.slow_duration]))
	if spell.stunnable and spell.stun_dur > 0: rows.append(_row("Stun", "%.1f s" % spell.stun_dur))
	if spell.applies_silence and spell.silence_duration > 0: rows.append(_row("Silence", "%.1f s" % spell.silence_duration))

static func _effect_row(effect: SpellEffectDefinition) -> Dictionary:
	if effect == null: return _row("Effect", "Unspecified effect")
	if effect is DamageEffect: return _row("Damage", "%.1f" % effect.amount)
	if effect is HealEffect: return _row("Healing", "%.1f over %.1f s" % [effect.amount, effect.duration] if effect.duration > 0 else "%.1f" % effect.amount)
	if effect is ModifyStatEffect: return _row("Buff: " + effect.stat.capitalize(), "%.2f for %.1f s" % [effect.amount, effect.duration])
	if effect is ApplyStatusEffect: return _row("Status: " + effect.status.capitalize(), "%.1f s" % effect.duration)
	if effect is KnockbackEffect: return _row("Knockback", "%.1f" % effect.force)
	if effect is ChainEffect: return _row("Chain", "%.1f within %.0f" % [effect.amount, effect.radius])
	if effect is ProjectileFieldEffect: return _row("Projectile field", "%.0f radius" % effect.radius)
	if effect is TeleportEffect: return _row("Teleport", "%.0f distance" % effect.distance)
	if effect is ConditionalEffect: return _row("Conditional", "Requires %s; %d nested effects" % [effect.required_status, effect.children.size()])
	if effect is RemoveStatusEffect: return _row("Cleanse", "Removes %s" % (effect.status if not effect.status.is_empty() else "matching effects"))
	if effect is InterruptEffect: return _row("Interrupt", "Interrupts an eligible action")
	if effect is VectorEffect: return _row("Vector effect", "%.1f strength" % effect.strength)
	if effect is TriggerEffect: return _row("Trigger", "%.1f s; %d nested effects" % [effect.duration, effect.children.size()])
	if effect is SpawnEntityEffect: return _row("Summon", "Spawns the authored entity")
	if effect is ReplayEffect: return _row("Replay", "Replays an eligible prior effect")
	var label := effect.resource_path.get_file().get_basename().replace("-", " ")
	return _row("Effect", "Authored effect" if label.is_empty() else "Authored %s effect" % label)

static func _row(label: String, value: String) -> Dictionary:
	return {"label": label, "value": value}

static func _at(values: Array, index: int, fallback: String) -> String:
	return values[index] if index >= 0 and index < values.size() else fallback
