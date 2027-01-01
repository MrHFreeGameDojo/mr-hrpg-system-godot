#include "register_types.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

#include "animation_database.h"
#include "audio_database.h"
#include "battle_action.h"
#include "battle_difficulty_database.h"
#include "battle_manager.h"
#include "battler_data.h"
#include "battler_database.h"
#include "battler_state.h"
#include "condition_database.h"
#include "drop_item_entry.h"
#include "element_database.h"
#include "enemy_action_pattern.h"
#include "enemy_troop_database.h"
#include "editor_android_apk_tools.h"
#include "editor_material_manager.h"
#include "equipment_database.h"
#include "forged_equipment_database.h"
#include "game_package_archive.h"
#include "game_system_database.h"
#include "icon_set_database.h"
#include "item_cost_entry.h"
#include "jammer_entry.h"
#include "job_database.h"
#include "mastery_database.h"
#include "menu_skill_item_list_model.h"
#include "midi_soundfont_stream.h"
#include "named_variable_database.h"
#include "ogg_loop_helper.h"
#include "skill_data.h"
#include "skill_database.h"
#include "skill_learn_entry.h"
#include "stat_dependent_modifier_entry.h"
#include "stat_growth_entry.h"
#include "stat_modifier_profile.h"
#include "stat_reference_entry.h"
#include "stat_resistance_calculator.h"
#include "status_effect_database.h"
#include "status_effect_value_assign_entry.h"
#include "status_inflict_entry.h"
#include "status_overlap_entry.h"
#include "status_remove_entry.h"

