-- =============================================================================
-- 目的: マーケティングプロモーション分析用セマンティックビューの作成
-- SV①: SV_SALES_PRODUCTS     - 売上・商品分析
-- SV②: SV_MARKETING_EFFECTIVENESS - マーケティング効果分析
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE DB_SI_JP;
USE SCHEMA SEMANTICS;
USE WAREHOUSE WH_SI_JP;


-- =============================================================================
-- SV①: 売上・商品分析
-- テーブル: SALES + PRODUCTS (PRODUCT_ID で直接FK結合)
-- 用途: 商品別・地域別・カテゴリ別の売上分析
-- =============================================================================
CREATE OR REPLACE SEMANTIC VIEW DB_SI_JP.SEMANTICS.SV_SALES_PRODUCTS
  TABLES (
    SALES AS DB_SI_JP.RETAIL.SALES
      WITH SYNONYMS = ('sales_data', 'transactions', '売上', '販売データ')
      COMMENT = '売上テーブル。日付・地域・商品IDごとの販売数量と売上金額を記録。',

    PRODUCTS AS DB_SI_JP.RETAIL.PRODUCTS
      PRIMARY KEY (PRODUCT_ID)
      WITH SYNONYMS = ('product_master', 'product_catalog', '商品マスタ', '商品一覧')
      COMMENT = '商品マスタテーブル。商品ID・商品名・カテゴリを管理。'
  )

  RELATIONSHIPS (
    SALES_TO_PRODUCT AS
      SALES (PRODUCT_ID) REFERENCES PRODUCTS (PRODUCT_ID)
  )

  FACTS (
    SALES.SALES_AMOUNT
      AS SALES.SALES_AMOUNT
      WITH SYNONYMS = ('revenue', 'sales_value', 'sales_revenue', 'total_revenue', '売上金額', '売上')
      COMMENT = '取引によって生成された売上金額。',

    SALES.UNITS_SOLD
      AS SALES.UNITS_SOLD
      WITH SYNONYMS = ('quantity_sold', 'items_sold', 'sales_volume', 'sales_quantity', '販売数量', '販売数')
      COMMENT = '販売された商品の数量。'
  )

  DIMENSIONS (
    SALES.DATE
      AS SALES.DATE
      WITH SYNONYMS = ('day', 'calendar_date', 'sale_date', 'transaction_date', '日付', '売上日')
      COMMENT = '販売が行われた日付。',

    SALES.REGION
      AS SALES.REGION
      WITH SYNONYMS = ('area', 'territory', 'zone', 'district', 'location', '地域', '地方')
      COMMENT = '販売が行われた地理的地域。',

    SALES.PRODUCT_ID
      AS SALES.PRODUCT_ID
      WITH SYNONYMS = ('item_id', 'product_number', 'sku', '商品ID')
      COMMENT = '販売商品の一意識別子。',

    PRODUCTS.PRODUCT_ID
      AS PRODUCTS.PRODUCT_ID
      WITH SYNONYMS = ('product_key', 'item_id', 'product_number', 'sku', '商品ID')
      COMMENT = 'カタログ内の各商品を一意に識別するための識別子。',

    PRODUCTS.PRODUCT_NAME
      AS PRODUCTS.PRODUCT_NAME
      WITH SYNONYMS = ('item_name', 'product_title', 'product_label', '商品名', '製品名')
      COMMENT = '販売商品の名称。',

    PRODUCTS.CATEGORY
      AS PRODUCTS.CATEGORY
      WITH SYNONYMS = ('product_type', 'product_group', 'product_category', 'product_classification', 'カテゴリ', '商品カテゴリ', '商品分類')
      COMMENT = '販売商品のカテゴリ。フィットネスウェア、カジュアルウェア、アクセサリ、Footwearなど。'
  )

  METRICS (
    SALES.TOTAL_SALES
      AS SUM(SALES.SALES_AMOUNT)
      WITH SYNONYMS = ('total_revenue', 'sum_sales', '売上合計', '総売上')
      COMMENT = '売上金額の合計。',

    SALES.TOTAL_UNITS_SOLD
      AS SUM(SALES.UNITS_SOLD)
      WITH SYNONYMS = ('total_quantity', 'sum_units', '販売数合計', '総販売数')
      COMMENT = '販売数量の合計。'
  )


  COMMENT = '売上・商品分析用セマンティックビュー。商品別・地域別・カテゴリ別の売上分析が可能。'

  AI_VERIFIED_QUERIES (
    category_total_sales AS (
      QUESTION 'カテゴリ別の売上合計を教えてください'
      VERIFIED_AT 1779840000
      ONBOARDING_QUESTION TRUE
      VERIFIED_BY '(STEWARD = SAKURAGI)'
      SQL 'SELECT p.CATEGORY, SUM(s.SALES_AMOUNT) AS TOTAL_SALES
        FROM DB_SI_JP.RETAIL.SALES s
        JOIN DB_SI_JP.RETAIL.PRODUCTS p ON s.PRODUCT_ID = p.PRODUCT_ID
        GROUP BY p.CATEGORY
        ORDER BY TOTAL_SALES DESC'
    ),
    region_monthly_sales AS (
      QUESTION '地域別・月別の売上推移を教えてください'
      VERIFIED_AT 1779840000
      ONBOARDING_QUESTION TRUE
      VERIFIED_BY '(STEWARD = SAKURAGI)'
      SQL 'SELECT DATE_TRUNC(''MONTH'', s.DATE) AS MONTH, s.REGION, SUM(s.SALES_AMOUNT) AS TOTAL_SALES
        FROM DB_SI_JP.RETAIL.SALES s
        GROUP BY 1, 2
        ORDER BY 1, 2'
    ),
    top_products_by_sales AS (
      QUESTION '売上上位10商品を教えてください'
      VERIFIED_AT 1779840000
      ONBOARDING_QUESTION FALSE
      VERIFIED_BY '(STEWARD = SAKURAGI)'
      SQL 'SELECT p.PRODUCT_NAME, p.CATEGORY, SUM(s.SALES_AMOUNT) AS TOTAL_SALES, SUM(s.UNITS_SOLD) AS TOTAL_UNITS_SOLD
        FROM DB_SI_JP.RETAIL.SALES s
        JOIN DB_SI_JP.RETAIL.PRODUCTS p ON s.PRODUCT_ID = p.PRODUCT_ID
        GROUP BY p.PRODUCT_NAME, p.CATEGORY
        ORDER BY TOTAL_SALES DESC
        LIMIT 10'
    )
  )
