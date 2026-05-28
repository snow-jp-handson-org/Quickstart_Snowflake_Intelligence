-- =============================================================================
-- 概要: Snowflake Intelligence 環境セットアップスクリプト
-- 目的: Snowflake Intelligence を利用するために必要なデータベース、
--       ウェアハウス、テーブル、セマンティックビュー、ストアドプロシージャ等を
--       一括で構築する
-- =============================================================================
--
-- 作成されるオブジェクト一覧:
--
-- Warehouses:
--   - WH_SI_JP
--
-- Databases:
--   - DB_SI_JP
--
-- Schemas:
--   - DB_SI_JP.RETAIL
--   - DB_SI_JP.SEMANTICS
--   - DB_SI_JP.AGENTS
--
-- File Format:
--   - swt_csvformat
--
-- Stages:
--   - swt_marketing_data_stage
--   - swt_products_data_stage
--   - swt_sales_data_stage
--   - swt_social_media_data_stage
--   - swt_support_data_stage
--
-- Semantic Views:
--   - DB_SI_JP.SEMANTICS.Sales_And_Marketing_Data
--
-- Tables:
--   - marketing_campaign_metrics
--   - products
--   - sales
--   - social_media
--   - support_cases
--
-- Notification Integration:
--   - email_integration
--
-- Stored Procedure:
--   - send_email
-- =============================================================================


-- *****************************************************************************
-- セクション1: ウェアハウスの作成と設定
-- *****************************************************************************

-- 最上位権限ロールへの切り替え
USE ROLE accountadmin;

-- ラージサイズのウェアハウス作成
CREATE WAREHOUSE IF NOT EXISTS WH_SI_JP WAREHOUSE_SIZE = 'large';

-- デフォルトウェアハウスの設定
ALTER USER SET default_warehouse = WH_SI_JP;


-- *****************************************************************************
-- セクション2: データベース・スキーマの作成
-- *****************************************************************************

-- メインデータベースの作成
CREATE OR REPLACE DATABASE DB_SI_JP;

-- データベースの使用宣言
USE DATABASE DB_SI_JP;

-- 小売データ用スキーマの作成
CREATE OR REPLACE SCHEMA RETAIL;

-- セマンティックビュー格納用スキーマの作成
CREATE OR REPLACE SCHEMA semantics;

-- エージェント用スキーマの作成(既存時はスキップ)
CREATE SCHEMA IF NOT EXISTS DB_SI_JP.agents;


-- *****************************************************************************
-- セクション3: ファイルフォーマットの定義
-- *****************************************************************************

-- 作業対象の明示的な指定
USE DATABASE DB_SI_JP;
USE SCHEMA RETAIL;
USE WAREHOUSE WH_SI_JP;


-- CSV読み込み用フォーマットの定義(ヘッダー行スキップ、ダブルクォート囲み対応)
CREATE OR REPLACE file format swt_csvformat  
  skip_header = 1  
  field_optionally_enclosed_by = '"'  
  type = 'csv'
;  


-- *****************************************************************************
-- セクション4: テーブル作成とデータロード
-- *****************************************************************************

-- ---------------------------------------------------------------------------
-- 4-1. マーケティングキャンペーン指標テーブル
-- ---------------------------------------------------------------------------

-- S3上のマーケティングデータを参照する外部ステージの作成
CREATE OR REPLACE stage swt_marketing_data_stage  
  file_format = swt_csvformat  
  url = 's3://sfquickstarts/sfguide_getting_started_with_snowflake_intelligence_ja/marketing/';  

-- マーケティングキャンペーン指標テーブルの作成
CREATE OR REPLACE table marketing_campaign_metrics (
  date date,                        -- 日付
  category varchar(16777216),       -- 商品カテゴリ
  campaign_name varchar(16777216),  -- キャンペーン名
  impressions number(38,0),         -- インプレッション数
  clicks number(38,0)               -- クリック数
);

-- ステージからテーブルへのデータロード
COPY INTO marketing_campaign_metrics  
  FROM @swt_marketing_data_stage;

-- ---------------------------------------------------------------------------
-- 4-2. 商品マスタテーブル
-- ---------------------------------------------------------------------------

-- S3上の商品データを参照する外部ステージの作成
CREATE OR REPLACE stage swt_products_data_stage  
  file_format = swt_csvformat  
  url = 's3://sfquickstarts/sfguide_getting_started_with_snowflake_intelligence_ja/product/';  

-- 商品マスタテーブルの作成
CREATE OR REPLACE table products (
  product_id number(38,0),          -- 商品ID
  product_name varchar(16777216),   -- 商品名
  category varchar(16777216)        -- カテゴリ
);

-- ステージからテーブルへのデータロード
COPY INTO products  
  from @swt_products_data_stage;

-- ---------------------------------------------------------------------------
-- 4-3. 売上テーブル
-- ---------------------------------------------------------------------------

