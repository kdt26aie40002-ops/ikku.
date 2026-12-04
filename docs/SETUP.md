# 環境構築と外部サービスの設定

## 1. 開発環境（このPC：Windows 11）

| ツール | 状態 | 備考 |
|---|---|---|
| Flutter 3.50.1 / Dart 3.14 | ✅ 導入済み | `C:\Users\koyo\develop\flutter`。ユーザーの PATH に追加済み（新しいターミナルで有効） |
| Chrome | ✅ あり | Web 版の実行・確認に使う |
| Android Studio 2026.2 | ✅ 導入済み | Android SDK は**未セットアップ**（下記） |
| JDK | ✅ Android Studio 同梱の JDK 25 を使う設定済み | 本体の Java 26 は Flutter が未対応のため |
| Node.js | ❌ なし | Phase 3〜4 で Supabase CLI / Firebase CLI に使う |
| Docker Desktop | ⚠️ 導入済み・停止中 | Supabase をローカルで動かすときだけ必要 |
| Xcode（iOS） | ❌ 不可 | iOS 版のビルドには Mac が必要 |

### Android で動かしたいとき（任意）

1. Android Studio を起動し、最初のセットアップ画面に従って Android SDK を入れる
2. ライセンスに同意する: `flutter doctor --android-licenses`
3. `flutter doctor` で Android toolchain が ✓ になればOK

### iOS について

- iOS 版のビルド・実機確認には Mac と Xcode が必要
- iOS アプリでプッシュ通知を使うには Apple Developer Program（有料）への登録が必要
- Web 版は iPhone の Safari でも動く。ただし iPhone の Web プッシュ通知は「ホーム画面に追加」したときだけ（iOS 16.4 以降）

---

## 2. Supabase（Phase 3 で必要）

### 用意してほしいもの

1. https://supabase.com でアカウントとプロジェクトを作る（無料プランで可。リージョンは Tokyo 推奨）
2. ダッシュボードの **Project Settings → API Keys** から次の2つを控える
   - Project URL（`https://xxxx.supabase.co`）
   - **Publishable key**（`sb_publishable_...`）
   - ⚠️ Secret key / service_role key はアプリに入れない

### アプリへの設定

```sh
cd app
cp env/dev.example.json env/dev.json   # dev.json は Git 管理外
```

`env/dev.json` に URL と Publishable key を書き、次のように起動する。

```sh
flutter run -d chrome --dart-define-from-file=env/dev.json
```

### Phase 3 でこちらが行うこと

- `supabase/migrations/` にテーブル・制約・RLS・関数を作成（設計は [ROADMAP.md](ROADMAP.md)）
- Supabase CLI で DB に反映（`supabase link` → `supabase db push`）。CLI の導入には Node.js か Scoop を使う
- Auth: メールアドレス＋パスワード。Web で使うため、Auth の **Site URL / Redirect URLs** に公開先の URL を登録する
- Storage: プロフィール画像・ルームアイコン用のバケット

---

## 3. Firebase Cloud Messaging（Phase 4 で必要）

### 用意してほしいもの

1. https://console.firebase.google.com でプロジェクトを作る
2. **Web アプリ**を追加する（Android / iOS はあとから追加できる）
3. **プロジェクトの設定 → Cloud Messaging → ウェブプッシュ証明書** で鍵ペア（VAPID 鍵）を生成する
4. **プロジェクトの設定 → サービス アカウント** で秘密鍵（JSON）を作る
   - ⚠️ この JSON は Git に入れない。Supabase の Secrets（Edge Functions の環境変数）に登録する

### 仕組み（予定）

- 「強制ここで一句！」の発動や新着メッセージをサーバーが記録 → Supabase Edge Functions が FCM でルームのメンバーに通知
- Web では通知の受信に Service Worker（`firebase-messaging-sw.js`）が必要
- 通知の許可は、ブラウザのダイアログで利用者が許可する必要がある（アプリ内に許可の導線を用意する）

---

## 4. 公開（Web）

### いま：GitHub Pages（デモ版）

`scripts/deploy_github_pages.sh` でビルドし、`gh-pages` ブランチに置いて公開している。
公開先は https://kdt26aie40002-ops.github.io/ikku./ 。
リポジトリの **Settings → Pages** で、公開元が `gh-pages` ブランチ（`/ (root)`）になっていることを確認する。

### Phase 4 以降：Firebase Hosting（推奨）

FCM で Firebase を使うので、サーバーとつなぐ段階では **Firebase Hosting** がおすすめ。
招待リンク（`/invite/コード`）を開けるよう、すべてのパスを `index.html` に向けるリライトを設定する。

```json
{
  "hosting": {
    "public": "app/build/web",
    "rewrites": [{ "source": "**", "destination": "/index.html" }]
  }
}
```
