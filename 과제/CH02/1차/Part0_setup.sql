/* [실행 완료 2026-12-21] 다시 실행하지 말 것 - 원본 테이블 생성 및 CSV 불러오기

-- CSV를 받을 빈 테이블. 컬럼 26개를 CSV 헤더와 같은 순서, 같은 이름으로 만든다.
-- 타입을 모두 TEXT로 둔 이유: Part 0 SQL이 어차피 ::text로 읽은 뒤 알맞은 타입으로 바꾸기 때문에,
-- Import 단계에서 타입 오류가 날 일을 없애는 가장 안전한 방법이다.
CREATE TABLE public."제약회사_제품판매_데이터" (
    "SaleID" TEXT, "SaleDate" TEXT,
    "ProductGroupID" TEXT, "ProductGroupName" TEXT,
    "ProductID" TEXT, "ProductName" TEXT, "DosageForm" TEXT, "Indication" TEXT, "StandardUnitPrice" TEXT,
    "SalesDeptID" TEXT, "SalesDeptName" TEXT, "SalesRegion" TEXT, "ManagerName" TEXT,
    "CustomerID" TEXT, "CustomerName" TEXT, "CustomerType" TEXT, "CustomerRegion" TEXT, "CreditGrade" TEXT,
    "SalesType" TEXT, "SalesChannel" TEXT, "Quantity" TEXT, "UnitPrice" TEXT,
    "DiscountRate" TEXT, "SaleAmount" TEXT, "PaymentMethod" TEXT, "PaymentStatus" TEXT
);

SELECT COUNT(*) FROM public."제약회사_제품판매_데이터";  -- 실패했다면 0이 나와요

COPY public."제약회사_제품판매_데이터"   -- 데이터를 넣을 테이블
FROM 'C:\Users\Public\data.csv'           -- DB 서버가 읽을 파일 경로 (서버 기준 경로)
DELIMITER ','                              -- 칸 구분자는 쉼표
CSV HEADER                                 -- CSV 형식이고, 첫 줄은 컬럼 이름이니 건너뛰기
ENCODING 'UTF8';                           -- 한글이 깨지지 않도록 UTF-8로 읽기

SELECT COUNT(*) FROM public."제약회사_제품판매_데이터";      -- 500
SELECT * FROM public."제약회사_제품판매_데이터" LIMIT 5;   -- 한글이 정상인지 눈으로 확인

*/
