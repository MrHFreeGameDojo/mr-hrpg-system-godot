extends ScrollContainer
class_name StatModifierProfileEditor

## 状態異常および将来の装備データ等で共通利用できる「ステータス変化」タブ UI コンポーネント。
## StatModifierProfile の全項目（割合・固定値・各種倍率・連続行動・反射・無視・耐性・自動回復）を編集する。

signal modified()

var _profile: StatModifierProfile = null
var _element_db: ElementDatabase = null
var _status_db: StatusEffectDatabase = null
var _slot_db: EquipmentSlotDatabase = null
var _skill_db: SkillDatabase = null
var _se_db: AudioDatabase = null
var _root_vbox: VBoxContainer = null
var _action_preview_label: Label = null
var _allow_auto_status: bool = false
var _is_rebuilding: bool = false


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", 12)
	add_child(_root_vbox)


func bind_profile(
		profile: StatModifierProfile,
		element_db: ElementDatabase,
		status_db: StatusEffectDatabase,
		allow_auto_status: bool = false,
		slot_db: EquipmentSlotDatabase = null,
		skill_db: SkillDatabase = null,
		se_db: AudioDatabase = null) -> void:
	_profile = profile
	_element_db = element_db
	_status_db = status_db
	_allow_auto_status = allow_auto_status
	_slot_db = slot_db
	_skill_db = skill_db
	_se_db = se_db
	_rebuild_ui()


