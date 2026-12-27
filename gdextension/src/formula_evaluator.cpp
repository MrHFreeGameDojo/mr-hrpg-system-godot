#include "formula_evaluator.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdlib>
#include <string>
#include <vector>

namespace hrpg {

namespace {

std::string to_lower_ascii(const std::string &p_str) {
	std::string out;
	out.reserve(p_str.size());
	for (unsigned char ch : p_str) {
		out.push_back(static_cast<char>(std::tolower(ch)));
	}
	return out;
}

std::string trim_ascii(const std::string &p_str) {
	size_t start = 0;
	while (start < p_str.size() && std::isspace(static_cast<unsigned char>(p_str[start]))) {
		++start;
	}
	size_t end = p_str.size();
	while (end > start && std::isspace(static_cast<unsigned char>(p_str[end - 1]))) {
		--end;
	}
	return p_str.substr(start, end - start);
}

class FormulaParser {
private:
	static constexpr int32_t MAX_RECURSION_DEPTH = 128;

	std::string src;
	size_t pos = 0;
	int32_t depth = 0;
	const FormulaContext &ctx;
	std::string error_msg;

	void skip_whitespace() {
		while (pos < src.size() && std::isspace(static_cast<unsigned char>(src[pos]))) {
			++pos;
		}
	}

	bool has_error() const {
		return !error_msg.empty();
	}

	void set_error(const std::string &p_msg) {
		if (error_msg.empty()) {
			error_msg = p_msg;
		}
	}

	bool peek_char(char &r_ch) {
		skip_whitespace();
		if (pos >= src.size()) {
			return false;
		}
		r_ch = src[pos];
		return true;
	}

	bool consume_char(char p_expected) {
		skip_whitespace();
		if (pos < src.size() && src[pos] == p_expected) {
			++pos;
			return true;
		}
		return false;
	}

	static bool is_ident_start(unsigned char c) {
		return std::isalpha(c) || c == '_';
	}

	static bool is_ident_part(unsigned char c) {
		return std::isalnum(c) || c == '_';
	}

	bool parse_identifier(std::string &r_ident) {
		skip_whitespace();
		if (pos >= src.size() || !is_ident_start(static_cast<unsigned char>(src[pos]))) {
			return false;
		}
		const size_t start = pos;
		++pos;
		while (pos < src.size() && is_ident_part(static_cast<unsigned char>(src[pos]))) {
			++pos;
		}
		r_ident = src.substr(start, pos - start);
		return true;
	}

	bool parse_number(double &r_value) {
		skip_whitespace();
		if (pos >= src.size()) {
			return false;
		}
		const char first = src[pos];
		if (!std::isdigit(static_cast<unsigned char>(first)) && first != '.') {
			return false;
		}
		// 単独の '.' は数値ではない
		if (first == '.' && (pos + 1 >= src.size() || !std::isdigit(static_cast<unsigned char>(src[pos + 1])))) {
			return false;
		}
		const size_t start = pos;
		bool seen_dot = false;
		while (pos < src.size()) {
			const char c = src[pos];
			if (std::isdigit(static_cast<unsigned char>(c))) {
				++pos;
			} else if (c == '.' && !seen_dot) {
				seen_dot = true;
				++pos;
			} else {
				break;
			}
		}
		// 数値直後に余計な '.' が続く場合は構文エラー
		if (pos < src.size() && src[pos] == '.') {
			set_error("不正な数値リテラルです。");
			return false;
		}
		const std::string token = src.substr(start, pos - start);
		char *end_ptr = nullptr;
		const double val = std::strtod(token.c_str(), &end_ptr);
		if (end_ptr == nullptr || *end_ptr != '\0' || !std::isfinite(val)) {
			set_error("数値リテラルの変換に失敗しました: " + token);
			return false;
		}
		r_value = val;
		return true;
	}

	double lookup_int_var(const std::string &p_key) const {
		if (ctx.int_vars == nullptr) {
			return 0.0;
		}
		const godot::String gkey = godot::String::utf8(p_key.c_str());
		if (ctx.int_vars->has(gkey)) {
			return static_cast<double>(static_cast<int64_t>((*ctx.int_vars)[gkey]));
		}
		// 整数キー辞書で渡された場合のフォールバック
		char *end_ptr = nullptr;
		const long long int_key = std::strtoll(p_key.c_str(), &end_ptr, 10);
		if (end_ptr != nullptr && *end_ptr == '\0') {
			const godot::Variant vkey(static_cast<int64_t>(int_key));
			if (ctx.int_vars->has(vkey)) {
				return static_cast<double>(static_cast<int64_t>((*ctx.int_vars)[vkey]));
			}
		}
		return 0.0;
	}

