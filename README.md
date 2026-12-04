# 一句。（ikku）

> 友達と、突然、五・七・五。

友達同士の招待制ルームで、誰かが押した「強制ここで一句！」をきっかけに、全員が10分以内に川柳を詠むSNSです。
締め切りと同時に全員の句が一斉に公開され、リアクションとチャットで盛り上がります。

- 完全招待制（公開ルーム一覧・おすすめなし）
- 投稿は「強制ここで一句！」のときだけ（自由投稿・投票・ランキングなし）
- 発動は 1ルームにつき1時間に1回。判定はすべてサーバー側で行う

## いまの状態

| フェーズ | 状態 |
|---|---|
| Phase 1 環境構築 | ✅ 完了（Flutter 3.50.1 / Web 対応） |
| Phase 2 UI 実装 | ✅ 完了（**仮データ**で全画面が動く） |
| Phase 3 バックエンド（Supabase） | ⏳ 未着手：Supabase プロジェクトの用意が必要 |
| Phase 4 強制イベント・プッシュ通知 | ⏳ 未着手：Firebase プロジェクトの用意が必要 |
| Phase 5 仕上げ | ⏳ 未着手 |

**現在はサーバーに接続していません。** データはブラウザのメモリ上にある仮データで、再読み込みすると元に戻ります。
アプリ内の設定画面にも「仮データで動いています」と表示されます。詳しくは [docs/ROADMAP.md](docs/ROADMAP.md)。

## 動かし方（Web ブラウザ）

前提: Flutter 3.50 以上（このPCでは `C:\Users\koyo\develop\flutter` に導入済み）と Chrome。

```sh
cd app
flutter pub get
flutter run -d chrome
```

「強制ここで一句！」の10分を待たずに結果発表まで確かめたいときは、制限時間を短くできます（仮データのときだけ有効）。

```sh
flutter run -d chrome --dart-define=MOCK_CHALLENGE_SECONDS=60
```

### 仮データの中身

最初から「ゆう」としてログインした状態で始まります。

| ルーム | 状態 |
|---|---|
| 高校の同期 | いま「強制ここで一句！」の最中 |
| ゼミの民 | 25分前に発動済み → 発動制限中 |
| バイト終わり組 | まだ一度も発動していない → すぐ発動できる |
| サークルの残党 | 未参加。ホームの「招待コードで参加」で **DEMO-5757** を入れると参加できる |

ほかのメンバーは、イベント中にランダムなタイミングで投稿し、公開後にリアクションします。

### テスト

```sh
cd app
flutter analyze
flutter test
```

発動制限・同時押し・締め切り・一斉公開・二重投稿の禁止・招待と退出などのルールと、
「ルームで発動 → 投稿 → 締め切りで結果発表」の画面の流れをテストしています。

### Web 用にビルドする

```sh
cd app
flutter build web --release
```

`app/build/web` を静的サイトとして公開できます。URL は `/invite/コード` のような形なので、
**存在しないパスは `index.html` を返す設定（SPA のリライト）** が必要です（Firebase Hosting なら設定1行）。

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
│   ├── env/                   接続設定（dev.example.json だけ Git 管理。dev.json は管理外）
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/               アプリの骨組み（ルーター・下部ナビ・PC 用の中央寄せ）
│   │   ├── core/              画面に依存しない共通部品
│   │   │   ├── config/        設定値（dart-define）
│   │   │   ├── theme/         色・余白・テーマ（白基調／イベント画面は黒基調）
│   │   │   ├── widgets/       ボタン・カード・入力欄・シートなどの共通コンポーネント
│   │   │   └── utils/         日付表示・サーバー時刻・入力チェック
│   │   ├── data/
│   │   │   ├── models/        ルーム・イベント・川柳・メッセージなど
│   │   │   ├── repositories/  画面から使うインターフェース
│   │   │   ├── mock/          仮データの実装（サーバーのルールも再現）
│   │   │   └── providers.dart どの実装を使うかをここで決める
│   │   ├── shared/            複数の画面で使う部品（川柳カード・リアクション）
│   │   └── features/          画面ごと（home / room / challenge / chat / mypage / settings / auth）
│   ├── test/
│   └── web/                   index.html・アイコン・manifest
├── supabase/                  （Phase 3 で追加）マイグレーション・RLS・Edge Functions
└── docs/                      設定手順・ロードマップ
```

画面はリポジトリのインターフェースだけを使います。Phase 3 では `data/supabase/` に実装を足し、
`data/providers.dart` で差し替えるだけで、画面のコードはそのまま動く設計です。

## 秘密情報の扱い

- 接続情報は `app/env/dev.json` に書き、`--dart-define-from-file=env/dev.json` で渡す（Git 管理外）
- Supabase の **service_role キーはアプリに絶対に入れない**（Edge Functions の環境変数だけで使う）
- Firebase のサービスアカウント鍵も Supabase の Secrets に入れ、Git にはコミットしない

外部サービスの設定手順は [docs/SETUP.md](docs/SETUP.md) を見てください。