func _rebuild_ui() -> void:
	if _root_vbox == null:
		return

	_is_rebuilding = true
	for child in _root_vbox.get_children():
		child.queue_free()
	_action_preview_label = null

	if _profile == null:
		var empty_lbl := Label.new()
		empty_lbl.text = "ステータス変化データがありません。"
		_root_vbox.add_child(empty_lbl)
		_is_rebuilding = false
		return

	# 1. 割合指定（小数点）
	var rate_grid := _create_section_grid("割合指定（小数点: 0.2 = +20%, -0.3 = -30%）", 2)
	_add_float_field(rate_grid, "最大HP割合", "max_hp_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "最大MP割合", "max_mp_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "攻撃力割合", "attack_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "防御力割合", "defense_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "魔法力割合", "magic_attack_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "抵抗力割合", "magic_defense_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "素早さ割合", "agility_rate", -0.9, 10.0, 0.01)
	_add_float_field(rate_grid, "命中率割合", "hit_rate_ratio", -0.9, 5.0, 0.01)
	_add_float_field(rate_grid, "ガード率割合", "guard_rate_ratio", -0.9, 5.0, 0.01)
	_add_float_field(rate_grid, "カスタム1割合", "custom_stat_1_rate", -5.0, 10.0, 0.01)
	_add_float_field(rate_grid, "カスタム2割合", "custom_stat_2_rate", -5.0, 10.0, 0.01)
	_add_float_field(rate_grid, "カスタム3割合", "custom_stat_3_rate", -5.0, 10.0, 0.01)
	_add_float_field(rate_grid, "カスタム4割合", "custom_stat_4_rate", -5.0, 10.0, 0.01)
	_add_float_field(rate_grid, "カスタム5割合", "custom_stat_5_rate", -5.0, 10.0, 0.01)

	# 2. 固定値指定
	var flat_grid := _create_section_grid("固定値指定", 2)
	_add_int_field(flat_grid, "最大HP固定値", "max_hp_flat", -99999, 99999)
	_add_int_field(flat_grid, "最大MP固定値", "max_mp_flat", -9999, 9999)
	_add_int_field(flat_grid, "攻撃力固定値", "attack_flat", -9999, 9999)
	_add_int_field(flat_grid, "防御力固定値", "defense_flat", -9999, 9999)
	_add_int_field(flat_grid, "魔法力固定値", "magic_attack_flat", -9999, 9999)
	_add_int_field(flat_grid, "抵抗力固定値", "magic_defense_flat", -9999, 9999)
	_add_int_field(flat_grid, "素早さ固定値", "agility_flat", -9999, 9999)
	_add_int_field(flat_grid, "カスタム1固定値", "custom_stat_1_flat", -9999, 9999)
	_add_int_field(flat_grid, "カスタム2固定値", "custom_stat_2_flat", -9999, 9999)
	_add_int_field(flat_grid, "カスタム3固定値", "custom_stat_3_flat", -9999, 9999)
	_add_int_field(flat_grid, "カスタム4固定値", "custom_stat_4_flat", -9999, 9999)
	_add_int_field(flat_grid, "カスタム5固定値", "custom_stat_5_flat", -9999, 9999)
	_add_float_field(flat_grid, "命中率固定値", "hit_rate_flat", -2.0, 2.0, 0.01)
	_add_float_field(flat_grid, "回避率固定値", "evasion_rate_flat", -1.0, 1.0, 0.01)
	_add_float_field(flat_grid, "会心率固定値", "critical_rate_flat", -1.0, 1.0, 0.01)
	_add_float_field(flat_grid, "ガード率固定値", "guard_rate_flat", -1.0, 1.0, 0.01)

	# 3. 能力値依存能力値増減（複数設定可）
	_build_stat_dependent_modifiers_section()

	# 4. 攻撃・回復
	var atk_heal_grid := _create_section_grid("攻撃・回復", 2)
	_add_float_field(atk_heal_grid, "与物理ダメージ増加率", "physical_damage_bonus_rate", -0.9, 10.0, 0.01)
	_add_float_field(atk_heal_grid, "与魔法ダメージ増加率", "magic_damage_bonus_rate", -0.9, 10.0, 0.01)
	_add_float_field(atk_heal_grid, "与回復量増加率", "heal_bonus_rate", -0.9, 10.0, 0.01)
	_add_float_field(atk_heal_grid, "与アイテム効果増加率", "item_effect_bonus_rate", -0.9, 10.0, 0.01)

	# 5. コスト
	var cost_grid := _create_section_grid("コスト", 2)
	_add_tags_field(cost_grid, "消費ポイント減少タグ（HP/MP/TP共用・空欄=全スキル）", "cost_reduction_tags")
	_add_float_field(cost_grid, "消費HP減少率", "hp_cost_reduction_rate", -1.0, 1.0, 0.01)
	_add_float_field(cost_grid, "消費MP減少率", "mp_cost_reduction_rate", -1.0, 1.0, 0.01)
	_add_float_field(cost_grid, "消費TP減少率", "tp_cost_reduction_rate", -1.0, 1.0, 0.01)

	# 6. TPチャージ
	var tp_charge_grid := _create_section_grid("TPチャージ", 2)
	_add_float_field(tp_charge_grid, "TPチャージ増加率", "tp_charge_bonus_rate", -1.0, 10.0, 0.01)

	# 7. メタル追加ダメージ
	var metal_grid := _create_section_grid("メタル追加ダメージ", 2)
	_add_int_field(metal_grid, "メタル系追加ダメージ量（攻撃者補正）", "metal_bonus_damage", -9999, 9999)

	# 8. 武器依存無視・HP/MP吸収・異常無解除
	var weapon_dep_grid := _create_section_grid("武器依存無視・HP/MP吸収・異常無解除", 2)
	_add_bool_field(weapon_dep_grid, "武器依存回避率無視", "ignore_weapon_evasion")
	_add_bool_field(weapon_dep_grid, "武器依存ガード率無視", "ignore_weapon_guard")
	_add_float_field(weapon_dep_grid, "武器依存時HP吸収率（与ダメ割合）", "weapon_hp_drain_rate", 0.0, 5.0, 0.05)
	_add_float_field(weapon_dep_grid, "武器依存時MP吸収率（与ダメ割合）", "weapon_mp_drain_rate", 0.0, 5.0, 0.05)
	_add_float_field(weapon_dep_grid, "攻撃時異常無解除率（不利状態を解除せず攻撃）", "no_status_remove_on_attack_rate", 0.0, 1.0, 0.05)
	_add_skill_select_field(weapon_dep_grid, "武器依存追撃スキル（1装備につき1回のみ適用）", "weapon_followup_skill_id")
	_add_float_field(weapon_dep_grid, "武器依存追撃率 (0.0～1.0)", "weapon_followup_skill_chance", 0.0, 1.0, 0.01)

	# 9. スキル種別発動回数増加
	var skill_act_grid := _create_section_grid("スキル種別発動回数増加", 2)
	_add_int_field(skill_act_grid, "スキル種別1 発動回数増加数", "skill_type_1_extra_activations", -10, 20)
	_add_int_field(skill_act_grid, "スキル種別2 発動回数増加数", "skill_type_2_extra_activations", -10, 20)
	_add_int_field(skill_act_grid, "スキル種別3 発動回数増加数", "skill_type_3_extra_activations", -10, 20)

	# 10. 行動優先度
	var prio_grid := _create_section_grid("行動優先度", 2)
	_add_int_field(prio_grid, "行動優先度（素早さより優先）", "action_priority", -999, 999)

	# 11. 行動回数追加率
	var extra_act_grid := _create_section_grid("行動回数追加率", 2)
	_add_float_field(extra_act_grid, "追加行動確率 (0.0～1.0)", "extra_action_chance", 0.0, 1.0, 0.05, true)
	_add_int_field(extra_act_grid, "確率判定回数", "extra_action_roll_count", 0, 10, true)
	_add_int_field(extra_act_grid, "確定増加回数", "extra_action_guaranteed", 0, 10, true)

	_action_preview_label = Label.new()
	_action_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action_preview_label.modulate = Color(0.55, 0.85, 1.0)
	_root_vbox.add_child(_action_preview_label)
	_update_action_count_preview()

	# 12. 狙われ度
	var target_rate_grid := _create_section_grid("狙われ度", 2)
	_add_float_field(target_rate_grid, "狙われ度上昇率", "target_rate_bonus", -0.95, 10.0, 0.05)

	# 13. 被ダメージ軽減・クリティカル無効・状態異常ターン
	var def_grid := _create_section_grid("被ダメージ軽減・クリティカル無効・状態異常ターン", 2)
	_add_float_field(def_grid, "被物理ダメージ減少率", "physical_damage_reduction_rate", -2.0, 1.0, 0.01)
	_add_float_field(def_grid, "被魔法ダメージ減少率", "magic_damage_reduction_rate", -2.0, 1.0, 0.01)
	_add_float_field(def_grid, "クリティカル無効率", "critical_nullify_rate", 0.0, 1.0, 0.05)
	_add_int_field(def_grid, "与状態異常ターン増加数", "inflict_status_turn_bonus", -10, 20)
	_add_int_field(def_grid, "被状態異常ターン減少数", "receive_status_turn_reduction", -10, 20)

	# 14. 反射
	var refl_grid := _create_section_grid("反射", 2)
	_add_float_field(refl_grid, "物理スキル反射率", "physical_skill_reflect_rate", 0.0, 1.0, 0.05)
	_add_float_field(refl_grid, "魔法スキル反射率", "magic_skill_reflect_rate", 0.0, 1.0, 0.05)
	_add_float_field(refl_grid, "物理ダメージ反射率", "physical_damage_reflect_rate", 0.0, 5.0, 0.05)
	_add_float_field(refl_grid, "魔法ダメージ反射率", "magic_damage_reflect_rate", 0.0, 5.0, 0.05)

	# 15. HP / MP / TP 自動回復率（属性耐性連動）
	var regen_grid := _create_section_grid("HP / MP / TP 自動回復率（プラス=回復、マイナス=ダメージ、属性耐性で軽減）", 2)
	_add_int_field(regen_grid, "HP自動回復（固定値）", "hp_regen_flat", -99999, 99999)
	_add_float_field(regen_grid, "HP自動回復（最大HP割合）", "hp_regen_max_hp_rate", -1.0, 1.0, 0.01)
	_add_float_field(regen_grid, "HP自動回復（レベル割合）", "hp_regen_level_rate", -100.0, 100.0, 0.1)
	_add_element_select_field(regen_grid, "HP自動回復の属性", "hp_regen_element_id")
	_add_absorb_mode_field(regen_grid, "HP自動回復：属性耐性100%超時の挙動", "hp_regen_absorb_mode")
	regen_grid.add_child(Control.new())
	_add_int_field(regen_grid, "MP自動回復（固定値）", "mp_regen_flat", -9999, 9999)
	_add_float_field(regen_grid, "MP自動回復（最大MP割合）", "mp_regen_max_mp_rate", -1.0, 1.0, 0.01)
	_add_float_field(regen_grid, "MP自動回復（レベル割合）", "mp_regen_level_rate", -100.0, 100.0, 0.1)
	_add_element_select_field(regen_grid, "MP自動回復の属性", "mp_regen_element_id")
	_add_absorb_mode_field(regen_grid, "MP自動回復：属性耐性100%超時の挙動", "mp_regen_absorb_mode")
	regen_grid.add_child(Control.new())
	_add_float_field(regen_grid, "TP自動回復（固定値）", "tp_regen_flat", -9999.0, 9999.0, 0.1)
	_add_float_field(regen_grid, "TP自動回復（最大TP割合）", "tp_regen_max_tp_rate", -1.0, 1.0, 0.01)
	_add_float_field(regen_grid, "TP自動回復（レベル割合）", "tp_regen_level_rate", -100.0, 100.0, 0.1)
	_add_element_select_field(regen_grid, "TP自動回復の属性", "tp_regen_element_id")
	_add_absorb_mode_field(regen_grid, "TP自動回復：属性耐性100%超時の挙動", "tp_regen_absorb_mode")
	regen_grid.add_child(Control.new())

	# 16. 被弾時 HP / MP / TP 回復（プラス=回復、マイナス=ダメージ、属性耐性連動）
	var on_hit_grid := _create_section_grid("被弾時 HP / MP / TP 回復（プラス=回復、マイナス=ダメージ、属性耐性高いほど減少・低いほど増加）", 2)
	_add_int_field(on_hit_grid, "被弾時HP回復（固定値）", "on_hit_hp_flat", -99999, 99999)
	_add_float_field(on_hit_grid, "被弾時HP回復（最大HP割合）", "on_hit_hp_max_hp_rate", -1.0, 1.0, 0.01)
	_add_float_field(on_hit_grid, "被弾時HP回復（レベル割合）", "on_hit_hp_level_rate", -100.0, 100.0, 0.1)
	_add_element_select_field(on_hit_grid, "被弾時HP回復の属性", "on_hit_hp_element_id")
	_add_absorb_mode_field(on_hit_grid, "被弾時HP回復：属性耐性100%超時の挙動", "on_hit_hp_absorb_mode")
	on_hit_grid.add_child(Control.new())
	_add_int_field(on_hit_grid, "被弾時MP回復（固定値）", "on_hit_mp_flat", -9999, 9999)
	_add_float_field(on_hit_grid, "被弾時MP回復（最大MP割合）", "on_hit_mp_max_mp_rate", -1.0, 1.0, 0.01)
	_add_float_field(on_hit_grid, "被弾時MP回復（レベル割合）", "on_hit_mp_level_rate", -100.0, 100.0, 0.1)
	_add_float_field(on_hit_grid, "被弾時MP回復率（HPダメージ割合）", "on_hit_mp_damage_rate", -10.0, 10.0, 0.01)
	_add_element_select_field(on_hit_grid, "被弾時MP回復の属性", "on_hit_mp_element_id")
	_add_absorb_mode_field(on_hit_grid, "被弾時MP回復：属性耐性100%超時の挙動", "on_hit_mp_absorb_mode")
	_add_float_field(on_hit_grid, "被弾時TP回復（固定値）", "on_hit_tp_flat", -9999.0, 9999.0, 0.1)
	_add_float_field(on_hit_grid, "被弾時TP回復（最大TP割合）", "on_hit_tp_max_tp_rate", -1.0, 1.0, 0.01)
	_add_float_field(on_hit_grid, "被弾時TP回復（レベル割合）", "on_hit_tp_level_rate", -100.0, 100.0, 0.1)
	_add_element_select_field(on_hit_grid, "被弾時TP回復の属性", "on_hit_tp_element_id")
	_add_absorb_mode_field(on_hit_grid, "被弾時TP回復：属性耐性100%超時の挙動", "on_hit_tp_absorb_mode")
	on_hit_grid.add_child(Control.new())

	# 17. 自動行動キャンセル
	var auto_cancel_grid := _create_section_grid("自動行動キャンセル", 2)
	_add_float_field(auto_cancel_grid, "自動行動キャンセル率 (0.0～1.0 / 混乱・行動不能を無効化)", "auto_action_cancel_rate", 0.0, 1.0, 0.05)

	# 18. リバースダメージ
	var reverse_grid := _create_section_grid("リバースダメージ", 2)
	_add_bool_field(reverse_grid, "リバースダメージ（受けたダメージ⇔回復を反転）", "reverse_damage")

	# 19. 防御フラグ
	var guard_grid := _create_section_grid("防御フラグ", 2)
	_add_bool_field(guard_grid, "防御フラグ（防御状態として扱う）", "is_guard_state")
	_add_float_field(guard_grid, "防御時ダメージ減少率 (0.0～1.0)", "guard_damage_reduction_rate", 0.0, 1.0, 0.05)

	# 20. 回避係数（回避率より優先）
	var eva_coeff_grid := _create_section_grid("回避係数（回避率より優先）", 2)
	_add_int_field(eva_coeff_grid, "回避係数（1以上=確定回避, -1以下=確定命中）", "evasion_coefficient", -10, 10)
	_add_bool_field(eva_coeff_grid, "回避係数オプション: 物理に適用", "evasion_coeff_physical")
	_add_bool_field(eva_coeff_grid, "回避係数オプション: 魔法に適用", "evasion_coeff_magic")
	_add_bool_field(eva_coeff_grid, "回避係数オプション: その他に適用", "evasion_coeff_other")

	# 21. ガード時SE上書き
	var guard_se_grid := _create_section_grid("ガード時SE上書き", 2)
	_add_se_select_field(guard_se_grid, "ガード時SE上書き（SEDB参照・重複時は後から適用したもので上書き）", "guard_se_override_id")

	# 22. 無敵フラグ
	var inv_grid := _create_section_grid("無敵フラグ", 2)
	_add_bool_field(inv_grid, "無敵フラグ（ダメージ・不利状態・即死を完全無効）", "is_invincible")

	# 23. 攻撃時属性付与（通常攻撃・物理スキルのみ）
	var atk_elem_grid := _create_section_grid("攻撃時属性付与（通常攻撃・物理スキルのみ・複数選択可）", 3)
	_build_string_array_checkboxes(atk_elem_grid, "attack_element_ids", _get_element_entries())

	# 24. 攻撃時状態付与（通常攻撃・物理スキルのみ）
	_build_attack_status_inflicts_section()

	# 25. 属性威力上昇率
	var elem_pow_grid := _create_section_grid("属性威力上昇率（0.2=+20%）", 2)
	_build_dictionary_rate_fields(elem_pow_grid, "element_power_bonuses", _get_element_entries(), -0.9, 5.0)

	# 26. 属性耐性
	var elem_res_grid := _create_section_grid("属性耐性（0.5=半減, 1.0=無効, -0.5=弱点, 1.5=吸収）", 2)
	_build_dictionary_rate_fields(elem_res_grid, "element_resistances", _get_element_entries(), -2.0, 3.0)

	# 27. 属性弱点影響減少
	var weak_red_grid := _create_section_grid("属性弱点影響減少", 2)
	_add_float_field(weak_red_grid, "属性弱点影響減少率（弱点時のみ有効・負で増加）", "element_weakness_reduction_rate", -5.0, 1.0, 0.05)

	# 28. 状態異常耐性
	var status_res_grid := _create_section_grid("状態異常耐性（不利な状態異常のみ影響: 0.5=半減, 1.0=無効, -0.5=弱点）", 2)
	_build_dictionary_rate_fields(status_res_grid, "status_resistances", _get_debuff_status_entries(), -2.0, 1.0)

	# 29. 自動付与状態（スキル(パッシブ)と装備のみ）
	if _allow_auto_status:
		var auto_st_grid := _create_section_grid("自動付与状態（パッシブ・装備のみ・条件合致中は永続／解除不可／条件喪失で即時解除）", 3)
		_build_string_array_checkboxes(auto_st_grid, "auto_status_ids", _get_status_entries())

	# 30. スキルタグ
	var skill_tag_grid := _create_section_grid("スキルタグ", 2)
	_add_tags_field(skill_tag_grid, "スキルタグ（カンマ区切り）", "skill_tags")

	# 31. 盗む補正
	var steal_grid := _create_section_grid("盗む補正", 2)
	_add_float_field(steal_grid, "盗むスキル追加率（盗み成功率補正へ加算）", "steal_bonus_rate", -1.0, 10.0, 0.05)
	_add_int_field(steal_grid, "盗むスキル追加個数（ドロップ・盗む獲得個数増加）", "steal_bonus_count", 0, 99)

	# 32. フィールド効果
	var field_grid := _create_section_grid("フィールド効果", 2)
	_add_float_field(field_grid, "取得経験値増加率", "exp_gain_bonus_rate", -0.9, 10.0, 0.05)
	_add_float_field(field_grid, "取得金額増加率", "gold_gain_bonus_rate", -0.9, 10.0, 0.05)
	_add_float_field(field_grid, "ドロップ率増加率（0.0基準 / -0.5=半減, 1.0=2倍）", "drop_rate_bonus_rate", -1.0, 10.0, 0.05)
	_add_float_field(field_grid, "不意打ち減少率（0.0基準 / -0.5=1.5倍, 1.0=無効）", "surprise_reduction_rate", -10.0, 10.0, 0.05)
	_add_float_field(field_grid, "先制攻撃増加率（0.0基準 / -0.5=半減, 1.0=2倍）", "preemptive_bonus_rate", -10.0, 10.0, 0.05)
	_add_float_field(field_grid, "エンカウント減少率（0.5=50%減, 1.0以上=無効, 負で増加）", "encounter_reduction_rate", -5.0, 5.0, 0.05)

	# 33. 武器欄装備可能スロット解放（スキル(パッシブ)と装備のみ）
	if _allow_auto_status:
		var wslot_grid := _create_section_grid("武器欄装備可能スロット解放（パッシブ・装備のみ・二刀流用など複数選択可）", 3)
		_build_string_array_checkboxes(wslot_grid, "weapon_equipable_slot_ids", _get_slot_entries())

	# 34. 敵専用ステータス補正
	var enemy_stat_grid := _create_section_grid("敵専用ステータス補正", 2)
	_add_float_field(enemy_stat_grid, "HP全回復阻止耐性（0.0基準 / -0.5=1.5倍, 1.0=無効）", "full_heal_block_resistance", -10.0, 10.0, 0.05)
	_add_float_field(enemy_stat_grid, "シールド値減少耐性（0.0基準 / -0.5=1.5倍, 1.0=無効）", "shield_damage_resistance", -10.0, 10.0, 0.05)

	_is_rebuilding = false