	double lookup_float_var(const std::string &p_key) const {
		if (ctx.float_vars == nullptr) {
			return 0.0;
		}
		const godot::String gkey = godot::String::utf8(p_key.c_str());
		if (ctx.float_vars->has(gkey)) {
			return static_cast<double>((*ctx.float_vars)[gkey]);
		}
		char *end_ptr = nullptr;
		const long long int_key = std::strtoll(p_key.c_str(), &end_ptr, 10);
		if (end_ptr != nullptr && *end_ptr == '\0') {
			const godot::Variant vkey(static_cast<int64_t>(int_key));
			if (ctx.float_vars->has(vkey)) {
				return static_cast<double>((*ctx.float_vars)[vkey]);
			}
		}
		return 0.0;
	}

	double parse_variable_subscript(bool p_is_float) {
		// '[' は呼び出し元で消費済み
		const size_t start = pos;
		size_t close_pos = src.find(']', start);
		if (close_pos == std::string::npos) {
			set_error("変数参照の閉じ括弧 ']' が見つかりません。");
			return 0.0;
		}
		std::string key = trim_ascii(src.substr(start, close_pos - start));
		pos = close_pos + 1;

		// クォートで囲まれたキー（例: V["1"], F['rate']）にも対応
		if (key.size() >= 2 && ((key.front() == '"' && key.back() == '"') || (key.front() == '\'' && key.back() == '\''))) {
			key = trim_ascii(key.substr(1, key.size() - 2));
		}
		if (key.empty()) {
			set_error("変数参照のIDが空です。");
			return 0.0;
		}
		return p_is_float ? lookup_float_var(key) : lookup_int_var(key);
	}

	double resolve_battler_member(const std::string &p_owner, const std::string &p_member) {
		const std::string owner_l = to_lower_ascii(p_owner);
		const std::string prop_l = to_lower_ascii(p_member);
		const bool is_actor = (owner_l == "a");
		const bool is_target = (owner_l == "b");
		if (!is_actor && !is_target) {
			set_error("未定義の対象識別子です: " + p_owner);
			return 0.0;
		}

		// 用途別専用プロパティ（命中率・クリティカル率）
		if (ctx.mode == FORMULA_MODE_HIT_RATE) {
			if (prop_l == "hit") {
				return is_actor ? ctx.actor_hit : ctx.target_hit;
			}
			if (prop_l == "eva") {
				return is_actor ? ctx.actor_eva : ctx.target_eva;
			}
		}
		if (ctx.mode == FORMULA_MODE_CRITICAL_RATE) {
			if (prop_l == "cri") {
				return is_actor ? ctx.actor_cri : ctx.target_cri;
			}
			if (prop_l == "cev") {
				return is_actor ? ctx.actor_cev : ctx.target_cev;
			}
		}

		const BattlerState *bs = is_actor ? ctx.actor : ctx.target;
		if (bs == nullptr) {
			// バトラー参照が存在しない場合は 0.0 を返す（共通プロパティ名チェックは継続）
			if (prop_l == "level" || prop_l == "hp" || prop_l == "mp" || prop_l == "tp" ||
					prop_l == "mhp" || prop_l == "mmp" || prop_l == "mtp" ||
					prop_l == "atk" || prop_l == "def" ||
					prop_l == "mat" || prop_l == "mag" ||
					prop_l == "mdf" || prop_l == "reg" ||
					prop_l == "agi" || prop_l == "spd" ||
					prop_l == "cus1" || prop_l == "cus2" || prop_l == "cus3" || prop_l == "cus4" || prop_l == "cus5") {
				return 0.0;
			}
			set_error("未定義の能力値プロパティです: " + p_owner + "." + p_member);
			return 0.0;
		}

		// 対象側 (b.*) 読み取り時は発動者の武器フィルタを一時停止して本来のステータスを取得
		auto read_stat = [&]() -> double {
			if (prop_l == "level") {
				return static_cast<double>(bs->get_level());
			}
			if (prop_l == "hp") {
				return static_cast<double>(bs->get_current_hp());
			}
			if (prop_l == "mp") {
				return static_cast<double>(bs->get_current_mp());
			}
			if (prop_l == "tp") {
				return bs->get_current_tp();
			}
			if (prop_l == "mhp") {
				return static_cast<double>(bs->get_max_hp());
			}
			if (prop_l == "mmp") {
				return static_cast<double>(bs->get_max_mp());
			}
			if (prop_l == "mtp") {
				return static_cast<double>(bs->get_max_tp());
			}
			if (prop_l == "atk") {
				return static_cast<double>(bs->get_effective_attack());
			}
			if (prop_l == "def") {
				return static_cast<double>(bs->get_effective_defense());
			}
			if (prop_l == "mat" || prop_l == "mag") {
				return static_cast<double>(bs->get_effective_magic_attack());
			}
			if (prop_l == "mdf" || prop_l == "reg") {
				return static_cast<double>(bs->get_effective_magic_defense());
			}
			if (prop_l == "agi" || prop_l == "spd") {
				return static_cast<double>(bs->get_effective_agility());
			}
			if (prop_l == "cus1") {
				return static_cast<double>(bs->get_effective_custom_stat_1());
			}
			if (prop_l == "cus2") {
				return static_cast<double>(bs->get_effective_custom_stat_2());
			}
			if (prop_l == "cus3") {
				return static_cast<double>(bs->get_effective_custom_stat_3());
			}
			if (prop_l == "cus4") {
				return static_cast<double>(bs->get_effective_custom_stat_4());
			}
			if (prop_l == "cus5") {
				return static_cast<double>(bs->get_effective_custom_stat_5());
			}
			set_error("未定義の能力値プロパティです: " + p_owner + "." + p_member);
			return 0.0;
		};

		if (is_target) {
			BattlerState::ScopedWeaponFilterPause target_pause(bs);
			return read_stat();
		}
		return read_stat();
	}

