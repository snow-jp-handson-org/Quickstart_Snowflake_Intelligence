-- ============================================================
-- 概要: Cortex Search Service の作成
-- 目的: サポートケーステーブルのトランスクリプトを
--       自然言語検索の対象として登録。
--       Snowflake Intelligence や Cortex Agent から
--       キーワード・意味検索で呼び出し可能にするための設定。
-- ============================================================

USE ROLE ACCOUNTADMIN;    -- 管理者ロールの使用
USE DATABASE DB_SI_JP;    -- 対象データベースの指定
USE SCHEMA RETAIL;        -- 対象スキーマの指定

-- Cortex Search Service の作成（既存の場合は上書き）
CREATE OR REPLACE CORTEX SEARCH SERVICE DB_SI_JP.RETAIL.SUPPORT_CASES_BY_SQL
    ON transcript                -- 自然言語検索対象カラムの指定（全文ベクトル化される）
    ATTRIBUTES title, product    -- フィルタリング用属性カラムの指定（絞り込み条件として利用可能）
    WAREHOUSE = WH_SI_JP         -- インデックス構築に使用するウェアハウスの指定
    TARGET_LAG = '1 hour'        -- インデックス更新の最大遅延時間の設定
AS (
    -- 検索インデックスに含めるカラムの選択
    SELECT
      id           -- レコードの一意識別子
      , title      -- サポートケースのタイトル
      , product    -- 対象製品名
      , transcript -- 対応履歴の本文（ON 句で指定した検索対象カラム）
      , date       -- 発生日付
    FROM
      DB_SI_JP.RETAIL.SUPPORT_CASES    -- 元データテーブルの指定
);

-- ============================================================
-- ポイント
--   ON 句      : ベクトル化されて意味検索の対象となるカラムの指定。
--               テキスト型カラムを 1 つ指定する。
--   ATTRIBUTES : ON 句とは別に、結果の絞り込みや返却に使う
--               メタデータカラムの指定。複数指定可能。
--   TARGET_LAG : ソーステーブルの変更がインデックスに反映される
--               までの最大遅延時間の設定。
--               短いほどリアルタイム性が高まるが、ウェアハウスの
--               稼働コストが増加する点に注意。
--
-- 補足
--   Snowflake Intelligence や Cortex Agent でこの Service を
--   使用する場合は、エージェント設定画面で Service 名
--   (DB_SI_JP.RETAIL.SUPPORT_CASES_BY_SQL) を登録する必要あり。
--   SELECT 句に含めたカラムのみが検索結果として返却されるため、
--   必要なカラムを漏れなく含めること。
-- ============================================================