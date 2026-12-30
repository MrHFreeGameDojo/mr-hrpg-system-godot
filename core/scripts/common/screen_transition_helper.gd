extends RefCounted
class_name ScreenTransitionHelper

## システムDB・画面のフェードアウト/フェードイン・場所移動・バトル実行で共通使用する
## 画面遷移演出（全25種）および暗転色（RGB 0〜255）の定義と解決ヘルパ。

const TRANSITION_USE_SYSTEM_DEFAULT := -1
const TRANSITION_COUNT := 25

enum TransitionType {
	SIMPLE_SWITCH = 0,
	INSTANT_SWITCH = 1,
	CROSSFADE = 2,
	HORIZONTAL_RANDOM_STRIPE = 3,
	VERTICAL_RANDOM_STRIPE = 4,
	RANDOM_PIXEL_BLOCK = 5,
	SHATTER = 6,
	HORIZONTAL_SPLIT_2 = 7,
	VERTICAL_SPLIT_2 = 8,
	HORIZONTAL_WIPE = 9,
	VERTICAL_WIPE = 10,
	SQUARE_WIPE = 11,
	FOUR_WAY_WIPE = 12,
	SHRINK = 13,
	ROTATE_SHRINK = 14,
	SHRINK_AFTERIMAGE = 15,
	ROTATE_SHRINK_AFTERIMAGE = 16,
	ZOOM = 17,
	ROTATE_ZOOM = 18,
	ROTATE_ZOOM_AFTERIMAGE = 19,
	SHIFT_UP = 20,
	SHIFT_LEFT = 21,
	SHIFT_RIGHT = 22,
	SHIFT_DOWN = 23,
	WAVE = 24,
}

## 演出リスト（全25種類・システムDBおよび全イベントコマンドで共通利用）
const TRANSITION_OPTIONS: Array[Dictionary] = [
	{ "id": TransitionType.SIMPLE_SWITCH, "label": "1. 単純切り替え" },
	{ "id": TransitionType.INSTANT_SWITCH, "label": "2. 瞬間切り替え" },
	{ "id": TransitionType.CROSSFADE, "label": "3. クロスフェード" },
	{ "id": TransitionType.HORIZONTAL_RANDOM_STRIPE, "label": "4. 横ランダムストライプ" },
	{ "id": TransitionType.VERTICAL_RANDOM_STRIPE, "label": "5. 縦ランダムストライプ" },
	{ "id": TransitionType.RANDOM_PIXEL_BLOCK, "label": "6. ランダムピクセルブロック" },
	{ "id": TransitionType.SHATTER, "label": "7. 砕け散る" },
	{ "id": TransitionType.HORIZONTAL_SPLIT_2, "label": "8. 横2分割" },
	{ "id": TransitionType.VERTICAL_SPLIT_2, "label": "9. 縦2分割" },
	{ "id": TransitionType.HORIZONTAL_WIPE, "label": "10. 横ワイプ" },
	{ "id": TransitionType.VERTICAL_WIPE, "label": "11. 縦ワイプ" },
	{ "id": TransitionType.SQUARE_WIPE, "label": "12. 四角ワイプ" },
	{ "id": TransitionType.FOUR_WAY_WIPE, "label": "13. 四方ワイプ" },
	{ "id": TransitionType.SHRINK, "label": "14. 縮小" },
	{ "id": TransitionType.ROTATE_SHRINK, "label": "15. 回転縮小" },
	{ "id": TransitionType.SHRINK_AFTERIMAGE, "label": "16. 縮小（残像付き）" },
	{ "id": TransitionType.ROTATE_SHRINK_AFTERIMAGE, "label": "17. 回転縮小（残像付き）" },
	{ "id": TransitionType.ZOOM, "label": "18. ズーム" },
	{ "id": TransitionType.ROTATE_ZOOM, "label": "19. 回転ズーム" },
	{ "id": TransitionType.ROTATE_ZOOM_AFTERIMAGE, "label": "20. 回転ズーム（残像付き）" },
	{ "id": TransitionType.SHIFT_UP, "label": "21. 上シフト" },
	{ "id": TransitionType.SHIFT_LEFT, "label": "22. 左シフト" },
	{ "id": TransitionType.SHIFT_RIGHT, "label": "23. 右シフト" },
	{ "id": TransitionType.SHIFT_DOWN, "label": "24. 下シフト" },
	{ "id": TransitionType.WAVE, "label": "25. 波状" },
]

const TRANSITION_SHORT_NAMES: PackedStringArray = [
	"単純切り替え",
	"瞬間切り替え",
	"クロスフェード",
	"横ランダムストライプ",
	"縦ランダムストライプ",
	"ランダムピクセルブロック",
	"砕け散る",
	"横2分割",
	"縦2分割",
	"横ワイプ",
	"縦ワイプ",
	"四角ワイプ",
	"四方ワイプ",
	"縮小",
	"回転縮小",
	"縮小（残像付き）",
	"回転縮小（残像付き）",
	"ズーム",
	"回転ズーム",
	"回転ズーム（残像付き）",
	"上シフト",
	"左シフト",
	"右シフト",
	"下シフト",
	"波状",
]


static func clamp_transition_type(transition_type: int) -> int:
	return clampi(transition_type, 0, TRANSITION_COUNT - 1)


static func get_transition_label(transition_type: int) -> String:
	var idx := clamp_transition_type(transition_type)
	return TRANSITION_SHORT_NAMES[idx]