	double resolve_standalone_ident(const std::string &p_ident) {
		const std::string id_l = to_lower_ascii(p_ident);
		if (id_l == "gold") {
			return static_cast<double>(ctx.party_gold);
		}
		switch (ctx.mode) {
			case FORMULA_MODE_DAMAGE:
				if (id_l == "atkrate") {
					return ctx.atkrate;
				}
				if (id_l == "defrate") {
					return ctx.defrate;
				}
				if (id_l == "hpcost") {
					return ctx.hpcost;
				}
				if (id_l == "mpcost") {
					return ctx.mpcost;
				}
				if (id_l == "tpcost") {
					return ctx.tpcost;
				}
				if (id_l == "goldcost") {
					return ctx.goldcost;
				}
				if (id_l == "variablecost") {
					return ctx.variablecost;
				}
				break;
			case FORMULA_MODE_HIT_RATE:
				if (id_l == "skillhit") {
					return ctx.skillhit;
				}
				if (id_l == "success") {
					return ctx.hit_success;
				}
				break;
			case FORMULA_MODE_CRITICAL_RATE:
				if (id_l == "skillcri") {
					return ctx.skillcri;
				}
				break;
			case FORMULA_MODE_STATUS_INFLICT_RATE:
				if (id_l == "success") {
					return ctx.status_success;
				}
				break;
			case FORMULA_MODE_STATUS_DURATION:
				if (id_l == "turn") {
					return ctx.status_turn;
				}
				break;
		}
		set_error("未定義の識別子です: " + p_ident);
		return 0.0;
	}

	double evaluate_function_call(const std::string &p_func_name) {
		// '(' は呼び出し元で消費済み
		std::vector<double> args;
		if (!consume_char(')')) {
			while (true) {
				const double arg = parse_add_expr();
				if (has_error()) {
					return 0.0;
				}
				args.push_back(arg);
				if (consume_char(',')) {
					continue;
				}
				if (consume_char(')')) {
					break;
				}
				set_error("関数呼び出しの区切りまたは閉じ括弧 ')' が不正です: " + p_func_name);
				return 0.0;
			}
		}

		const std::string fn = to_lower_ascii(p_func_name);
		if (fn == "max") {
			if (args.size() != 2) {
				set_error("関数 max(x, y) は2個の引数が必要です。");
				return 0.0;
			}
			return std::max(args[0], args[1]);
		}
		if (fn == "min") {
			if (args.size() != 2) {
				set_error("関数 min(x, y) は2個の引数が必要です。");
				return 0.0;
			}
			return std::min(args[0], args[1]);
		}
		if (fn == "clamp") {
			if (args.size() != 3) {
				set_error("関数 clamp(x, min, max) は3個の引数が必要です。");
				return 0.0;
			}
			const double lo = std::min(args[1], args[2]);
			const double hi = std::max(args[1], args[2]);
			return std::clamp(args[0], lo, hi);
		}
		if (fn == "floor") {
			if (args.size() != 1) {
				set_error("関数 floor(x) は1個の引数が必要です。");
				return 0.0;
			}
			return std::floor(args[0]);
		}
		if (fn == "round") {
			if (args.size() != 1) {
				set_error("関数 round(x) は1個の引数が必要です。");
				return 0.0;
			}
			return std::round(args[0]);
		}
		if (fn == "abs") {
			if (args.size() != 1) {
				set_error("関数 abs(x) は1個の引数が必要です。");
				return 0.0;
			}
			return std::fabs(args[0]);
		}

		set_error("未定義の関数です: " + p_func_name);
		return 0.0;
	}

