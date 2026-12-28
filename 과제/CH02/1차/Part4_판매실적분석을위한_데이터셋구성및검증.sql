/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 4. 판매 실적 분석을 위한 데이터셋 구성 및 검증
===============================================================================

[과제 개요 및 실무 시나리오]
판매 거래와 제품·제품군·거래처·영업부서 정보를 결합하고 분석용 View를 구성합니다.

[과제 목표]
복수 테이블 JOIN, View 생성 및 데이터 정합성 검증

[사용 환경]
- PostgreSQL, DBeaver

[데이터베이스 준비 안내]
Part 0 SQL을 실행하여 관계형 테이블을 준비하세요.
분석 기간: 2025-04-01 이상, 2025-07-01 미만
반품을 제외한 모든 판매 거래를 분석합니다. 결제 상태는 제한하지 않습니다.
할인 등이 반영된 sale_amount를 사용하며 기존 테이블을 수정하거나 삭제하지 않습니다.

[사용 데이터]
- 원본 파일: 제약회사_제품판매_데이터.csv
- 테이블: sales, products, product_groups, customers, sales_departments

[제출 결과물]
- 문제별 SQL 코드, 실행 결과 또는 화면 캡처
- 검증 결과 및 판단 근거, 필수 설명(주석)
- 기존 Part 1~3과 동일한 GitHub 저장소에 제출

[실행 전 확인]
===============================================================================
*/

SET search_path TO public;

/* ============================================================================
문제 4-1. 판매 실적 분석을 위한 데이터셋 구성 및 검증
===============================================================================
[필수 요구사항]
1. sales를 기준으로 products, product_groups, customers, sales_departments를 결합하세요. PK와 FK를 확인하여 JOIN 조건을 작성하세요.
2. 공통 기간 및 반품 제외 조건을 적용하세요.
3. 다음 14개 컬럼을 출력하세요.
   sale_id, sale_date, product_id, product_name, product_group_name,
   sales_dept_id, sales_dept_name, customer_name, customer_type,
   customer_region, sales_type, quantity, sale_amount, payment_status
4. 조회 쿼리를 base_sales라는 View로 생성하세요.
5. View 조회 결과를 sale_date 오름차순, sale_id 오름차순으로 정렬하세요.
6. 아래 검증 항목을 SQL로 확인하세요.

[참고 SQL]
INNER JOIN, LEFT JOIN, WHERE, CREATE VIEW, COUNT(*), COUNT(DISTINCT ...), IS NULL, SUM()
===============================================================================
*/

-- 4-1. View 생성 SQL 작성
DROP VIEW IF EXISTS base_sales;   -- 파일을 다시 실행해도 오류가 나지 않도록 기존 View 삭제

CREATE VIEW base_sales AS
SELECT
    s.sale_id,
    s.sale_date,
    s.product_id,
    p.product_name,
    pg.product_group_name,
    s.sales_dept_id,
    d.sales_dept_name,
    c.customer_name,
    c.customer_type,
    c.customer_region,
    s.sales_type,
    s.quantity,
    s.sale_amount,
    s.payment_status
FROM sales AS s
INNER JOIN products AS p
    ON s.product_id = p.product_id                -- sales.product_id(FK) → products.product_id(PK)
INNER JOIN product_groups AS pg
    ON p.product_group_id = pg.product_group_id   -- products.product_group_id(FK) → product_groups(PK)
INNER JOIN customers AS c
    ON s.customer_id = c.customer_id              -- sales.customer_id(FK) → customers(PK)
INNER JOIN sales_departments AS d
    ON s.sales_dept_id = d.sales_dept_id          -- sales.sales_dept_id(FK) → sales_departments(PK)
WHERE s.sale_date >= '2025-04-01'   -- 2025년 2분기 시작일 포함
  AND s.sale_date <  '2025-07-01'   -- 7월 1일 미만 → 6월 30일까지 포함
  AND s.sales_type <> '반품';


-- View 조회 및 정렬 SQL 작성
SELECT *
FROM base_sales
ORDER BY
    sale_date ASC,
    sale_id   ASC;
-- 실행 결과: 140행


-- 검증 1. 결합 전 거래 건수 (동일 기간 및 반품 제외 조건)
SELECT COUNT(*) AS before_join_count
FROM sales AS s
WHERE s.sale_date >= '2025-04-01'   -- 2025년 2분기 시작일 포함
  AND s.sale_date <  '2025-07-01'   -- 7월 1일 미만 → 6월 30일까지 포함
  AND s.sales_type <> '반품';
-- 결과: 140


-- 검증 2. 결합 후 거래 건수
SELECT COUNT(*) AS after_join_count
FROM base_sales;
-- 결과: 140


-- 검증 3. 전체 행 수와 고유 sale_id 개수 비교
SELECT
    COUNT(*)                AS total_rows,
    COUNT(DISTINCT sale_id) AS unique_sale_ids
