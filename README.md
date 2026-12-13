# MrHRPGSystemGodot

Godot Engine 4.7（Mobile レンダラー）をベースに、GDScript と C++ GDExtension（`libbattle_core`）で構築された RPG 制作システム／エディタープロジェクトです。

---

## 主な機能

- **タイトル・ゲームデータ管理** (`scenes/title/title_scene.tscn`)
  - ゲームデータの選択・新規作成・名称変更・削除・書出（エクスポート）・読込（インポート）
  - ゲームプレイ（戦闘テスト／マップ）および各種エディターへの遷移
- **バトルシステム & オーディオ** (`gdextension/src/`, `scenes/battle/battle_test_scene.tscn`)
  - C++ GDExtension（`libbattle_core`）による高速な戦闘計算・タイムライン・状態異常管理
  - 各種データベース管理（バトラー、スキル、装備、状態異常、属性、条件、敵グループ、オーディオ、ゲームシステム、名前付き変数）
  - MIDI + SoundFont 再生（`MidiSoundfontStream`）および Ogg ループ補助（`OggLoopHelper`）
- **データベースエディター** (`scenes/editor/database_editor_scene.tscn`)
  - ゲーム内で使用する各種パラメータ・データベースの編集 UI
- **マップシステム & マップエディター** (`scenes/map/`)
  - マップエディター（タイル配置、イベント設置・コマンド編集）
  - マップランタイム、イベント実行、メニュー画面、ショップ画面、ゲームオーバー／スタッフロール演出

---



## 動作・開発環境

- **Godot Engine**: `4.7`（Mobile レンダラー、`config/version="0.0.0.4"`）
- **GDExtension をビルドする場合**:
  - Python + `SCons`（`pip install scons`）
  - `gdextension/godot-cpp`
  - **Windows (`x86_64`)**: Visual Studio（MSVC ビルドツール）
  - **Android (`arm64`)**: Android NDK

---

## ディレクトリ構成

```text
.
├── bin/               # ビルド済み GDExtension (.dll / .so) と battle_core.gdextension
├── docs/              # ドキュメント・各種レポート
├── gdextension/       # C++ GDExtension (libbattle_core) のソース (src/), godot-cpp, SConstruct
├── resources/         # デフォルトゲームデータ, フォント, RTP素材, SoundFont, ライセンス
├── scenes/            # シーンファイル (title, battle, editor, map)
├── scripts/           # GDScript (common, title, battle, editor, map)
├── tests/             # テストスクリプト
├── tools/             # GDExtension ビルドスクリプト・バージョン同期スクリプト
└── project.godot      # Godot プロジェクト設定
```

---

## セットアップと起動

1. リポジトリをクローンします。
2. Godot Engine 4.7 で `project.godot` を開きます。
3. プロジェクトを実行するとタイトル画面（`scenes/title/title_scene.tscn`）が起動します。

> **Note**: `bin/` に Windows (`x86_64`) および Android (`arm64`) 向けのビルド済みバイナリが配置されている場合は、そのままエディターから実行できます。C++ ソースを変更した場合やバイナリを再生成したい場合は、以下の手順でビルドしてください。

---

## GDExtension (`libbattle_core`) のビルド

`tools/` 配下のスクリプトからビルドできます。

### Windows (`x86_64`)
```powershell
.\tools\build_windows_gdextension.bat
```
ターゲットを指定する場合は PowerShell スクリプトを直接実行できます：
```powershell
.\tools\build_windows_gdextension.ps1 -Target debug   # debug | release | both
```

### Android (`arm64`)
```powershell
.\tools\build_android_gdextension.bat
```
（詳細オプションは `tools\build_android_gdextension.ps1` を参照してください。）

---

## ライセンス・利用規約

- **本システム・同梱素材・サンプルゲーム**: [`resources/license_MrH/MrHRPGSystem_License.txt`](resources/license_MrH/MrHRPGSystem_License.txt)
  - 非営利公開、無料・広告無しでの利用、自作発言の禁止、`rtp/notprodact` 内素材の商用・成人向け利用禁止などの規定があります。ご利用前に必ず全文をご確認ください。
- **フォント (M+ FONT)**: [`resources/license_MrH/Mplus_OFL.txt`](resources/license_MrH/Mplus_OFL.txt)
- **Godot Engine / サードパーティ**: [`resources/license/MIT_License.txt`](resources/license/MIT_License.txt) / [`resources/license/COPYRIGHT.txt`](resources/license/COPYRIGHT.txt)