-- S3上の売上データを参照する外部ステージの作成
CREATE OR REPLACE stage swt_sales_data_stage  
  file_format = swt_csvformat  
  url = 's3://sfquickstarts/sfguide_getting_started_with_snowflake_intelligence_ja/sales/';  

-- 売上テーブルの作成
CREATE OR REPLACE table sales (
  date date,                    -- 売上日
  region varchar(16777216),     -- 地域
  product_id number(38,0),      -- 商品ID
  units_sold number(38,0),      -- 販売数量
  sales_amount number(38,2)     -- 売上金額
);

-- ステージからテーブルへのデータロード
COPY INTO sales  
  FROM @swt_sales_data_stage;

-- ---------------------------------------------------------------------------
-- 4-4. ソーシャルメディアテーブル
-- ---------------------------------------------------------------------------

-- S3上のソーシャルメディアデータを参照する外部ステージの作成
CREATE OR REPLACE stage swt_social_media_data_stage  
  file_format = swt_csvformat  
  url = 's3://sfquickstarts/sfguide_getting_started_with_snowflake_intelligence_ja/social_media/';  

-- ソーシャルメディアテーブルの作成
CREATE OR REPLACE table social_media (
  date date,                        -- 日付
  category varchar(16777216),       -- カテゴリ
  platform varchar(16777216),       -- プラットフォーム名
  influencer varchar(16777216),     -- インフルエンサー名
  mentions number(38,0)             -- メンション数
);

-- ステージからテーブルへのデータロード
COPY INTO social_media  
  FROM @swt_social_media_data_stage;

-- ---------------------------------------------------------------------------
-- 4-5. サポートケーステーブル
-- ---------------------------------------------------------------------------

-- S3上のサポートデータを参照する外部ステージの作成
CREATE OR REPLACE stage swt_support_data_stage  
  file_format = swt_csvformat  
  url = 's3://sfquickstarts/sfguide_getting_started_with_snowflake_intelligence_ja/support/';  

-- サポートケーステーブルの作成
CREATE OR REPLACE table support_cases (
  id varchar(16777216),             -- ケースID
  title varchar(16777216),          -- タイトル
  product varchar(16777216),        -- 対象商品
  transcript varchar(16777216),     -- やり取りの記録
  date date                         -- 受付日
);

-- ステージからテーブルへのデータロード
COPY INTO support_cases  
  FROM @swt_support_data_stage
;


-- *****************************************************************************
-- セクション5: セマンティックビューの作成
-- *****************************************************************************

-- 別ファイルに退避


-- *****************************************************************************
-- セクション6: メール通知機能の構築
-- *****************************************************************************

-- メール送信用の通知インテグレーション作成
CREATE OR REPLACE notification integration email_integration
  type=email
  enabled=true
  default_subject = 'snowflake intelligence'
;

-- メール送信用ストアドプロシージャの作成(Python実装)
CREATE OR REPLACE PROCEDURE send_email(
    recipient_email varchar,    -- 送信先メールアドレス
    subject varchar,            -- 件名
    body varchar                -- 本文(HTML形式対応)
)
returns varchar
language python
runtime_version = '3.12'
packages = ('snowflake-snowpark-python')
handler = 'send_email'
as
$$
def send_email(session, recipient_email, subject, body):
    try:
        # シングルクォートのエスケープ処理
        escaped_body = body.replace("'", "''")
        
        # システムメール送信プロシージャの呼び出し
        session.sql(f"""
            CALL SYSTEM$SEND_EMAIL(
                'email_integration',
                '{recipient_email}',
                '{subject}',
                '{escaped_body}',
                'text/html'
            )
        """).collect()
        
        return "Email sent successfully"
    except Exception as e:
        return f"Error sending email: {str(e)}"
$$;


-- *****************************************************************************
-- セクション7: クロスリージョン設定と完了確認
-- *****************************************************************************

-- Cortex AI機能のクロスリージョン利用を有効化(AWS JP リージョン指定)
ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';

-- セットアップ完了メッセージの表示
SELECT 'Congratulations! Snowflake Intelligence セットアップは無事完了しました！' as status;


-- =============================================================================
-- ポイント:
--   - ACCOUNTADMIN でウェアハウス・データベースを作成
--   - データはS3バケットから外部ステージ経由で COPY INTO でロード
--   - セマンティックビューでテーブル間の関係・メトリクス・検証済みクエリを定義
--   - メール送信はPythonストアドプロシージャで SYSTEM$SEND_EMAIL をラップ
--
-- 補足情報:
--   - CORTEX_ENABLED_CROSS_REGION の設定にはACCOUNTADMIN相当の権限が必要
--   - ウェアハウスサイズ 'large' は初期ロード用。運用時は適宜縮小を推奨
--   - DB_SI_JP.agents スキーマは Snowflake Intelligence の
--     エージェント機能で使用
--   - セマンティックビューの AI_VERIFIED_QUERIES は Cortex Analyst の
--     回答精度向上に活用
--   - 本スクリプトは冪等性を考慮し CREATE OR REPLACE を多用
-- =============================================================================
