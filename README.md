# devsecops-project
This is my first DevSecOps project built in AWS. Trying to study and understand the basics of DevSecOps 

# AWS DevSecOps Infrastructure & CI/CD Learning Project

## 1. プロジェクト概要

本プロジェクトは、AWS上にDevSecOpsを意識したインフラ基盤を構築し、TerraformによるInfrastructure as Code（IaC）、GitHub ActionsによるCI/CD、セキュリティ検証を実践することを目的とした個人学習プロジェクトです。

単にAWSリソースを構築するだけでなく、インフラのコード管理から検証、デプロイ、削除までの一連の流れを自動化し、安全かつ再現性のある開発環境を確立することを目指しています。

現在は、今後のPythonによるバックエンド開発やアプリケーション開発、インフラ自動化の学習に活用できる基盤を整えることに重点を置いています。

そのため、一般公開する本番サービスの運用を目的としたものではなく、必要なときにAWSリソースをデプロイし、検証終了後に削除できる学習環境として設計しています。

### 主な取り組み

- TerraformによるAWSインフラのコード管理・モジュール化
- Terraform StateのS3管理とロック機能
- GitHub Actionsを利用したTerraformのCI/CD
- AWS IAM OIDCによるGitHub ActionsとAWSの認証連携
- Dockerを利用したFastAPIアプリケーションのコンテナ化
- Amazon ECRへのコンテナイメージの登録
- Amazon ECS Fargateへのアプリケーションデプロイ
- Checkov、Trivy、Hadolint、Gitleaksによるセキュリティチェック
- Pytestによるアプリケーションのテスト
- デプロイ・削除の手順とコストを考慮したリソース管理

---

## 2. プロジェクトの目的

本プロジェクトでは、以下の4つを主な目標としています。

### 2.1 Infrastructure as Code

Terraformを利用してAWSリソースをコードで管理し、再現性のあるインフラ構築を実現します。

また、Terraform Moduleを利用してNetworkとECSの構成を分離し、今後の機能追加や構成変更に対応しやすい設計を目指しています。

### 2.2 CI/CDの構築

GitHub Actionsを利用し、コードの変更に応じて必要なチェックを自動実行する仕組みを構築します。

Terraformのフォーマット・検証・Planだけでなく、DockerイメージのセキュリティチェックやアプリケーションのテストもCIに組み込みます。

また、AWSへの認証にはOIDCを利用し、長期的なアクセスキーをGitHubに保存しない構成にしています。

### 2.3 セキュリティを考慮したインフラ設計

インフラやコンテナに対するセキュリティチェックをCIに組み込み、設定ミスや既知の脆弱性を早い段階で検出できるようにします。

IAM権限やネットワークアクセスについても、必要な範囲に制限することを意識しています。

### 2.4 コストを考慮したAWSリソース管理

個人学習環境であるため、AWSリソースを常時稼働させる必要はありません。

必要なタイミングでTerraform Applyを実行し、検証終了後はTerraform Destroyで対象リソースを削除する運用を採用しています。

一方、ECRやTerraform Stateなど、毎回作り直す必要性が低いリソースはBootstrap側で管理し、通常のインフラ削除から分離しています。

---

## 3. AWSアーキテクチャ

### 3.1 構成図