func _create_section_grid(title: String, columns: int) -> GridContainer:
	var header := Label.new()
	header.text = "■ " + title
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	_root_vbox.add_child(header)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(panel)

	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	panel.add_child(grid)
	return grid


func _add_float_field(
		parent_grid: GridContainer,
		label_text: String,
		prop_name: String,
		min_val: float,
		max_val: float,
		step_val: float,
		updates_action_preview: bool = false) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step_val
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value = float(_profile.get(prop_name))
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding or _profile == null:
			return
		_profile.set(prop_name, v)
		if updates_action_preview:
			_update_action_count_preview()
		modified.emit()
	)
	row.add_child(spin)


func _add_int_field(
		parent_grid: GridContainer,
		label_text: String,
		prop_name: String,
		min_val: int,
		max_val: int,
		updates_action_preview: bool = false) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = 1
	spin.rounded = true
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value = int(_profile.get(prop_name))
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding or _profile == null:
			return
		_profile.set(prop_name, int(round(v)))
		if updates_action_preview:
			_update_action_count_preview()
		modified.emit()
	)
	row.add_child(spin)


func _add_bool_field(parent_grid: GridContainer, label_text: String, prop_name: String) -> void:
	var cb := CheckBox.new()
	cb.text = label_text
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb.button_pressed = bool(_profile.get(prop_name))
	cb.toggled.connect(func(pressed: bool) -> void:
		if _is_rebuilding or _profile == null:
			return
		_profile.set(prop_name, pressed)
		modified.emit()
	)
	parent_grid.add_child(cb)