static func get_string_id_options(
		include_system_default: bool = false,
		default_label: String = "（システムDBの設定を使用）") -> Array[Dictionary]:
	var opts: Array[Dictionary] = []
	if include_system_default:
		opts.append({
			"id": str(TRANSITION_USE_SYSTEM_DEFAULT),
			"label": default_label,
		})
	for entry: Dictionary in TRANSITION_OPTIONS:
		opts.append({
			"id": str(int(entry["id"])),
			"label": str(entry["label"]),
		})
	return opts


static func clamp_rgb_component(value: int) -> int:
	return clampi(value, 0, 255)


static func make_color_from_rgb(r: int, g: int, b: int) -> Color:
	return Color(
		float(clampi(r, 0, 255)) / 255.0,
		float(clampi(g, 0, 255)) / 255.0,
		float(clampi(b, 0, 255)) / 255.0,
		1.0
	)


## スクリーンショット（またはライブ画面サンプリング）を必要とする演出か判定する
static func uses_screen_image(transition_type: int) -> bool:
	var t := clamp_transition_type(transition_type)
	return (
		t == TransitionType.CROSSFADE
		or t == TransitionType.SHATTER
		or t == TransitionType.HORIZONTAL_SPLIT_2
		or t == TransitionType.VERTICAL_SPLIT_2
		or (t >= TransitionType.SHRINK and t <= TransitionType.WAVE)
	)


## 場所移動コマンドの遷移設定を解決する（旧 fade_type 0..3 からの後方互換変換に対応）
static func resolve_transfer_transition(config: Dictionary) -> Dictionary:
	var has_new_transition := config.has("transition_type")
	var has_new_color := config.has("color_r") or config.has("color_g") or config.has("color_b")
	if has_new_transition or has_new_color:
		var t := clamp_transition_type(int(config.get("transition_type", TransitionType.SIMPLE_SWITCH)))
		var r := clamp_rgb_component(int(config.get("color_r", 0)))
		var g := clamp_rgb_component(int(config.get("color_g", 0)))
		var b := clamp_rgb_component(int(config.get("color_b", 0)))
		return {
			"transition_type": t,
			"color_r": r,
			"color_g": g,
			"color_b": b,
			"color": make_color_from_rgb(r, g, b),
		}
	# 旧形式 fade_type: 0=黒フェード, 1=白フェード, 2=クロスフェード, 3=瞬間切り替え
	var legacy_fade := clampi(int(config.get("fade_type", 0)), 0, 3)
	match legacy_fade:
		1:
			return {
				"transition_type": TransitionType.SIMPLE_SWITCH,
				"color_r": 255,
				"color_g": 255,
				"color_b": 255,
				"color": make_color_from_rgb(255, 255, 255),
			}
		2:
			return {
				"transition_type": TransitionType.CROSSFADE,
				"color_r": 0,
				"color_g": 0,
				"color_b": 0,
				"color": make_color_from_rgb(0, 0, 0),
			}
		3:
			return {
				"transition_type": TransitionType.INSTANT_SWITCH,
				"color_r": 0,
				"color_g": 0,
				"color_b": 0,
				"color": make_color_from_rgb(0, 0, 0),
			}
		_:
			return {
				"transition_type": TransitionType.SIMPLE_SWITCH,
				"color_r": 0,
				"color_g": 0,
				"color_b": 0,
				"color": make_color_from_rgb(0, 0, 0),
			}


## バトル開始時の遷移設定を解決する（未指定時はシステムDB設定を使用）
static func resolve_battle_transition(config: Dictionary, system_db: GameSystemDatabase) -> Dictionary:
	var sys_type := TransitionType.SIMPLE_SWITCH
	var sys_r := 0
	var sys_g := 0
	var sys_b := 0
	if system_db != null:
		var raw_sys_type: Variant = system_db.get("battle_start_transition_type")
		if raw_sys_type != null:
			sys_type = clamp_transition_type(int(raw_sys_type))
		var raw_sys_r: Variant = system_db.get("battle_start_fade_color_r")
		if raw_sys_r != null:
			sys_r = clamp_rgb_component(int(raw_sys_r))
		var raw_sys_g: Variant = system_db.get("battle_start_fade_color_g")
		if raw_sys_g != null:
			sys_g = clamp_rgb_component(int(raw_sys_g))
		var raw_sys_b: Variant = system_db.get("battle_start_fade_color_b")
		if raw_sys_b != null:
			sys_b = clamp_rgb_component(int(raw_sys_b))

	var raw_type := int(config.get("battle_transition_type", TRANSITION_USE_SYSTEM_DEFAULT))
	var resolved_type := sys_type if raw_type < 0 else clamp_transition_type(raw_type)

	var use_custom_color := bool(config.get("battle_fade_color_use_custom", false))
	var r := clamp_rgb_component(int(config.get("battle_fade_color_r", sys_r))) if use_custom_color else sys_r
	var g := clamp_rgb_component(int(config.get("battle_fade_color_g", sys_g))) if use_custom_color else sys_g
	var b := clamp_rgb_component(int(config.get("battle_fade_color_b", sys_b))) if use_custom_color else sys_b

	return {
		"transition_type": resolved_type,
		"color_r": r,
		"color_g": g,
		"color_b": b,
		"color": make_color_from_rgb(r, g, b),
	}