```mermaid
flowchart TB
    GH["GitHub Repository"]

    subgraph GHA["GitHub Actions"]
        CI["CI<br/>Terraform Check / Checkov<br/>Trivy / Hadolint<br/>Gitleaks / Pytest"]
        CD["CD<br/>Docker Build & Push"]
        APPLY["Terraform Apply<br/>ECS Deployment"]
        DESTROY["Terraform Destroy"]
    end

    subgraph AWS["AWS ap-northeast-1（Tokyo）"]
        OIDC["IAM OIDC Provider"]
        IAM["IAM Roles<br/>Plan / Apply / Destroy / ECR Push"]

        ECR["Amazon ECR<br/>Container Image Repository"]

        subgraph VPC["VPC 10.0.0.0/16"]
            IGW["Internet Gateway"]

            subgraph PUBLIC["Public Subnet 10.0.1.0/24"]
                ECS["Amazon ECS Fargate<br/>Cluster / Service / Task"]
                SG["Security Group<br/>TCP 8000 Inbound<br/>Default: No Inbound Rules"]
            end

            subgraph PRIVATE["Private Subnet 10.0.2.0/24"]
                UNUSED["Created for future use<br/>Not currently used by ECS"]
            end
        end

        CW["Amazon CloudWatch Logs<br/>Retention: 7 days"]
        S3["Amazon S3<br/>Terraform Remote State"]
    end

    GH --> CI
    CI --> CD
    GH --> OIDC
    OIDC --> IAM
    CD --> IAM
    IAM --> ECR
    ECR --> ECS
    APPLY --> IAM
    IAM --> ECS
    ECS --> SG
    ECS --> CW
    ECS --> IGW
    APPLY --> S3
    DESTROY --> S3
```

※ 図は構成の概念図です。Private Subnetは作成済みですが、現時点ではECSの配置先として使用していません。また、Terraform State用S3バケットは初期セットアップ時にAWSコンソールから作成しています。

### 3.2 AWSリソース

| サービス | 用途 |
|---|---|
| Amazon VPC | AWSネットワーク環境 |
| Public Subnet | ECS Fargateの配置先 |
| Private Subnet | 将来的な拡張を想定して作成 |
| Internet Gateway | Public Subnetからのインターネット接続 |
| Route Table | Public Subnetのルーティング |
| Security Group | ECSへのネットワークアクセス制御 |
| Amazon ECS Fargate | コンテナアプリケーションの実行 |
| Amazon ECR | Dockerイメージの保存 |
| AWS IAM | AWSリソースへのアクセス権限管理 |
| IAM OIDC Provider | GitHub Actionsとの認証連携 |
| Amazon CloudWatch Logs | ECSコンテナログの保存 |
| Amazon S3 | Terraform Remote Stateの保存 |

### 3.3 ネットワーク設計

VPCには以下のCIDRを設定しています。

| リソース | CIDR |
|---|---|
| VPC | `10.0.0.0/16` |
| Public Subnet | `10.0.1.0/24` |
| Private Subnet | `10.0.2.0/24` |

Public SubnetにはInternet Gatewayへのデフォルトルートを設定したRoute Tableを関連付けています。

ECS FargateはPublic Subnetに配置し、Public IPを割り当てる構成です。現時点ではNAT Gatewayを使用していません。

Private Subnetも作成していますが、Route Tableの関連付けやECSの配置はまだ行っておらず、今後の拡張を想定した構成です。

### 3.4 ECSのアクセス制御

ECSのSecurity Groupでは、アプリケーション用ポートとしてTCP 8000を使用しています。

ただし、デフォルトではインバウンドルールを作成しない構成にしています。

Security GroupのインバウンドルールはTerraform Module内でdynamic blockを利用して定義しており、IPアドレスのリストに応じてルールを作成できるようにしています。

現時点では、Terraformから自分のグローバルIPを自動取得して設定する仕組みまでは実装していません。

アプリケーションへのアクセスが必要な場合は、デプロイ後にAWS側でSecurity Groupを変更し、自分のIPアドレスからのアクセスを許可する運用を想定しています。

固定IPをコードに直接記載せず、必要なときだけアクセスを許可することを意識した設計です。

※ AWSコンソールから手動変更したルールはTerraform管理外の変更となるため、次回Apply時の差分や意図しない変更には注意が必要です。

### 3.5 ECS Fargateの設定

| 項目 | 設定 |
|---|---|
| Launch Type | Fargate |
| CPU | 0.25 vCPU（256） |
| Memory | 512 MiB |
| OS | Linux |
| Architecture | X86_64 |
| Container Port | 8000 |
| Desired Count | 1 |
| Public IP | Enabled |
| Container Insights | Disabled |
| CloudWatch Logs Retention | 7 days |