func _add_tags_field(parent_grid: GridContainer, label_text: String, prop_name: String) -> void:
	# 1行目に項目名、2行目に入力欄の2段表示
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(lbl)

	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var current_tags: PackedStringArray = _profile.get(prop_name)
	edit.text = ", ".join(current_tags)
	edit.placeholder_text = "例: magic, silence"
	edit.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding or _profile == null:
			return
		var parsed := PackedStringArray()
		for raw in new_text.split(",", false):
			var trimmed := raw.strip_edges()
			if not trimmed.is_empty() and not parsed.has(trimmed):
				parsed.push_back(trimmed)
		_profile.set(prop_name, parsed)
		modified.emit()
	)
	box.add_child(edit)


func _add_skill_select_field(parent_grid: GridContainer, label_text: String, prop_name: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(180, 0)
	opt.fit_to_longest_item = false
	opt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var current_id: String = str(_profile.get(prop_name)).strip_edges()
	var ids: PackedStringArray = PackedStringArray([""])
	opt.add_item("なし（発動なし）", 0)
	var selected_idx := 0
	var src_skill_db: SkillDatabase = _skill_db
	if src_skill_db == null:
		src_skill_db = DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase
	if src_skill_db != null:
		for sk: SkillData in src_skill_db.skills:
			if sk == null or sk.action_type == BattleAction.ACTION_TYPE_PASSIVE:
				continue
			var sid := sk.skill_id.strip_edges()
			if sid.is_empty():
				continue
			var idx := ids.size()
			ids.push_back(sid)
			opt.add_item("%s (%s)" % [sk.display_name, sid], idx)
			if sid == current_id:
				selected_idx = idx
	if not current_id.is_empty() and selected_idx == 0:
		var custom_idx := ids.size()
		ids.push_back(current_id)
		opt.add_item("(未登録) %s" % current_id, custom_idx)
		selected_idx = custom_idx
	opt.select(selected_idx)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _profile == null or idx < 0 or idx >= ids.size():
			return
		_profile.set(prop_name, ids[idx])
		modified.emit()
	)
	row.add_child(opt)


