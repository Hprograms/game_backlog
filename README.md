<div align="center">

# ツミクエスト (Tsumi-Quest)

<img src="docs/TsumiQuest-logo2.png" width="280" alt="ツミクエスト ロゴ">

**積まれたゲームは、あなたが挑むべきクエストだ！**

「ツミクエスト」は、増え続ける積みゲーをRPG感覚で楽しく消化することを目指したWebアプリケーションです。ゲームのプレイ時間やクリア状況に応じて経験値を獲得したり、条件を達成してトロフィーを収集したりすることで、積みゲーを消化する過程そのものを楽しめる体験を提供します。

</div>

<br>

[![Deploy Status](https://img.shields.io/badge/AWS-tsumiquest.com-FF9900?logo=amazonaws&logoColor=white)](https://tsumiquest.com)


> ※インフラコスト最適化のため、非稼働時は Terraform の `-target` 指定により ECS・RDS・ElastiCache を停止しています（IaCは `terraform/` ディレクトリで公開しています）。

<br>

## ハッカソン出場

「技育展2026 オンライン予選大会」に出展しました。

- **発表資料：** [Canva スライド資料](https://canva.link/fg6ae2idpqml1ql)

<br>

## アプリの利用イメージ

### 1. ゲーム検索
<img src="docs/game_suggest.png" width="600">

ゲームタイトルを入力すると、IGDB APIと連携して該当するゲームの候補やパッケージ画像を取得します。タイトルの一部を入力するだけで候補を確認できるため、ゲーム情報を手動で入力する手間を減らしています。

---

### 2. ゲーム登録
<img src="docs/register_game.png" width="600">

検索候補からゲームを選択すると、パッケージ画像やプラットフォーム、ジャンルなどの情報が自動で入力されます。購入時期やプレイ期間、プレイ時間などを登録できます。

---

### 3. ゲーム詳細・ホーム画面

| ゲーム詳細画面 | ホーム画面 |
| :---: | :---: |
| <img src="docs/after_registration_game.png" width="400"> | <img src="docs/home.png" width="400"> |

登録したゲームの詳細情報や進行状況を確認できます。また、ゲームパッケージが並ぶホーム画面によって、自分だけのゲーム棚を作ることができます。

<br>

## 制作背景

ゲームを購入したものの、なかなか遊ぶ時間が取れず、積みゲーが増えてしまうことがあります。私自身もそのような経験があり、積みゲーを単なる管理対象として扱うのではなく、RPGのクエストをクリアしていくような楽しさに変えられないかと考え、開発を始めました。

そこで、次の2つを重視して設計しました。

- **プレイするきっかけを作る：** ゲームのプレイ時間に応じて経験値を獲得できるようにし、ゲームを遊ぶこと自体がモチベーションにつながる仕組みを取り入れました。
- **クリアする達成感を高める：** ゲームをクリアすると大量の経験値を獲得できるようにし、最後まで遊び切ることにも報酬を設けました。

単にゲームの進行状況を記録するだけでなく、ゲームを遊ぶことやクリアすることに楽しさを加えることを目指しています。

<br>

## 主な機能

### ゲーム管理
- IGDB APIと連携したゲームタイトル検索・サジェスト
- ゲーム情報・パッケージ画像の自動取得
- ゲームの購入時期、プレイ期間、プレイ時間、評価、メモの記録
- 「未プレイ」「プレイ中」「クリア済」などのステータス管理
- Active Storageによるオリジナル画像のアップロード

### ゲーミフィケーション
- プレイ時間に応じた経験値の獲得（画面横断で計測できるフローティングタイマー対応）
- ゲームクリア時の固定経験値報酬
- 経験値に応じたレベルアップ
- トロフィーの獲得
- ゲームの開始・クリア履歴を記録するアクティブログ（冒険の書）

### その他
- Clerkによるユーザー認証
- DeepL APIによるゲームあらすじの日本語翻訳

<br>

## 開発で工夫したこと

### 1. ゲーム検索機能のパフォーマンス改善

ゲーム検索機能の実装当初、検索候補が表示されるまでに**約8秒**かかる問題がありました。原因を調査したところ、検索候補の取得時に、ゲームのあらすじを毎回 **DeepL API** で翻訳していたことが分かりました。

そこで、翻訳処理を検索時ではなく、ユーザーがゲームの保存を確定したタイミングで実行するように変更しました。これにより、検索時に不要な翻訳処理を行わずに済むようになり、表示時間を**約2秒**まで短縮しました。

さらに、検索速度を改善するため、**Amazon ElastiCache for Redis** によるキャッシュを導入しました。IGDB APIから取得したゲームの基本情報・詳細情報をRedisにキャッシュし、再検索時にはキャッシュから情報を取得する仕組みに変更しました。その結果、キャッシュ利用時のサジェスト表示時間を**約20ms**まで短縮し、同じゲームに対する不要な外部API通信も抑制しました。

> **改善結果**
>
> | 状態 | サジェスト表示時間 |
> | :--- | ---: |
> | 改善前 | 約8秒 |
> | 翻訳処理のタイミング変更後 | 約2秒 |
> | Redis導入後（キャッシュ利用時） | 約20ms |

---

### 2. 過去のゲーム記録にも価値を持たせるトロフィー機能

経験値機能は、現在またはこれからプレイするゲームのプレイ時間やクリアによって獲得する仕組みです。しかし、アプリの利用開始前にクリアしたゲームを登録しても、経験値は獲得できません。

そこで、過去にクリアしたゲームの登録にもメリットを持たせたいと考え、**トロフィー機能**を実装しました。累計クリア本数などの条件を達成するとトロフィーを獲得できるようにすることで、過去のゲーム実績も評価対象にしています。

これにより、これからプレイするゲームだけでなく、これまで遊んできたゲームも登録してコレクションしていく楽しさを提供しています。

---

### 3. CloudFront による SPA / API パス振り分けとデプロイ時の IP 自動紐づけ

独自ドメイン（`tsumiquest.com`）で安全に通信できるよう、**Amazon CloudFront** と **AWS Certificate Manager（ACM）** を組み合わせて HTTPS 化を行いました。また、React 移行に合わせて **フロントエンド（SPA）を非公開 S3、バックエンド（Rails API）を ECS Fargate** へ分離し、アプリ配信用の CloudFront でパスに応じた振り分けを行っています。

- **画面リクエスト（`/*`）：** OAC で保護されたフロント用 S3 バケット（`tsumiquest-frontend-bucket`）から React SPA を配信
- **API リクエスト（`/api/*`, `/rails/active_storage/*`, `/up`）：** キャッシュ無効設定で ECS Fargate（Rails JSON API）へ転送
- **SPA リロード対応（CloudFront Function）：** `default_cache_behavior` 専用の CloudFront Function で拡張子のないパスを `/index.html` へ書き換えることで、`/api/*` が返す 404/403 JSON を誤って上書きせずにクライアントサイドルーティングを実現

さらに、ECS Fargate ではタスクが再起動・再デプロイされるたびにパブリック IP アドレスが動的に変化します。そこで、**GitHub Actions** のデプロイワークフロー内に、起動した ECS タスクの最新パブリック IP を AWS CLI で自動取得し、Route 53 の A レコード（`origin.tsumiquest.com`）を自動更新（`UPSERT`）する処理を組み込みました。これにより、同一ドメイン（`https://tsumiquest.com`）のまま最新のフロントエンドとバックエンドが常に自動で紐づく仕組みを実現しています。

---

### 4. サーバーレスなシステム監視とDiscord通知基盤の構築

アプリケーションのエラーやリソースの高負荷を即座に検知できるよう、**CloudWatch・Amazon SNS・AWS Lambda** を連携させた監視・通知基盤を Terraform で構築しました。

- **アプリエラー監視：** CloudWatch Logs のメトリクスフィルターで Rails の500エラーや例外ログを検知
- **リソース監視：** CloudWatch Alarms で ECS の CPU・メモリ使用率の異常を検知
- **通知処理（Go製Lambda）：** Go で通知関数を実装し、異常検知時（`ALARM`）と自動復旧時（`OK`）に Discord へ自動通知

<br>

## 技術スタック

| 分類 | 技術 |
| :--- | :--- |
| バックエンド | Ruby 3.4 / Ruby on Rails 8.1（JSON API） |
| フロントエンド | React 19 / TypeScript / Vite 6 / Tailwind CSS 4 / React Router 7 |
| データベース | PostgreSQL (Amazon RDS) |
| キャッシュ | Amazon ElastiCache for Redis |
| コンテナ | Docker |
| インフラ | AWS (VPC, ECS Fargate, S3, CloudFront, Route 53, ACM, SSM) |
| IaC | Terraform |
| 監視・通知 | Amazon CloudWatch / Amazon SNS / AWS Lambda (Go) / Discord Webhook |
| CI/CD | GitHub Actions |
| 外部API | IGDB API / DeepL API |
| 認証 | Clerk |
| AI | Gemini Pro / GitHub Copilot |

<br>

## ディレクトリ構成

保守性と機能拡張性を高めるため、バックエンドとフロントエンドを分離したモノレポ構成を採用しています。

```text
tsumiquest/
├── .github/workflows/          # GitHub Actions（deploy.yml: 本番自動デプロイ / ci.yml: PR自動検証）
├── backend/                    # Ruby on Rails（JSON API・ビジネスロジック）
│   └── app/
│       ├── controllers/        # HTTPリクエスト受付・レスポンス返却（/api/v1/...）
│       ├── models/             # DBモデル・バリデーション・リレーション
│       ├── services/           # 経験値計算・トロフィー判定・外部API連携などのビジネスロジック
│       └── serializers/        # JSONレスポンス整形
├── frontend/                   # React + Vite + TypeScript + Tailwind CSS（SPA）
│   └── src/
│       ├── app/                # ルーティング・全画面Provider（認証 / タイマー / リザルト）・共通レイアウト
│       ├── pages/              # URLごとのページコンポーネント
│       ├── features/           # 機能ごとのUI・API通信・型定義（games / timer / rewards / trophies 等）
│       ├── components/         # 機能横断で再利用する共通UI部品
│       └── lib/                # APIクライアント・フォーマット用ユーティリティ
├── terraform/                  # AWSインフラ定義（IaC / 役割別フラット構成）
│   ├── main.tf                 # Terraform本体・AWSプロバイダ（東京 / バージニア）・共通data
│   ├── locals.tf               # プロジェクト名・ドメイン等の共通定数
│   ├── variables.tf            # 外部入力変数（domain_name 等）
│   ├── outputs.tf              # S3バケット名・CloudFront ID等の出力値
│   ├── network.tf              # VPC・パブリック/プライベートサブネット・IGW・ルートテーブル
│   ├── security_group.tf       # ECS / RDS / ElastiCache のセキュリティグループ
│   ├── iam.tf                  # ECSタスク実行ロール・Lambda実行ロール
│   ├── route53.tf              # 独自ドメイン（tsumiquest.com / origin.tsumiquest.com）
│   ├── acm.tf                  # CloudFront用SSL証明書（us-east-1）とDNS検証
│   ├── storage.tf              # 非公開S3バケット2種（ゲーム画像保存用 + Reactフロント配信用）
│   ├── cloudfront.tf           # CloudFront 2種（画像配信用 + アプリ配信用のSPA/APIパス振り分け・CloudFront Function）
│   ├── ecr.tf                  # Rails APIコンテナ用ECRリポジトリ
│   ├── ecs.tf                  # ECS Fargateクラスター・タスク定義・サービス
│   ├── database.tf             # RDS for PostgreSQL
│   ├── elasticache.tf          # ElastiCache for Redis
│   ├── monitoring.tf           # CloudWatch Logsフィルター・アラーム・SNSトピック
│   ├── lambda.tf               # Discord通知用LambdaとSNSサブスクリプション
│   └── lambda/                 # Discord通知用Go製Lambdaソースコード
└── docs/                       # README用画像・設計資料
```

<br>

## ローカル開発環境の起動手順

バックエンド（ポート `3000`）とフロントエンド（ポート `5173`）をそれぞれ起動します。

### 1. バックエンド（Rails API）

```bash
cd backend
bundle install
bundle exec rails db:prepare
bundle exec rails server
```

### 2. フロントエンド（React / Vite）

`frontend/.env.example` を参考に `frontend/.env` を作成し、`VITE_CLERK_PUBLISHABLE_KEY` を設定します。

```bash
cd frontend
npm install
npm run dev
```

起動後、ブラウザで `http://localhost:5173` にアクセスします（`/api` および `/rails/active_storage` へのリクエストは Vite のプロキシ経由で Rails に転送されます）。

### 3. テスト・ビルド確認

```bash
# バックエンド（RuboCop / Minitest）
cd backend
bundle exec rubocop
bundle exec rails test

# フロントエンド（TypeScript型チェック / Viteビルド）
cd frontend
npm run build

# インフラ（Terraform フォーマット / 構文検証）
cd terraform
terraform fmt -check -recursive
terraform validate
```

<br>

## AWSアーキテクチャ

<img width="1498" height="1282" alt="AWSアーキテクチャ図" src="docs/aws_architecture.png" />

### 技術選定理由

| 技術 / サービス | 選定理由 |
| :--- | :--- |
| **Terraform (IaC)** | AWSリソースの構築を役割別ファイル（`network.tf` / `storage.tf` / `cloudfront.tf` / `ecs.tf` 等）に分割してコード化し、再現性と保守性を担保するため。 |
| **GitHub Actions (CI/CD)** | `main` ブランチへのマージをトリガーに、**バックエンド**（Docker ビルド → ECR プッシュ → ECS デプロイ → Route 53 の IP 自動更新）と **フロントエンド**（Vite ビルド → S3 同期［Cache-Control 3層最適化］→ CloudFront キャッシュ無効化）を並列で自動デプロイするため。また、PR 作成時には RuboCop・Rails テスト・TypeScript/Vite ビルド・Terraform 検証を自動実行する CI も導入しています。 |
| **Amazon CloudFront / S3 / ACM** | 役割の異なる2つの非公開 S3 バケット（**React フロントエンド配信用 S3** と **ゲーム画像保存用 S3**）を OAC で保護しつつ高速配信するため。アプリ配信用 CloudFront で `/api/*` を ECS、それ以外をフロント用 S3 へパス振り分け（SPA リロードは CloudFront Function で対応）することで、同一ドメイン（`tsumiquest.com`）のまま HTTPS 化・CORS 回避・高速配信を両立しています。 |
| **Amazon ECS (Fargate)** | EC2のOS管理やパッチ適用などのサーバー運用負荷を省き、コンテナベースで Rails JSON API サーバーを安定稼働させるため。 |
| **Amazon RDS (PostgreSQL)** | ユーザー情報、ゲーム記録、トロフィーなどの永続データを安全に管理するため。インターネットから隔離されたプライベートサブネットに配置しています。 |
| **Amazon ElastiCache (Redis)** | 外部API（IGDB API）のレート制限回避と検索サジェストの高速化のため。検索クエリの正規化（前後空白削除・小文字統一）とあわせて検索結果をキャッシュし、キャッシュ利用時のサジェスト表示時間を約20msまで短縮しました。 |
| **VPC / Security Group** | データストア層（RDS / ElastiCache）をインターネットから隔離されたプライベートサブネットへ配置し、Security Group によってECSからの特定ポート通信のみを許可する堅牢なネットワークを構成するため。 |
| **CloudWatch / SNS / Lambda (Go)** | アプリケーションの500エラーログやECSのCPU・メモリ高負荷を自動検知し、Discordへリアルタイム通知するため。通知関数はコールドスタートが速くメモリ消費の少ない Go で実装しています。 |
| **SSM Parameter Store** | DB認証情報や外部APIキーなどの機密情報をソースコードやリポジトリに一切残さず、`SecureString` として暗号化・一元管理するため。 |

<br>

## AIを活用した開発プロセス

個人開発において、Gemini ProとGitHub Copilotを活用しています。

- **Gemini Pro：** 企画・要件定義、技術調査、実装方針の検討、タスク分割などに利用。
- **GitHub Copilot：** コードの実装や修正に利用。

開発では、大きな機能を一度に実装させるのではなく、Geminiを活用してタスクを小さな単位に分割するようにしています。その後、GitHub Copilotで個別のタスクを実装し、コードを確認しながら段階的に進めています。小さな変更を積み重ね、Pull Requestを通じてmainブランチに統合することで、一度に確認するコード量を抑え、実装内容の理解が不十分なまま開発が進むことを防ぐようにしています。

<br>

## 今後の展望

- ユーザー同士でゲームのプレイ記録や進捗を共有する機能
- ゲームのプレイ予定を管理できるカレンダー機能