;


-- =============================================================================
-- SV②: マーケティング効果分析
-- テーブル: MARKETING_CAMPAIGN_METRICS + SOCIAL_MEDIA (CATEGORY で結合)
-- 用途: キャンペーン効果・SNSメンション・CTR分析
-- 注意: 現在データはフィットネスウェアカテゴリのみ、期間は2025/6/15〜7/7
-- =============================================================================
CREATE OR REPLACE SEMANTIC VIEW DB_SI_JP.SEMANTICS.SV_MARKETING_EFFECTIVENESS
  TABLES (
    MARKETING_CAMPAIGN_METRICS AS DB_SI_JP.RETAIL.MARKETING_CAMPAIGN_METRICS
      PRIMARY KEY (CATEGORY)
      WITH SYNONYMS = ('marketing_metrics', 'campaign_data', 'キャンペーン指標', 'マーケティングデータ')
      COMMENT = 'マーケティングキャンペーン指標テーブル。カテゴリ・日付ごとのインプレッション数とクリック数を記録。現在はフィットネスウェアカテゴリのみ。',

    SOCIAL_MEDIA AS DB_SI_JP.RETAIL.SOCIAL_MEDIA
      WITH SYNONYMS = ('social_data', 'sns_data', 'ソーシャルメディア', 'SNSデータ')
      COMMENT = 'ソーシャルメディアテーブル。プラットフォーム・インフルエンサー・カテゴリ別のメンション数を記録。現在はフィットネスウェアカテゴリのみ。'
  )

  RELATIONSHIPS (
    MARKETING_TO_SOCIAL AS
      SOCIAL_MEDIA (CATEGORY) REFERENCES MARKETING_CAMPAIGN_METRICS (CATEGORY)
  )

  FACTS (
    MARKETING_CAMPAIGN_METRICS.CLICKS
      AS MARKETING_CAMPAIGN_METRICS.CLICKS
      WITH SYNONYMS = ('click_throughs', 'link_clicks', 'ad_clicks', 'button_clicks', 'クリック数', 'クリック')
      COMMENT = 'ユーザーが広告またはプロモーションリンクをクリックした回数。',

    MARKETING_CAMPAIGN_METRICS.IMPRESSIONS
      AS MARKETING_CAMPAIGN_METRICS.IMPRESSIONS
      WITH SYNONYMS = ('views', 'ad_views', 'ad_exposures', 'display_count', 'インプレッション数', 'インプレッション', '表示回数')
      COMMENT = 'キャンペーン期間中に広告がユーザーに表示された回数。',

    SOCIAL_MEDIA.MENTIONS
      AS SOCIAL_MEDIA.MENTIONS
      WITH SYNONYMS = ('citations', 'references', 'tags', 'shoutouts', 'メンション数', 'メンション', '言及数')
      COMMENT = 'ブランドや製品がソーシャルメディアで言及された回数。'
  )

  DIMENSIONS (
    MARKETING_CAMPAIGN_METRICS.DATE
      AS MARKETING_CAMPAIGN_METRICS.DATE
      WITH SYNONYMS = ('day', 'calendar_date', 'campaign_date', '日付', 'キャンペーン日')
      COMMENT = 'マーケティングキャンペーンの指標が記録された日付。',

    MARKETING_CAMPAIGN_METRICS.CATEGORY
      AS MARKETING_CAMPAIGN_METRICS.CATEGORY
      WITH SYNONYMS = ('type', 'classification', 'group', 'カテゴリ', '商品カテゴリ')
      COMMENT = 'マーケティングキャンペーンの対象商品カテゴリ。',

    MARKETING_CAMPAIGN_METRICS.CAMPAIGN_NAME
      AS MARKETING_CAMPAIGN_METRICS.CAMPAIGN_NAME
      WITH SYNONYMS = ('ad_campaign', 'marketing_campaign', 'promo_name', 'promotion_name', 'キャンペーン名', 'プロモーション名')
      COMMENT = 'マーケティングキャンペーンの名前。',

    SOCIAL_MEDIA.DATE
      AS SOCIAL_MEDIA.DATE
      WITH SYNONYMS = ('day', 'timestamp', 'calendar_date', 'posting_date', '日付', '投稿日')
      COMMENT = 'ソーシャルメディアデータが収集または投稿された日付。',

    SOCIAL_MEDIA.CATEGORY
      AS SOCIAL_MEDIA.CATEGORY
      WITH SYNONYMS = ('type', 'classification', 'group', 'カテゴリ', '商品カテゴリ')
      COMMENT = 'ソーシャルメディアコンテンツの商品カテゴリ。',

    SOCIAL_MEDIA.PLATFORM
      AS SOCIAL_MEDIA.PLATFORM
      WITH SYNONYMS = ('channel', 'medium', 'social_media_channel', 'network', 'プラットフォーム', 'SNSプラットフォーム')
      COMMENT = 'ソーシャルメディアプラットフォーム（Instagram、Twitter、Facebookなど）。',

    SOCIAL_MEDIA.INFLUENCER
      AS SOCIAL_MEDIA.INFLUENCER
      WITH SYNONYMS = ('content_creator', 'key_opinion_leader', 'brand_ambassador', 'インフルエンサー')
      COMMENT = 'ソーシャルメディアインフルエンサーの名前。'
  )

  METRICS (
    MARKETING_CAMPAIGN_METRICS.TOTAL_CLICKS
      AS SUM(MARKETING_CAMPAIGN_METRICS.CLICKS)
      WITH SYNONYMS = ('sum_clicks', 'total_ad_clicks', 'クリック合計', '総クリック数')
      COMMENT = 'クリック数の合計。',

    MARKETING_CAMPAIGN_METRICS.TOTAL_IMPRESSIONS
      AS SUM(MARKETING_CAMPAIGN_METRICS.IMPRESSIONS)
      WITH SYNONYMS = ('sum_impressions', 'total_ad_views', 'インプレッション合計', '総インプレッション数')
      COMMENT = 'インプレッション数の合計。',

    MARKETING_CAMPAIGN_METRICS.CTR
      AS SUM(MARKETING_CAMPAIGN_METRICS.CLICKS) / NULLIF(SUM(MARKETING_CAMPAIGN_METRICS.IMPRESSIONS), 0)
      WITH SYNONYMS = ('click_through_rate', 'ad_ctr', 'クリック率', 'CTR')
      COMMENT = 'クリック率 (CTR)。クリック数 / インプレッション数。',

    SOCIAL_MEDIA.TOTAL_MENTIONS
      AS SUM(SOCIAL_MEDIA.MENTIONS)
      WITH SYNONYMS = ('sum_mentions', 'total_tags', 'メンション合計', '総メンション数')
      COMMENT = 'メンション数の合計。'
  )


  COMMENT = 'マーケティング効果分析用セマンティックビュー。キャンペーン効果・SNSメンション・CTR分析が可能。対象カテゴリはフィットネスウェアのみ。'

  AI_VERIFIED_QUERIES (
    campaign_ctr AS (
      QUESTION 'キャンペーン別のCTR（クリック率）を教えてください'
      VERIFIED_AT 1779840000
      ONBOARDING_QUESTION TRUE
      VERIFIED_BY '(STEWARD = SAKURAGI)'
      SQL 'SELECT CAMPAIGN_NAME, SUM(CLICKS) AS TOTAL_CLICKS, SUM(IMPRESSIONS) AS TOTAL_IMPRESSIONS,
               SUM(CLICKS) / NULLIF(SUM(IMPRESSIONS), 0) AS CTR
        FROM DB_SI_JP.RETAIL.MARKETING_CAMPAIGN_METRICS
        GROUP BY CAMPAIGN_NAME
        ORDER BY CTR DESC'
    ),
    platform_mentions AS (
      QUESTION 'プラットフォーム別のSNSメンション数を教えてください'
      VERIFIED_AT 1779840000
      ONBOARDING_QUESTION TRUE
      VERIFIED_BY '(STEWARD = SAKURAGI)'
      SQL 'SELECT PLATFORM, SUM(MENTIONS) AS TOTAL_MENTIONS
        FROM DB_SI_JP.RETAIL.SOCIAL_MEDIA
        GROUP BY PLATFORM
        ORDER BY TOTAL_MENTIONS DESC'
    ),
    daily_campaign_performance AS (
      QUESTION '日別のインプレッション・クリック・SNSメンションの推移を教えてください'
      VERIFIED_AT 1779840000
      ONBOARDING_QUESTION FALSE
      VERIFIED_BY '(STEWARD = SAKURAGI)'
      SQL 'SELECT m.DATE, SUM(m.IMPRESSIONS) AS TOTAL_IMPRESSIONS, SUM(m.CLICKS) AS TOTAL_CLICKS,
               SUM(sm.MENTIONS) AS TOTAL_MENTIONS
        FROM DB_SI_JP.RETAIL.MARKETING_CAMPAIGN_METRICS m
        LEFT JOIN DB_SI_JP.RETAIL.SOCIAL_MEDIA sm ON m.DATE = sm.DATE AND m.CATEGORY = sm.CATEGORY
        GROUP BY m.DATE
        ORDER BY m.DATE'
    )
  )
;


-- =============================================================================
-- 作成確認
-- =============================================================================
SHOW SEMANTIC VIEWS IN SCHEMA DB_SI_JP.SEMANTICS;