func _add_absorb_mode_field(parent_grid: GridContainer, label_text: String, prop_name: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(150, 0)
	opt.fit_to_longest_item = false
	opt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opt.add_item("0で止める", 0)
	opt.add_item("±を反転させる", 1)
	var cur := clampi(int(_profile.get(prop_name)), 0, 1)
	opt.select(cur)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _profile == null:
			return
		_profile.set(prop_name, clampi(idx, 0, 1))
		modified.emit()
	)
	row.add_child(opt)


func _add_element_select_field(parent_grid: GridContainer, label_text: String, prop_name: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(150, 0)
	opt.fit_to_longest_item = false
	opt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var current_id: String = str(_profile.get(prop_name))
	var ids: PackedStringArray = PackedStringArray([""])
	opt.add_item("無属性 (なし)", 0)
	var selected_idx := 0
	var elem_entries := _get_element_entries()
	for i in range(elem_entries.size()):
		var eid: String = elem_entries[i]["id"]
		ids.push_back(eid)
		opt.add_item("%s (%s)" % [elem_entries[i]["name"], eid], i + 1)
		if eid == current_id:
			selected_idx = i + 1
	opt.select(selected_idx)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _profile == null:
			return
		if idx >= 0 and idx < ids.size():
			_profile.set(prop_name, ids[idx])
			modified.emit()
	)
	row.add_child(opt)


