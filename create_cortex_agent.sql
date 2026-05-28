-- ============================================================
-- 概要: Cortex Agent の作成
-- 目的: 売上分析・マーケティング効果分析・サポートケース検索を
--       統合した自然言語インターフェースを提供するエージェント。
-- ツール:
--   1. sales_analyst     - SV_SALES_PRODUCTS (売上・商品分析)
--   2. marketing_analyst - SV_MARKETING_EFFECTIVENESS (キャンペーン・SNS分析)
--   3. support_search    - SUPPORT_CASES_BY_SQL (サポートケース全文検索)
-- ============================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE WH_SI_JP;

-- ============================================================
-- Cortex Agent の作成
-- ============================================================
CREATE OR REPLACE AGENT DB_SI_JP.AGENTS.MARKETING_ANALYTICS_AGENT
  COMMENT = 'マーケティング・販売分析エージェント'
  PROFILE = '{"display_name": "マーケティング分析アシスタント", "color": "blue"}'
  FROM SPECIFICATION
  $$
  models:
    orchestration: auto

  instructions:
    system: 'あなたはマーケティング・販売データの分析専門エージェントです。売上データ、キャンペーン効果、SNSメンション、サポートケースの分析が可能です。'
    orchestration: '売上・商品・地域・カテゴリに関する質問はsales_analystを使用。キャンペーン・CTR・クリック率・SNS・メンションに関する質問はmarketing_analystを使用。サポートケースのトランスクリプト検索や事例照会にはsupport_searchを使用。'
    response: '必ず日本語で回答すること。数値は見やすくフォーマットし、表やリストを適宜活用すること。'
    sample_questions:
      - question: 'カテゴリ別の売上合計を教えてください'
      - question: '地域別・月別の売上推移を教えてください'
      - question: '売上上位10商品を教えてください'
      - question: 'キャンペーンのCTRはどのくらいですか'
      - question: 'プラットフォーム別のSNSメンション数を教えてください'
      - question: '日別のインプレッション・クリック・メンションの推移を教えてください'
      - question: 'フィットネスウェアに関するサポートケースを検索してください'

  tools:
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "sales_analyst"
        description: "売上テーブルと商品マスタを使った売上・商品・地域別の分析ツール。商品別売上、地域別売上推移、カテゴリ別集計などの質問に使用する。キャンペーンやSNSの質問には使用しない。"
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "marketing_analyst"
        description: "マーケティングキャンペーン指標とソーシャルメディアデータの分析ツール。CTR、インプレッション、クリック数、SNSメンション数などの質問に使用する。売上や商品の質問には使用しない。"
    - tool_spec:
        type: "cortex_search"
        name: "support_search"
        description: "サポートケースのトランスクリプトを全文検索するツール。顧客対応履歴の検索、特定製品に関するサポート事例の照会に使用する。"

  tool_resources:
    sales_analyst:
      execution_environment:
        type: "warehouse"
        warehouse: "WH_SI_JP"
      semantic_view: "DB_SI_JP.SEMANTICS.SV_SALES_PRODUCTS"
    marketing_analyst:
      execution_environment:
        type: "warehouse"
        warehouse: "WH_SI_JP"
      semantic_view: "DB_SI_JP.SEMANTICS.SV_MARKETING_EFFECTIVENESS"
    support_search:
      name: "DB_SI_JP.RETAIL.SUPPORT_CASES_BY_SQL"
      id_column: "id"
      title_column: "title"
      max_results: 5
  $$;

-- ============================================================
-- 作成確認
-- ============================================================
SHOW AGENTS IN SCHEMA DB_SI_JP.SEMANTICS;