void initialize_battle_core_module(godot::ModuleInitializationLevel p_level) {
	if (p_level != godot::MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}

	using namespace godot;
	GDREGISTER_CLASS(hrpg::AnimationSeEntry);
	GDREGISTER_CLASS(hrpg::SkillAnimationEntry);
	GDREGISTER_CLASS(hrpg::AnimationPartData);
	GDREGISTER_CLASS(hrpg::AnimationPartDatabase);
	GDREGISTER_CLASS(hrpg::AnimationSetData);
	GDREGISTER_CLASS(hrpg::AnimationSetDatabase);
	GDREGISTER_CLASS(hrpg::AudioEntryData);
	GDREGISTER_CLASS(hrpg::AudioDatabase);
	GDREGISTER_CLASS(hrpg::AudioStreamPlaybackOggLoopWrapper);
	GDREGISTER_CLASS(hrpg::AudioStreamOggLoopWrapper);
	GDREGISTER_CLASS(hrpg::OggLoopHelper);
	GDREGISTER_CLASS(hrpg::AudioStreamPlaybackMidi);
	GDREGISTER_CLASS(hrpg::AudioStreamMidi);
	GDREGISTER_CLASS(hrpg::SummonLimitEntry);
	GDREGISTER_CLASS(hrpg::ItemPossessionTagLimitEntry);
	GDREGISTER_CLASS(hrpg::ShopCurrencyEntry);
	GDREGISTER_CLASS(hrpg::GameSystemDatabase);
	GDREGISTER_CLASS(hrpg::IconSetData);
	GDREGISTER_CLASS(hrpg::IconSetDatabase);
	GDREGISTER_CLASS(hrpg::NamedKeyData);
	GDREGISTER_CLASS(hrpg::FlagNameDatabase);
	GDREGISTER_CLASS(hrpg::IntVarNameDatabase);
	GDREGISTER_CLASS(hrpg::FloatVarNameDatabase);
	GDREGISTER_CLASS(hrpg::StringVarNameDatabase);
	GDREGISTER_CLASS(hrpg::EnemyTroopRandomEntry);
	GDREGISTER_CLASS(hrpg::EnemyTroopChainCondition);
	GDREGISTER_CLASS(hrpg::EnemyTroopChainEntry);
	GDREGISTER_CLASS(hrpg::EnemyTroopData);
	GDREGISTER_CLASS(hrpg::EnemyTroopDatabase);
	GDREGISTER_CLASS(hrpg::BattleDifficultyData);
	GDREGISTER_CLASS(hrpg::BattleDifficultyDatabase);
	GDREGISTER_CLASS(hrpg::EnemyActionCondition);
	GDREGISTER_CLASS(hrpg::EnemyActionPattern);
	GDREGISTER_CLASS(hrpg::TagConditionData);
	GDREGISTER_CLASS(hrpg::TagConditionDatabase);
	GDREGISTER_CLASS(hrpg::ConditionData);
	GDREGISTER_CLASS(hrpg::ConditionDatabase);
	GDREGISTER_CLASS(hrpg::ElementData);
	GDREGISTER_CLASS(hrpg::ElementDatabase);
	GDREGISTER_CLASS(hrpg::StatDependentModifierEntry);
	GDREGISTER_CLASS(hrpg::StatGrowthEntry);
	GDREGISTER_CLASS(hrpg::StatModifierProfile);
	GDREGISTER_CLASS(hrpg::StatResistanceCalculator);
	GDREGISTER_CLASS(hrpg::ItemCostEntry);
	GDREGISTER_CLASS(hrpg::DropItemEntry);
	GDREGISTER_CLASS(hrpg::JammerEntry);
	GDREGISTER_CLASS(hrpg::StatusEffectValueAssignEntry);
	GDREGISTER_CLASS(hrpg::StatusInflictEntry);
	GDREGISTER_CLASS(hrpg::StatusOverlapEntry);
	GDREGISTER_CLASS(hrpg::StatusRemoveEntry);
	GDREGISTER_CLASS(hrpg::SkillLearnEntry);
	GDREGISTER_CLASS(hrpg::MasterySkillLearnEntry);
	GDREGISTER_CLASS(hrpg::MasteryRequirementEntry);
	GDREGISTER_CLASS(hrpg::MasteryUnlockEntry);
	GDREGISTER_CLASS(hrpg::BattlerMasteryLearnEntry);
	GDREGISTER_CLASS(hrpg::MasteryData);
	GDREGISTER_CLASS(hrpg::MasteryDatabase);
	GDREGISTER_CLASS(hrpg::JobRequirementEntry);
	GDREGISTER_CLASS(hrpg::JobSkillLearnEntry);
	GDREGISTER_CLASS(hrpg::JobMasteryLearnEntry);
	GDREGISTER_CLASS(hrpg::BattlerInitialJobEntry);
	GDREGISTER_CLASS(hrpg::JobTagAllocationLimitEntry);
	GDREGISTER_CLASS(hrpg::JobData);
	GDREGISTER_CLASS(hrpg::JobDatabase);
	GDREGISTER_CLASS(hrpg::StatReferenceEntry);
	GDREGISTER_CLASS(hrpg::EquipmentSlotData);
	GDREGISTER_CLASS(hrpg::EquipmentSlotDatabase);
	GDREGISTER_CLASS(hrpg::EquipmentMasteryBonusEntry);
	GDREGISTER_CLASS(hrpg::EquipmentData);
	GDREGISTER_CLASS(hrpg::EquipmentDatabase);
	GDREGISTER_CLASS(hrpg::ForgedEquipmentAffixCandidate);
	GDREGISTER_CLASS(hrpg::ForgedEquipmentAffixSlot);
	GDREGISTER_CLASS(hrpg::ForgedEquipmentEffectData);
	GDREGISTER_CLASS(hrpg::ForgedEquipmentEffectDatabase);
	GDREGISTER_CLASS(hrpg::ForgedEquipmentInstance);
	GDREGISTER_CLASS(hrpg::StatusEffectData);
	GDREGISTER_CLASS(hrpg::StatusEffectDatabase);
	GDREGISTER_CLASS(hrpg::SkillData);
	GDREGISTER_CLASS(hrpg::SkillDatabase);
	GDREGISTER_CLASS(hrpg::BattlerData);
	GDREGISTER_CLASS(hrpg::BattlerDatabase);
	GDREGISTER_CLASS(hrpg::BattlerState);
	GDREGISTER_CLASS(hrpg::BattleAction);
	GDREGISTER_CLASS(hrpg::BattleManager);
	GDREGISTER_CLASS(hrpg::MenuSkillItemListModel);
	GDREGISTER_CLASS(hrpg::GamePackageArchive);
#ifdef EDITOR_BUILD
	GDREGISTER_CLASS(hrpg::EditorPackageBuilder);
	GDREGISTER_CLASS(hrpg::EditorAndroidApkTools);
	GDREGISTER_CLASS(hrpg::EditorMaterialManager);
#endif
}

void uninitialize_battle_core_module(godot::ModuleInitializationLevel p_level) {
	if (p_level != godot::MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
}

extern "C" {

// Godot エンジンから呼び出される GDExtension エントリポイント
GDExtensionBool GDE_EXPORT battle_core_library_init(
		GDExtensionInterfaceGetProcAddress p_get_proc_address,
		const GDExtensionClassLibraryPtr p_library,
		GDExtensionInitialization *r_initialization) {
	godot::GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);

	init_obj.register_initializer(initialize_battle_core_module);
	init_obj.register_terminator(uninitialize_battle_core_module);
	init_obj.set_minimum_library_initialization_level(godot::MODULE_INITIALIZATION_LEVEL_SCENE);

	return init_obj.init();
}

}