func _add_se_select_field(parent_grid: GridContainer, label_text: String, prop_name: String) -> void:
	var row := VBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 3)
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.fit_to_longest_item = false
	opt.clip_text = false
	opt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var ids := PackedStringArray([""])
	opt.add_item("なし（システムDB参照）", 0)
	var current_id := str(_profile.get(prop_name)).strip_edges()
	var sel_idx := 0
	var se_db := _se_db if _se_db != null else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	if se_db != null:
		for entry in se_db.entries:
			if entry == null:
				continue
			var aid := str(entry.audio_id).strip_edges()
			if aid.is_empty():
				continue
			var dname := str(entry.display_name).strip_edges()
			var label := "%s (%s)" % [dname, aid] if not dname.is_empty() else aid
			ids.push_back(aid)
			var item_idx := ids.size() - 1
			opt.add_item(label, item_idx)
			if aid == current_id:
				sel_idx = item_idx
	if not current_id.is_empty() and sel_idx == 0:
		ids.push_back(current_id)
		sel_idx = ids.size() - 1
		opt.add_item("(未登録) %s" % current_id, sel_idx)
	opt.select(sel_idx)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _profile == null:
			return
		if idx >= 0 and idx < ids.size():
			_profile.set(prop_name, ids[idx])
			modified.emit()
	)
	row.add_child(opt)


func _build_dictionary_rate_fields(
		parent_grid: GridContainer,
		prop_name: String,
		entries: Array,
		min_val: float,
		max_val: float) -> void:
	var current_dict: Dictionary = _profile.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（対象データベースに項目がありません）"
		parent_grid.add_child(empty)
		return

	for item in entries:
		var key: String = item["id"]
		var label_name: String = "%s (%s)" % [item["name"], key]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent_grid.add_child(row)

		var lbl := Label.new()
		lbl.text = label_name
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)

		var spin := SpinBox.new()
		spin.min_value = min_val
		spin.max_value = max_val
		spin.step = 0.05
		spin.custom_minimum_size = Vector2(110, 0)
		spin.value = float(current_dict.get(key, 0.0))
		spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding or _profile == null:
				return
			var dict: Dictionary = _profile.get(prop_name).duplicate()
			if is_zero_approx(v):
				dict.erase(key)
			else:
				dict[key] = v
			_profile.set(prop_name, dict)
			modified.emit()
		)
		row.add_child(spin)