FROM base_sales;
-- 결과: 140 / 140 → 중복 없음


-- 검증 4. 제품명, 제품군명, 거래처명, 영업부서명, 판매금액의 NULL 건수
SELECT
    SUM(CASE WHEN product_name       IS NULL THEN 1 ELSE 0 END) AS null_product_name,
    SUM(CASE WHEN product_group_name IS NULL THEN 1 ELSE 0 END) AS null_product_group_name,
    SUM(CASE WHEN customer_name      IS NULL THEN 1 ELSE 0 END) AS null_customer_name,
    SUM(CASE WHEN sales_dept_name    IS NULL THEN 1 ELSE 0 END) AS null_sales_dept_name,
    SUM(CASE WHEN sale_amount        IS NULL THEN 1 ELSE 0 END) AS null_sale_amount
FROM base_sales;
-- 결과: 모두 0


-- 검증 5. 동일 조건의 결합 전후 판매금액 합계 비교
SELECT
    (SELECT SUM(s.sale_amount)
     FROM sales AS s
     WHERE s.sale_date >= '2025-04-01'
       AND s.sale_date <  '2025-07-01'
       AND s.sales_type <> '반품')          AS before_join_sum,
    (SELECT SUM(sale_amount) FROM base_sales) AS after_join_sum;
-- 결과: 164,379,915 / 164,379,915 → 일치

-- (참고) 2분기 반품 거래 현황: 반품 포함 시 판매금액이 어떻게 달라지는지 확인
SELECT
    COUNT(*)         AS return_count,
    SUM(sale_amount) AS return_amount
FROM sales
WHERE sale_date >= '2025-04-01'
  AND sale_date <  '2025-07-01'
  AND sales_type = '반품';
-- 결과: 3건 / -1,161,700원


/* ============================================================================
[필수 설명 및 결과 해석]
1. 각 JOIN 키를 선택한 이유를 PK/FK 관계 중심으로 설명하세요.
답변: sales의 product_id, customer_id, sales_dept_id는 각각 products, customers, sales_departments의
기본키(PK)를 참조하는 외래키(FK)이고, 제품군명은 sales에 없으므로 products.product_group_id(FK)를 통해
product_groups의 PK와 연결했습니다. PK는 각 테이블에서 유일하므로 판매 1건에 대응하는 행이 정확히 1개씩만
붙어, 결합 후에도 1행 = 1판매 거래가 유지됩니다.

2. INNER JOIN 또는 LEFT JOIN 선택 이유와 분석 목적에 대한 적합성을 설명하세요.
답변: INNER JOIN을 사용했습니다. Part 0에서 모든 FK 컬럼이 NOT NULL이고 FOREIGN KEY 제약으로 참조 무결성이
보장되므로 INNER JOIN으로도 거래가 누락되지 않으며, 검증 결과(결합 전후 140건)로 이를 확인했습니다.
LEFT JOIN은 참조 정보가 없는 거래까지 남겨야 할 때 적합하지만, 이번 분석은 제품·거래처·부서 정보가 모두
확인되는 거래를 대상으로 하므로 INNER JOIN이 목적에 맞습니다.

3. 반품 제외 이유와 반품 포함 시 판매금액의 의미를 설명하세요.
답변: 이번 분석의 목적은 영업부서와 제품의 판매 실적(매출 활동)을 보는 것이므로 판매 거래만 대상으로 했습니다.
반품은 수량과 금액이 음수로 기록되어(2분기 3건, -1,161,700원) 포함하면 판매 실적이 아니라 반품을 차감한
순매출을 분석하게 되고, 건수와 평균 판매금액도 왜곡됩니다. 반품 관리는 별도 지표로 보는 것이 적절합니다.

4. 실제 검증 수치를 근거로 거래 누락 및 중복 여부를 판단하세요.
답변: 결합 전 sales 기준 140건과 결합 후 base_sales 140건이 같고, 고유 sale_id도 140개로 전체 행 수와 같아
누락이나 중복이 없습니다. 주요 컬럼의 NULL 건수가 모두 0이고, 판매금액 합계도 결합 전후 모두
164,379,915원으로 일치하므로 데이터셋이 올바르게 구성되었다고 판단합니다.

===============================================================================
*/

/*
[제출 전 확인]
[ ] 5개 테이블을 정확한 키로 결합했다.
[ ] 제품과 제품군의 연결 관계를 확인했다.
[ ] 기간 및 반품 제외 조건과 14개 컬럼을 충족했다.
[ ] base_sales를 생성하고 지정된 순서로 조회했다.
[ ] 거래 단위, 중복, NULL, 판매금액 합계를 검증했다.
[ ] 실제 수치와 JOIN 및 필터링 선택 근거를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