Container Insightsは追加コストを考慮し、現時点では無効にしています。

また、コンテナのHealth CheckとECS Deployment Circuit Breakerを設定しています。

- Health Check：アプリケーションの `/health` エンドポイントを定期的に確認
- Deployment Circuit Breaker：デプロイが失敗した場合にロールバックできるように設定

これにより、Terraform Applyが完了しただけでなく、ECSサービスが安定状態になるまで確認する仕組みを構築しています。

---

## 4. 使用技術

| カテゴリ | 技術 |
|---|---|
| Cloud | AWS |
| IaC | Terraform |
| CI/CD | GitHub Actions |
| Authentication | AWS IAM / OIDC |
| Container | Docker |
| Container Registry | Amazon ECR |
| Container Platform | Amazon ECS Fargate |
| Application | Python 3.12 / FastAPI |
| Package Management | uv |
| Testing | Pytest |
| IaC Security | Checkov |
| Container Security | Trivy |
| Dockerfile Lint | Hadolint |
| Secret Scanning | Gitleaks |
| Version Control | Git / GitHub |

---

## 5. リポジトリ構成

```text
devsecops-project/
│
├── .github/
│   └── workflows/
│       ├── app-pytest.yml
│       ├── docker-handlint.yml
│       ├── docker-trivy.yml
│       ├── ecr-push.yml
│       ├── gitleaks.yml
│       ├── terraform-apply.yml
│       ├── terraform-check.yml
│       ├── terraform-checkov.yml
│       ├── terraform-destroy.yml
│       └── terraform-plan.yml
│
├── app/
│   ├── Dockerfile
│   ├── main.py
│   ├── pyproject.toml
│   ├── uv.lock
│   └── test_main.py
│
├── terraform/
│   ├── bootstrap/
│   │   ├── backend.tf
│   │   ├── ecr.tf
│   │   ├── iam-ecr.tf
│   │   ├── iam-ecs.tf
│   │   ├── oidc.tf
│   │   └── versions.tf
│   │
│   ├── main/
│   │   ├── backend.tf
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   ├── provider.tf
│   │   ├── variables.tf
│   │   └── versions.tf
│   │
│   └── modules/
│       ├── ecs/
│       │   ├── iam.tf
│       │   ├── main.tf
│       │   ├── outputs.tf
│       │   └── variables.tf
│       │
│       └── network/
│           ├── main.tf
│           ├── outputs.tf
│           └── variables.tf
│
├── .gitignore
└── README.md
```

### ディレクトリの役割