func _build_string_array_checkboxes(parent_grid: GridContainer, prop_name: String, entries: Array) -> void:
	var current_arr: PackedStringArray = _profile.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（対象データベースに項目がありません）"
		parent_grid.add_child(empty)
		return
	for item in entries:
		var key: String = item["id"]
		var cb := CheckBox.new()
		cb.text = "%s (%s)" % [item["name"], key]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.tooltip_text = cb.text
		cb.button_pressed = current_arr.has(key)
		cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding or _profile == null:
				return
			var arr: PackedStringArray = _profile.get(prop_name)
			var idx := arr.find(key)
			if pressed and idx < 0:
				arr.push_back(key)
			elif not pressed and idx >= 0:
				arr.remove_at(idx)
			_profile.set(prop_name, arr)
			modified.emit()
		)
		parent_grid.add_child(cb)


func _build_stat_dependent_modifiers_section() -> void:
	const DEP_SOURCE_OPTIONS := [
		{ "id": 1, "label": "最大HP" },
		{ "id": 2, "label": "最大MP" },
		{ "id": 3, "label": "攻撃力" },
		{ "id": 4, "label": "防御力" },
		{ "id": 5, "label": "魔法力" },
		{ "id": 6, "label": "抵抗力" },
		{ "id": 7, "label": "敏捷性" },
		{ "id": 8, "label": "カスタム1" },
		{ "id": 9, "label": "カスタム2" },
		{ "id": 10, "label": "カスタム3" },
		{ "id": 11, "label": "カスタム4" },
		{ "id": 12, "label": "カスタム5" },
	]
	const DEP_TARGET_OPTIONS := [
		{ "id": 1, "label": "最大HP" },
		{ "id": 2, "label": "最大MP" },
		{ "id": 3, "label": "攻撃力" },
		{ "id": 4, "label": "防御力" },
		{ "id": 5, "label": "魔法力" },
		{ "id": 6, "label": "抵抗力" },
		{ "id": 7, "label": "敏捷性" },
		{ "id": 8, "label": "カスタム1" },
		{ "id": 9, "label": "カスタム2" },
		{ "id": 10, "label": "カスタム3" },
		{ "id": 11, "label": "カスタム4" },
		{ "id": 12, "label": "カスタム5" },
		{ "id": 13, "label": "HP自動回復（固定値）" },
		{ "id": 14, "label": "MP自動回復（固定値）" },
	]

	var header_row := HBoxContainer.new()
	_root_vbox.add_child(header_row)

	var header := Label.new()
	header.text = "■ 能力値依存能力値増減（変化量 = 依存する能力値 × 割合 / 複数設定可・マイナス可）"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "依存増減を追加"
	add_btn.pressed.connect(func() -> void:
		if _profile == null:
			return
		var entry := StatDependentModifierEntry.new()
		entry.source_stat = StatDependentModifierEntry.DEP_STAT_ATTACK
		entry.target_stat = StatDependentModifierEntry.DEP_STAT_DEFENSE
		entry.rate = 0.1
		var arr: Array = _profile.stat_dependent_modifiers.duplicate()
		arr.append(entry)
		_profile.stat_dependent_modifiers = arr
		modified.emit()
		call_deferred("_rebuild_ui")
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = _profile.stat_dependent_modifiers
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	for i in range(entries.size()):
		var entry: StatDependentModifierEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vbox.add_child(row)

		var src_lbl := Label.new()
		src_lbl.text = "依存元:"
		row.add_child(src_lbl)

		var src_opt := OptionButton.new()
		src_opt.custom_minimum_size = Vector2(120, 0)
		var src_sel := 0
		for oi in range(DEP_SOURCE_OPTIONS.size()):
			var opt_def: Dictionary = DEP_SOURCE_OPTIONS[oi]
			src_opt.add_item(str(opt_def["label"]), int(opt_def["id"]))
			if int(opt_def["id"]) == entry.source_stat:
				src_sel = oi
		src_opt.select(src_sel)
		src_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			entry.source_stat = src_opt.get_item_id(sel_idx)
			modified.emit()
		)
		row.add_child(src_opt)

		var dst_lbl := Label.new()
		dst_lbl.text = "→ 変化先:"
		row.add_child(dst_lbl)

		var dst_opt := OptionButton.new()
		dst_opt.custom_minimum_size = Vector2(165, 0)
		var dst_sel := 0
		for oi in range(DEP_TARGET_OPTIONS.size()):
			var opt_def: Dictionary = DEP_TARGET_OPTIONS[oi]
			dst_opt.add_item(str(opt_def["label"]), int(opt_def["id"]))
			if int(opt_def["id"]) == entry.target_stat:
				dst_sel = oi
		dst_opt.select(dst_sel)
		dst_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			entry.target_stat = dst_opt.get_item_id(sel_idx)
			modified.emit()
		)
		row.add_child(dst_opt)

		var rate_lbl := Label.new()
		rate_lbl.text = "割合:"
		row.add_child(rate_lbl)

		var rate_spin := SpinBox.new()
		rate_spin.min_value = -100.0
		rate_spin.max_value = 100.0
		rate_spin.step = 0.01
		rate_spin.custom_minimum_size = Vector2(90, 0)
		rate_spin.value = entry.rate
		rate_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.rate = v
			modified.emit()
		)
		row.add_child(rate_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var del_idx := i
		del_btn.pressed.connect(func() -> void:
			if _profile == null:
				return
			var arr: Array = _profile.stat_dependent_modifiers.duplicate()
			if del_idx >= 0 and del_idx < arr.size():
				arr.remove_at(del_idx)
				_profile.stat_dependent_modifiers = arr
				modified.emit()
				call_deferred("_rebuild_ui")
		)
		row.add_child(del_btn)


func _build_attack_status_inflicts_section() -> void:
	var header_row := HBoxContainer.new()
	_root_vbox.add_child(header_row)

	var header := Label.new()
	header.text = "■ 攻撃時状態付与（通常攻撃・物理スキルのみ・持続ターン0=基本）"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "付与状態を追加"
	add_btn.pressed.connect(func() -> void:
		if _profile == null:
			return
		var entry := StatusInflictEntry.new()
		var st_entries := _get_status_entries()
		if not st_entries.is_empty():
			entry.status_id = st_entries[0]["id"]
		entry.chance = 0.5
		entry.duration_override = 0
		var arr: Array = _profile.attack_status_inflicts.duplicate()
		arr.append(entry)
		_profile.attack_status_inflicts = arr
		modified.emit()
		call_deferred("_rebuild_ui")
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = _profile.attack_status_inflicts
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	var status_entries := _get_status_entries()
	for i in range(entries.size()):
		var entry: StatusInflictEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vbox.add_child(row)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.fit_to_longest_item = false
		opt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ids := PackedStringArray()
		var sel := 0
		for j in range(status_entries.size()):
			var sid: String = status_entries[j]["id"]
			ids.push_back(sid)
			opt.add_item("%s (%s)" % [status_entries[j]["name"], sid], j)
			if sid == entry.status_id:
				sel = j
		if not ids.is_empty():
			opt.select(sel)
		opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			if sel_idx >= 0 and sel_idx < ids.size():
				entry.status_id = ids[sel_idx]
				modified.emit()
		)
		row.add_child(opt)

		var ch_lbl := Label.new()
		ch_lbl.text = "付与率"
		row.add_child(ch_lbl)

		var ch_spin := SpinBox.new()
		ch_spin.min_value = 0.0
		ch_spin.max_value = 1.0
		ch_spin.step = 0.05
		ch_spin.custom_minimum_size = Vector2(85, 0)
		ch_spin.value = entry.chance
		ch_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.chance = v
			modified.emit()
		)
		row.add_child(ch_spin)

		var dur_lbl := Label.new()
		dur_lbl.text = "ターン(0=基本)"
		row.add_child(dur_lbl)

		var dur_spin := SpinBox.new()
		dur_spin.min_value = 0
		dur_spin.max_value = 99
		dur_spin.step = 1
		dur_spin.rounded = true
		dur_spin.custom_minimum_size = Vector2(75, 0)
		dur_spin.value = entry.duration_override
		dur_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.duration_override = int(round(v))
			modified.emit()
		)
		row.add_child(dur_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var idx_to_del := i
		del_btn.pressed.connect(func() -> void:
			if _profile == null:
				return
			var arr: Array = _profile.attack_status_inflicts.duplicate()
			if idx_to_del >= 0 and idx_to_del < arr.size():
				arr.remove_at(idx_to_del)
				_profile.attack_status_inflicts = arr
				modified.emit()
				call_deferred("_rebuild_ui")
		)
		row.add_child(del_btn)


func _get_element_entries() -> Array:
	var list: Array = []
	if _element_db != null:
		for elem in _element_db.elements:
			if elem != null:
				list.append({ "id": elem.element_id, "name": elem.display_name })
	return list


func _get_status_entries() -> Array:
	var list: Array = []
	if _status_db != null:
		for st in _status_db.status_effects:
			if st != null:
				list.append({ "id": st.status_id, "name": st.display_name })
	return list


func _get_debuff_status_entries() -> Array:
	var list: Array = []
	if _status_db != null:
		for st in _status_db.status_effects:
			if st != null and st.is_debuff:
				list.append({ "id": st.status_id, "name": st.display_name })
	return list


func _get_slot_entries() -> Array:
	var list: Array = []
	if _slot_db != null:
		for sl in _slot_db.slots:
			if sl != null:
				list.append({ "id": sl.slot_id, "name": sl.display_name })
	return list


func _update_action_count_preview() -> void:
	if _action_preview_label == null or _profile == null:
		return
	var min_act := 1 + _profile.extra_action_guaranteed
	var max_act := min_act + (_profile.extra_action_roll_count if _profile.extra_action_chance > 0.0 else 0)
	_action_preview_label.text = "  → 実際の行動回数プレビュー: %d ～ %d 回行動（基本1 + 確定%d + 確率%.0f%% × %d回判定）" % [
		min_act,
		max_act,
		_profile.extra_action_guaranteed,
		_profile.extra_action_chance * 100.0,
		_profile.extra_action_roll_count,
	]
