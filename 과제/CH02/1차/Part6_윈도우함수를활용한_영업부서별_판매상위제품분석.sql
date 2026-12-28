/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 6. 윈도우 함수를 활용한 영업부서별 판매 상위 제품 분석
===============================================================================

[과제 개요 및 실무 시나리오]
부서별 제품 판매 실적과 순위, 판매 비중을 분석하여 주요 관리 제품을 파악합니다.

[과제 목표]
GROUP BY, DENSE_RANK, 윈도우 SUM 및 CTE 또는 서브쿼리 활용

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
Part 4를 먼저 완료하고 base_sales View가 존재하는지 확인하세요.
===============================================================================
*/

SET search_path TO public;

/* ============================================================================
문제 6-1. 윈도우 함수를 활용한 영업부서별 판매 상위 제품 분석
===============================================================================
[필수 요구사항]
1. base_sales View를 사용하세요.
2. GROUP BY로 영업부서별·제품별 판매금액 합계(product_sales)를 계산하세요.
3. DENSE_RANK()로 부서별 독립 순위(product_rank)를 계산하세요.
   판매금액 내림차순으로 순위를 부여하고 동점은 동일 순위로 처리하세요.
4. SUM() 윈도우 함수로 제품별 판매 비중을 계산하세요.
   product_sales_ratio = (부서별 제품 판매금액 / 부서 전체 판매금액) * 100
5. CTE 또는 서브쿼리로 순위 3위 이내 제품만 조회하세요. 공동 순위는 모두 포함하세요.
6. 다음 7개 컬럼을 출력하세요.
   sales_dept_id, sales_dept_name, product_id, product_name,
   product_sales, product_rank, product_sales_ratio
7. 판매 비중은 소수점 둘째 자리까지 표시하세요.
8. sales_dept_id, product_rank, product_id 순으로 모두 오름차순 정렬하세요.

[참고 SQL]
GROUP BY, SUM(), DENSE_RANK() OVER (...), PARTITION BY, WITH ... AS (...)
===============================================================================
*/

-- 6-1. 영업부서별 판매 상위 제품 분석 SQL 작성
WITH dept_product_sales AS (            -- 1단계: 부서별·제품별 판매금액 합계
    SELECT
        sales_dept_id,
        sales_dept_name,
        product_id,
        product_name,
        SUM(sale_amount) AS product_sales
    FROM base_sales
    GROUP BY
        sales_dept_id,
        sales_dept_name,
        product_id,
        product_name
),
ranked AS (                             -- 2단계: 부서별 순위와 판매 비중 계산
    SELECT
        sales_dept_id,
        sales_dept_name,
        product_id,
        product_name,
        product_sales,
        DENSE_RANK() OVER (
            PARTITION BY sales_dept_id      -- 부서마다 순위를 따로 계산
            ORDER BY product_sales DESC     -- 판매금액 높은 순, 동점은 같은 순위
        ) AS product_rank,
        ROUND(
            product_sales * 100.0
            / NULLIF(SUM(product_sales) OVER (PARTITION BY sales_dept_id), 0)  -- 분모: 부서 전체 판매금액
        , 2) AS product_sales_ratio
    FROM dept_product_sales
)
SELECT                                  -- 3단계: 순위 계산이 끝난 뒤 3위 이내만 추출
    sales_dept_id,
    sales_dept_name,
    product_id,
    product_name,
    product_sales,
    product_rank,
    product_sales_ratio
FROM ranked
WHERE product_rank <= 3
ORDER BY
    sales_dept_id ASC,
    product_rank  ASC,
    product_id    ASC;
-- 실행 결과: 21행 (7개 부서 × 3개 제품, 공동 순위 없음)


-- 해석에 필요한 추가 확인 SQL 작성 (필요한 경우)
-- 여러 부서에서 3위 이내에 든 제품과 해당 제품의 전체 거래 특성
WITH dept_product_sales AS (
    SELECT sales_dept_id, product_name, SUM(sale_amount) AS product_sales
    FROM base_sales
    GROUP BY sales_dept_id, product_name
),
ranked AS (
    SELECT *,
           DENSE_RANK() OVER (PARTITION BY sales_dept_id ORDER BY product_sales DESC) AS product_rank
    FROM dept_product_sales
)
SELECT
    r.product_name,
    COUNT(*) AS top3_dept_count,
    (SELECT COUNT(*)                   FROM base_sales b WHERE b.product_name = r.product_name) AS transaction_count,
    (SELECT ROUND(AVG(b.sale_amount), 2) FROM base_sales b WHERE b.product_name = r.product_name) AS avg_sale_amount
FROM ranked AS r
WHERE r.product_rank <= 3
GROUP BY r.product_name
HAVING COUNT(*) >= 2
ORDER BY top3_dept_count DESC;


/* ============================================================================
[필수 설명 및 결과 해석]
1. 각 영업부서에서 판매금액이 가장 높은 제품을 제시하세요.
답변: 수도권병원1팀·호남영업팀·충청영업팀은 인펙트주, 수도권병원2팀은 프로바이오캡슐, 영남영업팀은
글루코밸런스정, 강원영업팀·온라인사업팀은 리피다운정 20mg이 판매금액 1위입니다.

2. 여러 부서에서 높은 순위를 나타내는 동일 제품과 판매 특성을 설명하세요.
답변: 리피다운정 20mg은 4개 부서(강원·온라인 1위, 영남 2위, 호남 3위)에서 3위 이내에 들었고, 2분기 전체에서
9건이 판매되어 여러 부서에서 꾸준히 팔리는 주력 제품으로 볼 수 있습니다. 인펙트주는 3개 부서에서 1위이지만
2분기 전체 거래가 4건이고 평균 판매금액이 약 365만 원으로 높아, 거래 빈도보다 고단가 대형 거래 한두 건이
순위를 만든 제품으로 보입니다. 브레스온흡입액도 2개 부서에서 2위를 기록했습니다.

3. 1위 제품 판매 비중이 가장 높은 부서를 확인하고 판매 집중도 관점에서 설명하세요.
답변: 온라인사업팀의 1위 제품 리피다운정 20mg이 부서 전체 판매금액의 28.08%를 차지해 1위 제품 비중이 가장
높습니다. 부서 매출이 한 제품에 집중되어 있어 해당 제품의 판매가 줄면 부서 실적이 크게 흔들릴 수 있으므로
집중도 관점에서 의존 위험이 크다고 볼 수 있습니다.

4. 판매금액이 높은 제품을 수익성이 높다고 판단할 수 있는지와 필요한 추가 데이터를 설명하세요.
답변: 판단할 수 없다. 판매금액은 매출일 뿐 이익이 아니므로 제품별 원가(매출원가), 영업·물류 비용,
할인·리베이트 조건이 있어야 마진을 계산할 수 있습니다. 또한 결제 상태(미결제·부분결제로 인한 미수금),
반품률, 재고 비용 같은 데이터도 함께 확인해야 수익성을 평가할 수 있습니다.

===============================================================================
*/

/*
[제출 전 확인]
[ ] 부서 및 제품 기준으로 집계했다.
[ ] 부서별 순위를 윈도우 함수로 계산하고 동점은 동일 순위로 처리했다.
[ ] 윈도우 함수 계산 후 3위 이내 제품을 추출했다.
[ ] 판매 비중의 분모는 상위 제품만이 아닌 부서 전체 판매금액이다.
[ ] 출력 컬럼, 반올림 및 정렬 조건을 충족했다.
[ ] 실제 지표를 근거로 해석하고 활용 조건과 한계를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