	double parse_primary() {
		if (++depth > MAX_RECURSION_DEPTH) {
			set_error("数式のネストが深すぎます。");
			return 0.0;
		}

		double value = 0.0;
		char ch = '\0';
		if (!peek_char(ch)) {
			set_error("式の途中で入力が終了しました。");
			--depth;
			return 0.0;
		}

		if (ch == '(') {
			++pos;
			value = parse_add_expr();
			if (!has_error() && !consume_char(')')) {
				set_error("閉じ括弧 ')' が不足しています。");
			}
		} else if (std::isdigit(static_cast<unsigned char>(ch)) || ch == '.') {
			if (!parse_number(value) && !has_error()) {
				set_error("数値の解析に失敗しました。");
			}
		} else if (is_ident_start(static_cast<unsigned char>(ch))) {
			std::string ident;
			parse_identifier(ident);
			const std::string ident_l = to_lower_ascii(ident);

			if ((ident_l == "v" || ident_l == "f") && consume_char('[')) {
				value = parse_variable_subscript(ident_l == "f");
			} else if (consume_char('(')) {
				value = evaluate_function_call(ident);
			} else if (consume_char('.')) {
				std::string member;
				if (!parse_identifier(member)) {
					set_error("'.' の後にプロパティ名がありません。");
				} else {
					value = resolve_battler_member(ident, member);
				}
			} else {
				value = resolve_standalone_ident(ident);
			}
		} else {
			set_error(std::string("予期しない文字です: '") + ch + "'");
		}

		--depth;
		return value;
	}

	double parse_unary() {
		double sign = 1.0;
		char ch = '\0';
		while (peek_char(ch) && (ch == '-' || ch == '+')) {
			++pos;
			if (ch == '-') {
				sign = -sign;
			}
		}
		return sign * parse_primary();
	}

	double parse_mul_expr() {
		double lhs = parse_unary();
		while (!has_error()) {
			char ch = '\0';
			if (!peek_char(ch)) {
				break;
			}
			if (ch == '*') {
				++pos;
				const double rhs = parse_unary();
				lhs = lhs * rhs;
			} else if (ch == '/') {
				++pos;
				const double rhs = parse_unary();
				// 0除算対策: 右辺が 0 の場合は 0 を返す
				lhs = (rhs == 0.0) ? 0.0 : (lhs / rhs);
			} else if (ch == '%') {
				++pos;
				const double rhs = parse_unary();
				// 0除算対策: 右辺が 0 の場合は 0 を返す
				lhs = (rhs == 0.0) ? 0.0 : std::fmod(lhs, rhs);
			} else {
				break;
			}
		}
		return lhs;
	}

	double parse_add_expr() {
		double lhs = parse_mul_expr();
		while (!has_error()) {
			char ch = '\0';
			if (!peek_char(ch)) {
				break;
			}
			if (ch == '+') {
				++pos;
				const double rhs = parse_mul_expr();
				lhs = lhs + rhs;
			} else if (ch == '-') {
				++pos;
				const double rhs = parse_mul_expr();
				lhs = lhs - rhs;
			} else {
				break;
			}
		}
		return lhs;
	}

public:
	FormulaParser(const std::string &p_src, const FormulaContext &p_ctx)
			: src(p_src), ctx(p_ctx) {}

	bool parse(double &r_result, std::string &r_error) {
		skip_whitespace();
		if (pos >= src.size()) {
			r_error = "数式スクリプトが空です。";
			return false;
		}
		const double val = parse_add_expr();
		if (has_error()) {
			r_error = error_msg;
			return false;
		}
		skip_whitespace();
		if (pos < src.size()) {
			r_error = std::string("式の末尾に余分なトークンがあります: '") + src.substr(pos) + "'";
			return false;
		}
		if (!std::isfinite(val)) {
			r_error = "数式の評価結果が有限値ではありません (NaN / Inf)。";
			return false;
		}
		r_result = val;
		return true;
	}
};

} // namespace

bool FormulaEvaluator::evaluate(
		const godot::String &p_script,
		const FormulaContext &p_ctx,
		double &r_result,
		godot::String &r_error) {
	const godot::String trimmed = p_script.strip_edges();
	if (trimmed.is_empty()) {
		r_error = godot::String::utf8("数式スクリプトが空です。");
		return false;
	}
	const godot::CharString utf8 = trimmed.utf8();
	const std::string src(utf8.get_data() != nullptr ? utf8.get_data() : "");

	FormulaParser parser(src, p_ctx);
	double val = 0.0;
	std::string err;
	if (!parser.parse(val, err)) {
		r_error = godot::String::utf8(err.c_str());
		return false;
	}
	r_result = val;
	r_error = godot::String();
	return true;
}

} // namespace hrpg
