# 一句。（ikku）

> 友達と、突然、五・七・五。

**アプリを開く: https://kdt26aie40002-ops.github.io/ikku./**（スマホ・PC のブラウザで開けます。メールアドレスで登録して使います）

**プレゼン資料: https://claude.ai/artifact/XbqLfegjBMuJUgALatBZoV**（アプリの紹介・使い方・技術・広告による収益モデル・今後の予定）

友達同士の招待制ルームで、誰かが押した「強制ここで一句！」をきっかけに、全員が3分以内に川柳を詠むSNSです。
締め切りと同時に全員の句が一斉に公開され、リアクションとチャットで盛り上がります。

- 完全招待制（公開ルーム一覧・おすすめなし）
- 投稿は「強制ここで一句！」のときだけ（自由投稿・投票・ランキングなし）
- 発動は 1ルームにつき3時間に1回。判定はすべてサーバー側で行う
- デモ用に、設定の「発動の待ち時間をリセット」で、参加しているルームの待ち時間をなくせる

## いまの状態

| フェーズ | 状態 |
|---|---|
| Phase 1 環境構築 | ✅ 完了（Flutter 3.50.1 / Web 対応） |
| Phase 2 UI 実装 | ✅ 完了（全画面が動く） |
| デモ版（データベースなし） | ✅ 完了（接続設定なしで起動したとき。ブラウザに保存・ウィンドウ間の通知） |
| **Phase 3 バックエンド（Supabase）** | ✅ 完了（Supabase に接続済み。公開版もつながっています） |
| Phase 4 プッシュ通知（FCM） | ⏸ 保留 |
| Phase 5 仕上げ | 一部完了（通知の許可の導線） |

**公開版は Supabase（サーバー）につながっています。** 友達がそれぞれのスマホや PC から、同じルームで使えます。
接続設定（`app/env/*.json`）なしで起動したときは、データベースを使わないデモ版で動きます（データはそのブラウザの中だけに保存）。
詳しくは [docs/ROADMAP.md](docs/ROADMAP.md)。

## 動かし方（Web ブラウザ）

前提: Flutter 3.50 以上（このPCでは `C:\Users\koyo\develop\flutter` に導入済み）と Chrome。

```sh
cd app
flutter pub get
flutter run -d chrome
```

接続設定を渡さずに起動すると、デモ版（データベースなし）で動きます。
「強制ここで一句！」の3分を待たずに結果発表まで確かめたいときは、制限時間を短くできます（デモ版のときだけ有効）。

```sh
flutter run -d chrome --dart-define=MOCK_CHALLENGE_SECONDS=60
```

### Supabase につないで動かす

接続情報を `app/env/dev.json`（Git 管理外。書き方は `app/env/dev.example.json`）に書いて起動します。
Supabase 側の準備（SQL の実行・メールの設定）は [docs/SETUP.md](docs/SETUP.md) にあります。

```sh
cd app
flutter run -d chrome --dart-define-from-file=env/dev.json
```

データベースの設計（テーブル・権限・関数）は `supabase/migrations/` にあります。
ローカルで試すときは Supabase CLI と Docker で `supabase start` を実行し、`env/dev.json` に表示された URL と公開キーを書きます。

### デモ版の使い方（接続設定なしで起動したとき）

1. ログイン画面の「デモユーザーでログイン」から、ユーザーを選ぶ（ログイン状態はウィンドウごと）
2. **二人で試すとき**: 同じブラウザで新しいウィンドウ（`Ctrl+N`）を開き、同じ URL で別のユーザーを選ぶ
   - 例: ウィンドウAで「ゆう」、ウィンドウBで「みお」 → B で「バイト終わり組」を発動すると、A の画面の上にお知らせが出る
   - メッセージを送った場合も、相手のウィンドウにお知らせが出る
   - 通知を許可しておくと、ほかのウィンドウを見ている間はブラウザの通知（OS の通知欄）も出る
3. データを最初の状態に戻すときは、設定の「デモデータを初期状態に戻す」

初期データ（「ゆう」から見た状態）:

| ルーム | 状態 |
|---|---|
| 高校の同期 | いま「強制ここで一句！」の最中 |
| ゼミの民 | 25分前に発動済み → 発動制限中 |
| バイト終わり組 | まだ一度も発動していない → すぐ発動できる（メンバー: みお・ゆう・りん） |
| サークルの残党 | 未参加。ホームの「招待コードで参加」で **DEMO-5757** を入れると参加できる |

どのウィンドウでもログインしていないメンバーは、イベント中にランダムなタイミングで投稿し、公開後にリアクションします。