**bootstrap/**

通常のTerraform Destroyでは削除したくない、基盤となるリソースを管理します。

- S3 Remote Stateを利用するためのBackend設定
- Amazon ECR Repository
- ECRへのPush用IAM Role
- GitHub Actions用OIDC Provider
- Terraform Plan / Apply / Destroy用IAM Role
- ECS関連IAM権限

**main/**

アプリケーションを実行するためのAWSインフラを管理します。

- VPCやSubnetなどのNetwork構成
- ECS関連リソース
- Terraform Moduleの呼び出し
- Image Tagなどの変数管理

**modules/**

再利用性と保守性を意識して、NetworkとECSの構成を分離しています。

**app/**

FastAPIを利用した学習用のメモ管理アプリケーションと、そのDockerfile、テストコードを管理します。

**.github/workflows/**

Terraformの検証・デプロイ・削除、Dockerのセキュリティチェック、アプリケーションテストなどのGitHub Actions Workflowを管理します。

---

## 6. Terraform設計

### 6.1 BootstrapとMainの分離

Terraformの構成をBootstrapとMainの2つに分離しています。

Bootstrapでは、ECRやIAM、OIDCなど、通常のインフラ削除後も維持したいリソースを管理します。

Mainでは、VPCやECSなど、アプリケーションの実行に必要なリソースを管理します。

この構成により、通常の学習・検証でMain側をDestroyしても、ECR RepositoryやGitHub Actionsとの認証基盤を維持できます。

特にECRを毎回作り直すと、コンテナイメージの再Pushが必要になるため、Bootstrap側で管理する方針にしました。

### 6.2 Terraform Module

NetworkとECSを別々のModuleとして管理しています。

- Network Module：VPC、Subnet、Internet Gateway、Route Table、Default Security Group
- ECS Module：ECS Cluster、Task Definition、Service、Security Group、IAM Execution Role、CloudWatch Logs

Module間ではOutputsとVariablesを利用して必要な値を受け渡しています。

### 6.3 Remote State

Terraform StateはAmazon S3で管理しています。

BootstrapとMainでStateの保存先を分けています。

| 管理対象 | S3 Key |
|---|---|
| Bootstrap | `bootstrap/terraform.tfstate` |
| Main | `main/terraform.tfstate` |

Backendでは以下を設定しています。

- `encrypt = true`
- `use_lockfile = true`

S3バケット自体はTerraformの管理対象に含めず、初期セットアップ時にAWSコンソールから作成しています。

### 6.4 AWSリソースの共通タグ

Terraform AWS Providerの `default_tags` を利用し、共通タグを設定しています。

- Project
- Owner
- Environment

これにより、作成するAWSリソースに共通のタグを付与し、リソース管理をしやすくしています。

---

## 7. CI/CD Pipeline

本プロジェクトでは、GitHub Actionsを利用してCIとCDを構築しています。

### 7.1 CIの全体像

Pull Request作成時に、変更されたファイルに応じて必要なWorkflowを実行します。

| Workflow | 主な役割 | 実行タイミング |
|---|---|---|
| Terraform Check | fmt / validate | Terraform関連ファイルの変更時 |
| Terraform Plan | Terraform Plan | Terraform関連ファイルの変更時 |
| Terraform Checkov | IaCセキュリティチェック | Terraform関連ファイルの変更時 |
| Docker Trivy | コンテナイメージの脆弱性スキャン | App関連ファイルの変更時 |
| Docker Hadolint | Dockerfileの静的チェック | App関連ファイルの変更時 |
| Gitleaks | Secret Scanning | Pull Request時 |
| App Pytest | アプリケーションテスト | App関連ファイルの変更時 |

### 7.2 Path Filter

`dorny/paths-filter` を利用し、変更されたファイルのパスに応じてWorkflowを実行する構成にしています。

例えば、Terraform関連のファイルのみを変更した場合、アプリケーションのテストやDockerfileのチェックを実行する必要はありません。

そのため、以下のように対象パスを分けています。

- `terraform/**`
- `app/**`
- `.github/workflows/**`

不要なWorkflowの実行を減らし、CIの効率化を図っています。

また、Path FilterによってジョブがSkipされるケースとBranch Protection / Rulesetの必須チェックが共存できるように設計しています。

### 7.3 Terraform CI

Terraform関連のPull Requestでは、以下のチェックを実行します。

1. Terraform Format Check
2. Terraform Validate
3. Terraform Plan
4. CheckovによるIaC Security Scan

これにより、構文やフォーマットの問題だけでなく、AWSリソースの設定に関するセキュリティ上の問題も確認します。

### 7.4 Docker CI

Dockerfileやアプリケーション関連の変更時に、以下のチェックを実行します。

**Hadolint**

Dockerfileの記述方法やベストプラクティスに関する静的チェックを行います。

**Trivy**

Dockerイメージをビルドした後、イメージをファイルとして保存し、Trivyでスキャンします。

現在のWorkflowでは、以下の条件で検出する構成です。

- Severity：HIGH / CRITICAL
- `--ignore-unfixed`：修正版が提供されていない脆弱性を対象外にする
- `--exit-code 1`：対象となる脆弱性が検出された場合にWorkflowを失敗させる

Trivyのスキャン対象は、ビルドしたコンテナイメージです。

### 7.5 Gitleaks

Gitleaksを利用して、Gitリポジトリ内のSecret情報をスキャンします。

GitHub Actionsでは `fetch-depth: 0` を指定し、最新のコミットだけでなくGitの履歴も対象にしています。

また、テスト用の認証情報を意図的に用意し、Gitleaksが検出できることも確認しました。

### 7.6 Pytest

FastAPIアプリケーションのテストにPytestを利用しています。

アプリケーションの変更時に自動でテストを実行し、APIの基本的な動作を確認します。

### 7.7 Branch Protection / Rulesets

Mainブランチへの直接Pushを防ぎ、Pull Requestを通じた変更を基本としています。

また、CIの必須チェックを設定し、必要なWorkflowが成功しない場合はMainへのマージを制限しています。

GitHub Actionsの外部Actionについても、バージョンタグだけでなくCommit SHAを指定することで、参照するActionを固定しています。

---

## 8. AWSとの認証連携（OIDC）

GitHub ActionsからAWSリソースを操作する際には、AWS IAM OIDCを利用しています。

長期的なAWS Access Key / Secret Access KeyをGitHub Secretsに保存する方式ではなく、GitHub Actionsが発行するOIDC Tokenを利用してIAM Roleを引き受ける構成です。

### 8.1 IAM Roleの分離

用途に応じてIAM Roleを分離しています。

| IAM Role | 用途 |
|---|---|
| Plan Role | Terraform Plan |
| Apply Role | Terraform Apply |
| Destroy Role | Terraform Destroy |
| ECR Push Role | Amazon ECRへのイメージPush |

### 8.2 Trust Policyの制限

IAM RoleのTrust Policyでは、GitHub RepositoryやBranchなどの条件を設定しています。

例えば、ApplyやDestroyなどの重要な操作についてはMainブランチからの認証に制限しています。

PlanについてはPull Requestからの実行を想定したTrust Policyにしています。

これにより、任意のリポジトリやブランチからAWSのIAM Roleを引き受けられないようにしています。

### 8.3 IAM Policy

各Workflowの役割に応じてIAM Policyを分離し、必要な操作権限を付与しています。

ECR Push Roleでは、対象となるECR RepositoryへのイメージPushに必要なアクションを中心に設定しています。

また、Terraform Apply / Destroyで必要となるECS関連のIAM Role操作については、対象となるRole名のパターンや、アタッチ可能なAWS管理ポリシーを条件で制限しています。

一方、Apply / Destroy用のAWSサービス操作権限には、東京リージョンを条件としたサービス単位のワイルドカード権限も含まれています。

そのため、IAMの信頼条件による制限と、AWS APIの操作権限の範囲は分けて管理・評価する必要があります。

なお、`ecr:GetAuthorizationToken` はAPI仕様上Resourceを `*` とする必要があるため、そのように設定しています。

---

## 9. CD：ECR PushからECS Deployまで

アプリケーションの変更をMainにマージした後、Amazon ECRへのイメージPushを実行します。

### 9.1 デプロイフロー

1. `app/` 配下のファイルを変更
2. Feature Branchを作成
3. Pull Requestを作成
4. CIによる各種チェックを実行
5. すべての必須チェックが成功した後、Mainへマージ
6. GitHub ActionsがDockerイメージをビルド
7. OIDCでECR Push用IAM Roleを引き受ける
8. Amazon ECRへイメージをPush
9. 必要に応じてTerraform Applyを実行
10. ECSサービスが安定状態になるまで確認

### 9.2 Docker Image Tag

DockerイメージのTagには、GitHubのCommit SHAを利用しています。

これにより、ECRに保存されたイメージがどのコミットから作成されたものかを追跡できます。

また、Apply時には40桁のCommit SHA形式であることを確認し、想定外のTagが指定されないようにしています。

ECR Repositoryでは以下を設定しています。

- Image Tag Mutability：IMMUTABLE
- Image Scan on Push：Enabled
- Encryption：AES256
- Lifecycle Policy：最新10イメージを保持

### 9.3 Terraform Applyの実行

Terraform Applyは、手動実行と他のWorkflowからの呼び出しの両方に対応しています。

`workflow_dispatch` による手動実行では、ECRに保存されているイメージのCommit SHAを入力します。

また、`workflow_call` を定義することで、ECR Push WorkflowからTerraform Apply Workflowを再利用できるようにしています。

GitHub Repository Variableの `AUTO_APPLY` を利用し、自動デプロイを制御しています。

- `true`：ECR Push後にECSへのDeployまで自動実行
- `false`：ECR Pushのみ実行し、Deployは手動

現在は不要なAWS利用料金を避けるため、`AUTO_APPLY=false` に設定しています。

### 9.4 ECS Deploymentの確認

Terraform Applyが完了した後、Terraform OutputからECS Cluster名とService名を取得します。

その後、以下のAWS CLIコマンドでECSサービスが安定状態になるまで待機します。

```bash
aws ecs wait services-stable \
  --cluster "$CLUSTER" \
  --services "$SERVICE"
```

デプロイに失敗した場合は、ECSのDeployment Statusを取得し、失敗原因を確認できるようにしています。

Terraform Applyが成功したかどうかだけでなく、実際にECSサービスが起動・安定しているかまで確認することを意識しています。

---

## 10. アプリケーション概要

本プロジェクトでは、インフラ基盤のデプロイと検証に利用するサンプルアプリケーションとして、PythonとFastAPIによるメモ管理APIを作成しています。

### 10.1 使用技術

- Python 3.12
- FastAPI
- uv
- Docker
- Pytest

### 10.2 API Endpoint

| Method | Endpoint | 機能 |
|---|---|---|
| GET | `/health` | ヘルスチェック |
| POST | `/memos` | メモの作成 |
| GET | `/memos` | メモ一覧の取得 |
| DELETE | `/memos/{memo_id}` | メモの削除 |

### 10.3 Dockerfileのセキュリティ対策

Dockerfileでは、以下の点を意識しています。

- PythonのベースイメージをDigestで固定
- uvによる依存関係の管理
- 不要な依存関係を含めないビルド
- 非Rootユーザーでのコンテナ実行
- 既知の脆弱性に対する修正版パッケージの適用
- HadolintとTrivyによる検証

また、ECS Task Definitionでは `readonlyRootFilesystem = true` を設定し、コンテナのRoot Filesystemを読み取り専用にしています。

### 10.4 現在のアプリケーションの制限

現在のアプリケーションは学習用のシンプルな構成です。

メモの保存先はメモリ上であり、データベースなどの永続化ストレージは使用していません。

そのため、コンテナが再起動すると保存したメモは失われます。

また、認証・認可や本番サービス向けの機能はまだ実装していません。

今後のPythonやバックエンド開発の学習に利用することを想定しています。

---

## 11. デプロイとリソース管理

本プロジェクトでは、AWSリソースを常時稼働させず、必要なときだけデプロイする運用を採用しています。

### 11.1 デプロイ

- Bootstrap側のリソースは基本的に維持
- Main側のTerraform ApplyでVPCやECSなどを構築
- ECRに保存されたイメージを利用してECSを起動
- ECSサービスが安定状態になることを確認
- 必要に応じてアプリケーションの動作確認

### 11.2 Destroy

検証終了後はTerraform Destroy Workflowを手動実行し、Main側で管理しているAWSリソースを削除します。

これにより、ECS Fargateなどの稼働時間に応じて発生する料金を抑えています。

Bootstrap側で管理するECRやIAM、OIDCなどは通常のMain側Destroyでは削除されません。

---

## 12. コスト管理

個人学習環境であることを考慮し、AWS利用料金を抑える設計を意識しています。

主な取り組みは以下の通りです。

| 項目 | 対応 |
|---|---|
| ECS Fargate | 0.25 vCPU / 512 MiBの小規模構成 |
| ECS Desired Count | 1 |
| Container Insights | 無効化 |
| CloudWatch Logs | 保存期間を7日間に設定 |
| VPC Flow Logs | 現時点では未導入 |
| NAT Gateway | 未使用 |
| ECR | Bootstrapで管理し、通常のDestroy対象から分離 |
| ECR Lifecycle Policy | 最新10イメージを保持 |
| ECS稼働時間 | 必要なときだけApplyし、検証後にDestroy |
| 自動デプロイ | AUTO_APPLYをfalseに設定 |

特にECS Fargateは起動している時間に応じて料金が発生するため、常時稼働させない運用にしています。

また、セキュリティ機能についても、すべてを有効にするのではなく、学習段階での必要性と追加コストを考慮して導入を判断しています。

---

## 13. 課題と解決したこと（Challenges & Lessons Learned）

本プロジェクトでは、構築だけでなく、実際に発生したエラーや問題の原因を調査し、改善することも重視しました。

### 13.1 Terraform State Lockの問題

Terraform Apply / Destroyの実行中に処理を強制終了したことで、State Lockが残り、その後のTerraform操作が実行できなくなりました。

原因を調査した結果、TerraformのState Lockが解除されていないことを確認しました。

Lock IDを確認したうえで `terraform force-unlock` を実行し、ロックを解除しました。

**学んだこと**

- Terraform実行中の強制終了には注意が必要
- State Lockは複数のTerraform操作が同時に実行されることを防ぐ重要な仕組み
- `force-unlock` は原因を確認してから使用する必要がある
- Terraformの実行状況とAWS側のリソース状態を照合することが重要

### 13.2 ECSのイメージTag指定ミス

Terraform Apply後にECSサービスが正常に起動しない問題が発生しました。

原因を調査した結果、Terraformに指定していたDocker Image Tagが正しくないことを確認しました。

Image Tagを修正し、再度Applyを実行することで解決しました。

その後、Apply時にCommit SHAを必須入力とし、40桁のSHA形式であることを事前に検証する仕組みを追加しました。

**学んだこと**

- ECRに存在するイメージとECS Task Definitionの参照先を確認する必要がある
- Terraform Applyの成功とアプリケーションの起動成功は同じではない
- デプロイ後のECSサービスの状態確認が重要

### 13.3 GitHub ActionsのPath Filterと必須チェック

Workflowの数が増えるにつれて、関係のない変更でも複数のWorkflowが実行される問題がありました。

そこで `dorny/paths-filter` を利用し、変更されたファイルに応じて必要なWorkflowだけを実行する構成に変更しました。

また、Path FilterによってジョブがSkipされた場合とGitHubの必須チェックが共存できるように調整しました。

**学んだこと**

- CI/CDでは実行するチェックの内容だけでなく、実行条件も重要
- 不要なWorkflowの実行を減らすことでCIの効率化につながる
- GitHub Rulesetsの必須チェックとWorkflowのSkip条件を考慮した設計が必要

### 13.4 Gitleaksによる過去のテストデータの検出

GitleaksをGitHub Actionsに導入した際、Mainにマージしていないテスト用ブランチに存在していたダミーの認証情報が検出されました。

`fetch-depth: 0` によってGitの履歴を取得していたため、現在のMainに存在しないファイルも検査対象となっていました。

Gitのログやブランチ履歴を調査し、対象のテスト用ブランチを特定しました。

必要な変更を別ブランチに復元したうえで、不要なブランチを削除し、再度Gitleaksを実行して問題が解消したことを確認しました。

**学んだこと**

- Secret Scanningでは現在のファイルだけでなくGitの履歴も重要
- ファイルが削除されていても、過去のコミットに情報が残る可能性がある
- Gitのログやブランチ情報を利用した原因調査が重要

### 13.5 CheckovによるIaC Security Scan

CheckovをTerraformに導入した際、初回の検査で複数のFailed Checkが検出されました。

検出された内容を確認し、Security Groupの設定やコンテナのRoot Filesystemなど、修正可能な項目についてはコードを修正しました。

一方、KMSやVPC Flow Logsなど、学習環境では追加コストが発生するものや、現在のネットワーク設計上すぐには導入しないものについては、内容を確認したうえでCheckovのSkip設定を利用しました。

**学んだこと**

- IaC Security ScanはTerraformコードを実行せずに設定を検査できる
- 検出された項目をすべて機械的に無視するのではなく、内容を確認して判断する必要がある
- セキュリティ要件とコスト・アーキテクチャのバランスを考慮することが重要

### 13.6 Trivyによるコンテナ脆弱性の修正

TrivyでDockerイメージをスキャンした際、HIGHレベルの脆弱性が複数検出されました。

修正版が提供されているパッケージを確認し、Dockerfile内で対象パッケージをアップグレードすることで対応しました。

その後、再ビルドと再スキャンを実行し、修正可能な対象脆弱性が検出されないことを確認しました。

また、Trivyの実行時にはDocker Socketを直接マウントするのではなく、Dockerイメージをファイルとして保存し、読み取り専用で渡す方法を採用しました。

**学んだこと**

- コンテナイメージに含まれるOSパッケージの脆弱性も確認する必要がある
- ベースイメージを固定していても、含まれるパッケージの脆弱性には注意が必要
- スキャンツールに不要な権限を与えないこともセキュリティ上重要

### 13.7 ECS Health CheckとDeployment Circuit Breaker

Terraform Applyが成功しても、ECSサービスやアプリケーションが正常に起動しているとは限らないことを確認しました。

そこで、Task DefinitionにHealth Checkを追加し、アプリケーションの `/health` エンドポイントを確認するようにしました。

さらに、ECS ServiceにDeployment Circuit Breakerを設定し、デプロイが失敗した場合にロールバックできるようにしました。

GitHub Actions側にもECSサービスの安定状態を待つ処理を追加しました。

**学んだこと**

- インフラの作成とアプリケーションの正常稼働は分けて確認する必要がある
- Health Checkはアプリケーションの状態を判断するうえで重要
- デプロイ後の状態確認までCI/CDに組み込むことで、より実用的なデプロイフローになる

---

## 14. 今後の改善・拡張予定

現在のプロジェクトは、AWSインフラ基盤とCI/CDの基本的な構成を確立した段階です。

今後は以下の内容を追加・検証していく予定です。

### 14.1 Terraform / AWS Infrastructure

- My IPを変数などで安全に管理する仕組みの追加
- Network構成の拡張
- Private Subnetを利用した構成の検証
- 開発環境と本番環境を分離したTerraform構成
- Lambdaを利用したAWSインフラの自動化
- ECS FargateだけでなくECS on EC2の検証

### 14.2 CI/CD / DevSecOps

- セキュリティチェックの追加・改善
- CI/CDの実行フローのさらなる自動化
- デプロイ後の検証処理の拡張
- IAM Policyのさらなる最小権限化
- 監視・ログ管理の拡張

### 14.3 Application / Backend

- Pythonの学習とAPIの機能拡張
- データベースを利用したデータ永続化
- バックエンドの認証・認可
- アプリケーションとAWSインフラの連携強化

---

## 15. まとめ

本プロジェクトでは、AWS上にアプリケーションを実行するためのインフラ基盤を構築し、TerraformによるIaC、GitHub ActionsによるCI/CD、セキュリティチェック、ECS Fargateへのデプロイまでを実装しました。

特に、AWSリソースを構築するだけでなく、以下の点を意識して設計・実装しています。

- Terraformによる再現性のあるインフラ管理
- BootstrapとMainの分離によるリソース管理
- OIDCを利用したGitHub ActionsとAWSの認証連携
- IAM Roleの用途別分離とTrust Policyの制限
- CI/CDへのセキュリティチェックの組み込み
- Dockerイメージの脆弱性管理
- ECSデプロイ後のHealth Checkと安定状態の確認
- AWS利用料金を考慮したリソース管理

今後は、この基盤を利用してPythonによるバックエンド開発やAWS Lambdaを利用したインフラ自動化などに取り組み、DevSecOpsに関する知識と実践経験をさらに深めていく予定です。