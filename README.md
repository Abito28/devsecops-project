# AWS DevSecOps Infrastructure & CI/CD Project

## 1. プロジェクト概要

AWSを用いたインフラ基盤の構築方法を学習するための個人開発プロジェクトです。

DevSecOpsを意識し、TerraformによるInfrastructure as Code（IaC）、GitHub ActionsによるCI/CD、各種セキュリティツールを組み合わせ、インフラの構築から検証、デプロイ、削除までを実装しました。

学習・検証環境として、再現性・セキュリティ・保守性・コスト効率を意識して設計しています。

なお、コンテナ化するアプリケーションには、検証用のテンプレートを利用してPython / FastAPIによる簡易的なAPIを実装しています。アプリケーション開発自体ではなく、AWSインフラやCI/CDの検証を主な目的としています。

## 2. アーキテクチャ

主なAWSリソース：

- Amazon VPC（Public Subnet / Private Subnet）
- Amazon ECS Fargate
- Amazon ECR
- AWS IAM / OIDC
- Amazon S3（Terraform Remote State）
- Amazon CloudWatch Logs

※ ECS FargateはPublic Subnetに配置しています。Private Subnetは作成済みですが、現時点ではECSの配置には使用していません。

## 3. 構成図（現時点の構成）

![AWS Architecture](./images/architecture.png)

※ 現在実装しているAWSインフラおよびCI/CDの構成を示しています。

## 4. 主な実装内容・設計上の工夫

### Infrastructure as Code（IaC）

- Terraform Moduleを利用し、NetworkとECSの構成を分離
- BootstrapとMainを分け、基盤リソースとアプリケーション実行環境を独立して管理
- S3 Remote StateとState LockによるTerraform Stateの管理
- AWSリソースへの共通タグ設定

### CI/CD・AWS認証

- GitHub ActionsによるTerraformのFormat / Validate / Plan / Apply / Destroy
- Path Filterによる変更ファイルに応じたWorkflowの実行制御
- AWS IAM OIDCによるGitHub Actionsとの認証連携
- Plan / Apply / Destroy / ECR PushでIAM Roleを分離
- Trust PolicyにRepositoryやBranchの条件を設定
- DockerイメージをECRにPushし、Commit SHAを利用してバージョン管理

### セキュリティ対策

- CheckovによるTerraformコードのセキュリティ検証
- Trivyによるコンテナイメージの脆弱性スキャン
- HadolintによるDockerfileの静的チェック
- GitleaksによるSecret情報の検出
- Dockerコンテナの非Root実行とRoot Filesystemの読み取り専用化
- ECS Security Groupによるネットワークアクセス制御

### デプロイ・運用・コスト管理

- ECS Fargateへのコンテナアプリケーションのデプロイ
- ECS Health CheckとDeployment Circuit Breakerの設定
- デプロイ後のECS Service安定状態の確認
- Terraform Apply / DestroyによるAWSリソースの管理
- Bootstrapリソースを維持しながら、Main側の環境を必要に応じて削除
- Fargateの常時稼働を避け、CloudWatch Logsの保存期間なども調整

## 5. 課題解決・改善したこと

開発中に発生した問題について、原因調査から修正・再検証まで実施しました。

- **Terraform State Lock**：強制終了によって残ったState Lockを調査し、適切に解除
- **ECS Deployment**：イメージTagの指定ミスを修正し、Commit SHAの入力検証とデプロイ後の状態確認を追加
- **GitHub Actions**：Path FilterとBranch Protectionの組み合わせを調整
- **Gitleaks**：Gitの過去の履歴に残っていたテスト用認証情報を調査・解消
- **Checkov / Trivy**：検出された設定上の問題や脆弱性を確認し、コード・パッケージを修正して再検証

## 6. 今後の改善・拡張予定

- Private Subnetを活用したネットワーク構成への拡張
- 開発環境・ステージング環境・本番環境を想定したTerraform構成の分離
- 本番環境への適用を見据えたセキュリティ・可用性・運用設計の改善
- AWS Lambda / boto3を利用したインフラ自動化
- CloudWatchなどを活用した監視・ログ管理の強化
- IAM Policyのさらなる最小権限化

---

本プロジェクトを通じて、AWSインフラの構築だけでなく、IaC・CI/CD・セキュリティ検証・デプロイ後の状態確認まで、一連のDevSecOpsの基本的な仕組みを実装しました。