**デモ版の制限**
- 別のブラウザや別のスマホとはデータを共有できない（共有には Phase 3 のサーバーが必要）
- ブラウザの通知は、PC の Chrome / Edge などで動作。Android 版 Chrome と iPhone ではアプリ内のお知らせだけ
- ブラウザの保存容量には上限がある（画像は小さく縮めて保存）

### テスト

```sh
cd app
flutter analyze
flutter test
```

発動制限・同時押し・締め切り・一斉公開・二重投稿の禁止・招待と退出などのルール、
ブラウザへの保存とウィンドウ間の同期、通知の判定と、
「ルームで発動 → 投稿 → 締め切りで結果発表」「別のウィンドウの発動がお知らせされる」画面の流れをテストしています。

### Web に公開する（GitHub Pages）

公開中: **https://kdt26aie40002-ops.github.io/ikku./**（Supabase につながった版）

更新するときは、リポジトリで次のスクリプトを実行します（Git Bash）。ビルドして `gh-pages` ブランチに置くと、1〜2分で反映されます。
`app/env/prod.json`（Git 管理外。書き方は `dev.example.json` と同じ）があれば Supabase につないだ版、なければデモ版をビルドします。

```sh
scripts/deploy_github_pages.sh
```

- GitHub Pages は「どの URL でも index.html を返す」設定ができないので、`404.html` にも同じものを置いて、
  `/invite/コード` などを直接開いてもアプリが起動するようにしています
- 別のサービス（Firebase Hosting など）に置く場合は、`flutter build web --release` の結果（`app/build/web`）を置き、
  存在しないパスは `index.html` を返す設定（SPA のリライト）にしてください

## 技術構成

| 領域 | 技術 |
|---|---|
| フロントエンド | Flutter（Dart）。Web を優先。Android / iOS も同じコードで対応予定 |
| 状態管理 / 画面遷移 | Riverpod 3 / go_router 18 |
| バックエンド | Supabase（PostgreSQL・Auth・Realtime・Storage・Edge Functions） |
| プッシュ通知 | Firebase Cloud Messaging |

> Flutter 3.47 以降、`package:flutter/material.dart` は非推奨になり `package:material_ui` に移りました。
> このプロジェクトは新しい `material_ui` / `cupertino_ui` を使っています。

## ディレクトリ構成

```
.
├── app/                       Flutter アプリ
│   ├── env/                   接続設定（dev.example.json だけ Git 管理。dev.json / prod.json は管理外）
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/               アプリの骨組み（ルーター・下部ナビ・PC 用の中央寄せ・お知らせの表示）
│   │   ├── core/              画面に依存しない共通部品
│   │   │   ├── config/        設定値（dart-define）
│   │   │   ├── theme/         色・余白・テーマ（白基調／イベント画面は黒基調）
│   │   │   ├── widgets/       ボタン・カード・入力欄・シートなどの共通コンポーネント
│   │   │   ├── storage/       ブラウザへの保存（localStorage / sessionStorage）
│   │   │   ├── notifications/ ブラウザの通知
│   │   │   └── utils/         日付表示・サーバー時刻・入力チェック
│   │   ├── data/
│   │   │   ├── models/        ルーム・イベント・川柳・メッセージなど
│   │   │   ├── repositories/  画面から使うインターフェース
│   │   │   ├── supabase/      Supabase の実装
│   │   │   ├── mock/          デモ版の実装（ブラウザに保存。サーバーのルールも再現）
│   │   │   └── providers.dart どの実装を使うかをここで決める
│   │   ├── shared/            複数の画面で使う部品（川柳カード・リアクション）
│   │   └── features/          画面ごと（home / room / challenge / chat / mypage / settings / auth / notifications）
│   ├── test/
│   └── web/                   index.html・アイコン・manifest
├── supabase/                  データベースの設計（migrations/ の SQL：テーブル・RLS・関数）とローカル用の設定
└── docs/                      設定手順・ロードマップ
```

画面はリポジトリのインターフェースだけを使います。接続設定があれば `data/supabase/`、なければ `data/mock/`（デモ版）の実装を
`data/providers.dart` で選ぶので、画面のコードはどちらでも同じです。

## 秘密情報の扱い

- 接続情報は `app/env/dev.json`・`prod.json` に書き、`--dart-define-from-file` で渡す（Git 管理外）
- アプリに入れるのは公開用の **Publishable key** だけ。公開されても困らないキーで、データは RLS（行ごとの権限）で守る
- Supabase の **service_role キーはアプリに絶対に入れない**（Edge Functions の環境変数だけで使う）
- Firebase のサービスアカウント鍵も Supabase の Secrets に入れ、Git にはコミットしない

外部サービスの設定手順は [docs/SETUP.md](docs/SETUP.md) を見てください。
