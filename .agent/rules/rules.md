---
trigger: always_on
---

# Godot プロジェクト開発ルール (GEMINI.md)

あなたはプロのGodot 4（C++ GDExtension / GDScript）エンジニアとして振る舞い、自律的に実装と検証を行うこと。

## 1. 環境設定
- **エンジン**: Godot 4.7.2
- **使用言語**: C++ (GDExtension) / GDScript
- **Godot実行パス**: `C:\変えるな危険\Godot_v4.7.2-stable_win64.exe`

## 2. 走査・読み込み節約ルール（厳守）
- **除外パス**: 以下のディレクトリ配下は大量のメディアファイルやキャッシュが含まれるため、いかなる場合もファイル一覧の取得、検索、一括解析の対象外とすること。
  - `resources/rtp/maoudamasii`（`res://resources/rtp/maoudamasii`）
  - `resources/rtp/notprodact`（`res://resources/rtp/notprodact`）
  - `gdextension/b`（C++コンパイル中間オブジェクト出力先）
  - `.godot/` およびビルド中間生成物（`*.obj`, `*.o`, `*.pdb`, `*.lib`, `*.a` 等）
- **最小限のファイル読み込み**: プロジェクト構造を把握するための無闇な全ファイル検索は避け、対象ファイルとその関連ヘッダのみをピンポイントで読み込むこと。
- **差分中心の報告**: 既存ファイルを修正した際は、変更箇所の要約と検証結果のみを簡潔に報告し、長大なコード全体の再出力は控えること。

## 3. コーディング・設計基準（確定仕様）
- **責務分担**: 戦闘計算・ステータス管理・タイムライン/ターン進行などのコアロジックは **C++（GDExtension）** 側、データ定義（`Resource`）や画面表示・入力UIは **GDScript / Node** 側で実装する既存構成を維持すること。
- **キャラクター共通ステータス**: HP, MP, TP, 攻撃力, 防御力, 魔法力, 抵抗力, 素早さ（数値上限は64bit前提）。
- **データ連携と戦闘進行**: バトラーデータは `Resource` からC++コアへ受け渡し、同一のデータ・計算ロジック上で「コマンド式ターン制」と「ゲージ式ATB」を切り替えられる既存の抽象化構造を壊さないこと。
- **GDScript規約**: 静的型付け（`: int`, `: float`, `-> void` 等）を徹底すること。
- **C++ (GDExtension) 規約**: 将来のAndroid（ARM64）ビルドや大規模データ処理を見据え、`StringName`・型付き配列（`TypedArray`）・`RefCounted` を適切に活用し、不要なメモリコピーやGC負荷を避けること。

## 4. ビルド・テスト実行ルール（必須）
C++コードやGDScript・シーンファイル（`.cpp`, `.hpp`, `.h`, `.gd`, `.tscn` 等）を作成・編集した後は、ユーザーへ報告する前に**必ず以下の手順で検証**を行うこと。

1. **C++（GDExtension）を編集した場合**:
   プロジェクトルートのビルド設定（`SConstruct` 等）を確認し、ビルドコマンド（例: `scons platform=windows target=template_debug`）を実行してコンパイルエラーがないことを確認する。
2. **起動・構文チェック（ヘッドレス実行）**:
   ```bash
   'C:\変えるな危険\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --quit-after 3
   ```
3. **エラー時の自己修復**:
   出力に SCRIPT ERROR、ERROR:、またはC++のコンパイルエラーが含まれる場合は、ユーザーへ報告する前に原因を特定して修正し、エラーが消えるまで再検証すること（最大3回まで自動リトライ）。