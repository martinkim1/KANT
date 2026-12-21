/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 5. 윈도우 함수를 활용한 영업부서 및 제품별 판매 실적 분석
===============================================================================

[과제 개요 및 실무 시나리오]
개별 거래를 유지하면서 부서 평균과 전체 판매금액 및 거래 비중을 분석합니다.

[과제 목표]
윈도우 함수, CASE WHEN 및 비즈니스 지표 해석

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
문제 5-1. 윈도우 함수를 활용한 영업부서 및 제품별 판매 실적 분석
===============================================================================
[필수 요구사항]
1. Part 4에서 생성한 base_sales View를 사용하세요.
2. AVG(), SUM() 윈도우 함수로 다음 값을 계산하세요.
   dept_avg_sales: 부서 평균 거래 판매금액
   dept_total_sales: 부서 전체 판매금액
   sales_diff = sale_amount - dept_avg_sales
   sales_ratio = (sale_amount / dept_total_sales) * 100
3. CASE WHEN으로 sales_level을 생성하세요.
   평균 초과: 개별 금액 > 부서 평균
   평균 동일: 개별 금액 = 부서 평균
   평균 미만: 개별 금액 < 부서 평균
4. 다음 10개 컬럼을 출력하세요.
   sale_id, sale_date, sales_dept_name, product_name, sale_amount,
   dept_avg_sales, dept_total_sales, sales_diff, sales_ratio, sales_level
5. 평균, 차이, 비중은 소수점 둘째 자리까지 표시하세요.
   평균 초과 여부는 반올림 전 값으로 판단하세요.
6. sales_dept_id 오름차순, sale_amount 내림차순, sale_id 오름차순으로 정렬하세요.
7. 결과 행 수가 base_sales 행 수와 동일한지 확인하세요.

[유의사항]
정수 나눗셈 및 분모가 0인 경우를 고려하세요.
===============================================================================
*/

-- 5-1. 개별 거래의 영업부서 평균 대비 판매 실적 분석 SQL 작성
SELECT
    sale_id,
    sale_date,
    sales_dept_name,
    product_name,
    sale_amount,
    ROUND(AVG(sale_amount) OVER (PARTITION BY sales_dept_id), 2)  AS dept_avg_sales,    -- 부서 평균
    SUM(sale_amount)       OVER (PARTITION BY sales_dept_id)      AS dept_total_sales,  -- 부서 합계
    ROUND(sale_amount - AVG(sale_amount) OVER (PARTITION BY sales_dept_id), 2) AS sales_diff,
    ROUND(
        sale_amount * 100.0                                         -- 100.0을 곱해 정수 나눗셈 방지
        / NULLIF(SUM(sale_amount) OVER (PARTITION BY sales_dept_id), 0)  -- 분모 0이면 NULL 처리
    , 2) AS sales_ratio,
    CASE                                                            -- 반올림 전 평균으로 비교
        WHEN sale_amount > AVG(sale_amount) OVER (PARTITION BY sales_dept_id) THEN '평균 초과'
        WHEN sale_amount = AVG(sale_amount) OVER (PARTITION BY sales_dept_id) THEN '평균 동일'
        ELSE '평균 미만'
    END AS sales_level
FROM base_sales
ORDER BY
    sales_dept_id ASC,
    sale_amount   DESC,
    sale_id       ASC;
-- 실행 결과: 140행 (평균 초과 56건, 평균 미만 84건, 평균 동일 0건)


-- 분석 결과와 base_sales의 행 수 비교 SQL 작성
SELECT
    (SELECT COUNT(*)
     FROM (SELECT sale_id,
                  AVG(sale_amount) OVER (PARTITION BY sales_dept_id) AS dept_avg_sales
           FROM base_sales) AS analysis)   AS analysis_rows,
    (SELECT COUNT(*) FROM base_sales)      AS base_sales_rows;
-- 결과: 140 / 140 → 윈도우 함수는 행을 줄이지 않으므로 개별 거래 행이 유지됨


-- 해석에 필요한 추가 확인 SQL 작성 (필요한 경우)
-- 부서별 거래 건수·평균·합계·최대 거래 비중 요약
SELECT
    sales_dept_id,
    sales_dept_name,
    COUNT(*)                                             AS transaction_count,
    ROUND(AVG(sale_amount), 2)                           AS dept_avg_sales,
    SUM(sale_amount)                                     AS dept_total_sales,
    MAX(sale_amount)                                     AS max_sale_amount,
    ROUND(MAX(sale_amount) * 100.0 / NULLIF(SUM(sale_amount), 0), 2) AS max_sales_ratio
FROM base_sales
GROUP BY sales_dept_id, sales_dept_name
ORDER BY dept_avg_sales DESC;


/* ============================================================================
[필수 설명 및 결과 해석]
1. 평균 거래 판매금액이 가장 높은 부서와 낮은 부서 및 각각의 평균을 제시하세요.
답변: 평균 거래 판매금액이 가장 높은 부서는 충청영업팀(1,560,650.13원)이고, 가장 낮은 부서는
강원영업팀(618,447.81원)으로 약 2.5배 차이가 납니다.

2. 한 부서를 선택하여 판매 비중이 가장 높은 거래의 비중과 의미를 설명하세요.
답변: 수도권병원2팀에서 판매 비중이 가장 높은 거래는 S20250486(프로바이오캡슐, 2,465,255원)으로 부서 전체
판매금액(12,339,477원)의 19.98%를 차지합니다. 12건 중 1건이 약 20%를 차지한다는 것은 부서 실적이 소수의
큰 거래에 크게 의존한다는 의미이며, 이런 거래가 빠지면 부서 실적이 크게 흔들릴 수 있습니다.

3. 평균 거래 판매금액 1위 부서가 전체 판매금액도 1위인지 거래 건수와 관련지어 설명하세요.
답변: 아닙니다. 평균 1위 충청영업팀은 거래가 15건이라 전체 판매금액은 23,409,752원으로 7개 부서 중 5위입니다.
전체 판매금액 1위는 호남영업팀(34,490,967원)으로, 평균은 1,326,575.65원(2위)이지만 거래 건수가 26건으로
가장 많습니다. 전체 판매금액은 평균 거래 규모와 거래 건수를 곱한 결과이므로 두 지표를 함께 봐야 합니다.

4. 평균 및 전체 판매금액만으로 업무 성과를 평가할 때의 한계를 설명하세요.
답변: 평균은 소수의 큰 거래에 크게 영향을 받고, 전체 판매금액은 거래 건수가 많은 부서에 유리합니다.
또한 결제 상태(미결제·부분결제 포함), 원가와 이익, 부서별 인원·담당 지역의 시장 규모, 목표 대비 달성률이
반영되지 않았고, 3개월(140건)이라는 짧은 기간이라 일시적인 큰 거래의 영향도 큽니다. 따라서 판매금액
지표만으로 업무 성과를 단정하기는 어렵습니다.

===============================================================================
*/

/*
[제출 전 확인]
[ ] AVG와 SUM을 윈도우 함수로 사용했다.
[ ] PARTITION BY 기준은 영업부서 ID이다.
[ ] 개별 거래 행을 유지하고 결과 행 수를 검증했다.
[ ] 판매 비중의 분모는 부서 전체 판매금액이다.
[ ] 차이, 분류, 반올림 및 정렬 조건을 충족했다.
[ ] 실제 수치로 지표와 성과 평가의 한계를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
