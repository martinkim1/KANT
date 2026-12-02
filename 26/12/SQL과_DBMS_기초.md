# SQL과 DBMS 기초

“SQL 수업에서 80점 이상 받은 학생은 누구일까?” 이 질문에 답하려면 학생과 점수를 저장할 곳, 데이터를 관리할 프로그램, 원하는 결과를 요청할 언어가 필요하다. 이 가이드에서는 PostgreSQL로 작은 성적표를 만들고 같은 데이터에 여러 질문을 던져 본다.

## 1. DB, DBMS, SQL은 어떻게 연결될까?

| 용어 | 의미 | 성적 관리 예시 |
| --- | --- | --- |
| 데이터베이스(DB) | 일정한 구조로 모아 둔 데이터의 집합 | 학교의 학생·수강·성적 데이터 |
| 데이터베이스 관리 시스템(DBMS) | 데이터를 저장하고 검색·수정하며 접근 권한과 동시 작업을 관리하는 소프트웨어 | PostgreSQL |
| 관계형 DBMS(RDBMS) | 행과 열로 구성된 테이블을 관리하고, 키를 통해 테이블 사이의 관계를 표현하는 DBMS | PostgreSQL, MySQL, SQLite |
| SQL | 관계형 데이터베이스에서 구조를 정의하고 데이터를 조회·변경하는 언어 | 80점 이상인 학생을 찾는 SELECT 문 |
| pgAdmin | 사람이 PostgreSQL에 접속해 SQL을 작성하고 결과를 확인하는 관리 도구 | Query Tool에 쿼리를 입력하고 결과 표 확인 |

pgAdmin에서 SQL을 실행하면 PostgreSQL이 요청을 받아 처리하고 결과를 돌려준다. SQL은 대체로 **어떤 결과가 필요한지** 지정하는 선언형 언어다. 예를 들어 점수 조건을 쓰면 DBMS가 데이터를 읽는 방법을 결정한다.

## 2. 테이블을 읽는 단위

| student_id | name | course | score |
| --- | --- | --- | --- |
| 1 | 민지 | SQL | 90 |
| 2 | 준호 | SQL | 75 |
| 3 | 서연 | Python | 85 |
| 4 | 도윤 | SQL | 미입력 |

이 예제에서 **한 행(row)** 은 학생 한 명의 한 과목 성적을 뜻한다. **열(column)** 은 이름이나 점수처럼 각 행에서 기록할 항목이다. 점수 열에는 정수를 저장하고, 아직 입력하지 않은 점수는 SQL에서 `NULL`로 표현한다. 0점은 입력한 점수이므로 두 상태의 의미가 다르다.

**기본 키(primary key)** 는 행을 고유하게 식별한다. 이 성적표는 학생당 한 과목만 기록하므로 학생 번호를 기본 키로 쓸 수 있다. 여러 과목을 수강하는 경우의 설계는 6절에서 살펴본다.

## 3. 실습 준비 — 성적표 만들기

PostgreSQL에 연결한 뒤 **같은 쿼리 창에서** 아래 코드 블록을 순서대로 실행한다. 첫 블록은 연결당 한 번 실행한다. 실습용 임시 테이블은 연결이 끝나면 사라진다. SQL 문장 끝의 세미콜론(`;`)은 여러 문장의 경계를 표시한다.

```sql
CREATE TEMP TABLE practice_grades (
    student_id INTEGER PRIMARY KEY,
    name       TEXT NOT NULL,
    course     TEXT NOT NULL,
    score      INTEGER CHECK (score BETWEEN 0 AND 100)
);

INSERT INTO practice_grades (student_id, name, course, score)
VALUES
    (1, '민지', 'SQL', 90),
    (2, '준호', 'SQL', 75),
    (3, '서연', 'Python', 85),
    (4, '도윤', 'SQL', NULL);

SELECT * FROM practice_grades ORDER BY student_id;
```

`CREATE`는 테이블의 구조를 만들고 `INSERT`는 그 안에 행을 추가한다. `NOT NULL`은 필수 입력을 뜻한다. 여기서는 `score`에 `NULL`을 허용하며, 숫자를 입력하면 `CHECK`가 0~100 범위를 검사한다. 마지막 문장의 `*`는 모든 열을 표시한다.

## 4. SELECT — 질문을 쿼리로 옮기기

**질문 1. SQL 수업에서 80점 이상 받은 학생은 누구일까?**

```sql
SELECT name, score
FROM practice_grades
WHERE course = 'SQL' AND score >= 80
ORDER BY score DESC, student_id;
```

`FROM`에서 성적표를 고르고, `WHERE`에서 과목과 점수 조건을 모두 만족하는 행을 남긴다. `SELECT`에 적은 이름과 점수를 표시하고 `ORDER BY`로 높은 점수부터 정렬한다. 동점이면 학생 번호가 작은 순서다. 결과는 **민지, 90점** 한 행이다. 서연은 85점이지만 Python 수강생이다.

**질문 2. 과목별 수강 인원과 평균 점수는 얼마일까?**

```sql
SELECT course,
       COUNT(*) AS students,
       COUNT(score) AS graded,
       ROUND(AVG(score), 1) AS avg_score
FROM practice_grades
GROUP BY course
ORDER BY course;
```

| course | students | graded | avg_score |
| --- | ---: | ---: | ---: |
| Python | 1 | 1 | 85.0 |
| SQL | 3 | 2 | 82.5 |

`GROUP BY`는 같은 과목의 행을 한 그룹으로 묶는다. SQL 그룹에서 `COUNT(*)`는 도윤까지 세어 3이고, `COUNT(score)`는 점수가 입력된 2명만 센다. `AVG(score)`도 입력된 점수만 사용하므로 평균은 (90 + 75) ÷ 2 = 82.5다. `AS` 뒤에는 결과 열에 표시할 이름을 쓴다.

**질문 3. 점수를 아직 입력하지 않은 학생은 누구일까?**

```sql
SELECT name FROM practice_grades WHERE score IS NULL;
```

결과는 **도윤**이다. `NULL`을 검사할 때는 `IS NULL`을 쓴다. `score = NULL`의 비교 결과는 미정이므로 `WHERE`에서 행이 선택되지 않는다.

## 5. 데이터 변경과 트랜잭션

데이터를 다루는 네 가지 기본 작업을 **CRUD**라고 부른다.

| 작업 | SQL | 예시 |
| --- | --- | --- |
| 생성(Create) | INSERT | 학생 성적 한 건 추가 |
| 조회(Read) | SELECT | 미채점 학생 조회 |
| 수정(Update) | UPDATE | 도윤의 점수를 88로 변경 |
| 삭제(Delete) | DELETE | 잘못 등록된 성적 한 건 삭제 |

CRUD의 Create는 **행 추가**를 뜻한다. 앞서 사용한 SQL 명령 `CREATE TABLE`은 테이블 자체를 만든다.

**트랜잭션**은 여러 작업을 하나의 단위로 다루는 방법이다. 아래 블록은 수정과 삭제 결과를 확인한 뒤 연습 전 상태로 되돌린다.

```sql
BEGIN;
UPDATE practice_grades SET score = 88 WHERE student_id = 4;
DELETE FROM practice_grades WHERE student_id = 2;
SELECT * FROM practice_grades ORDER BY student_id;
ROLLBACK;

SELECT * FROM practice_grades ORDER BY student_id;
```

첫 조회에는 준호가 빠지고 도윤의 점수가 88로 표시된다. 마지막 조회에는 다시 네 명이 나오고 도윤의 점수는 NULL이다. 변경을 확정할 때는 `COMMIT`을 사용한다. `UPDATE`나 `DELETE`에서 `WHERE`를 생략하면 모든 행이 대상이 된다. 변경 전에는 같은 조건으로 `SELECT`를 실행해 대상 행을 확인할 수 있다.

## 6. 여러 과목을 수강한다면? — 외래 키와 JOIN

민지가 SQL과 Python을 모두 수강하면 성적표에 학번 1이 두 번 필요하다. 학생 정보와 수강 정보를 분리하면 이름은 한 번만 저장하고, 수강한 과목마다 한 행씩 기록할 수 있다.

```sql
CREATE TEMP TABLE practice_students (
    student_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TEMP TABLE practice_enrollments (
    student_id INTEGER REFERENCES practice_students(student_id),
    course TEXT,
    PRIMARY KEY (student_id, course)
);

INSERT INTO practice_students VALUES (1, '민지'), (2, '준호');
INSERT INTO practice_enrollments VALUES (1, 'SQL'), (1, 'Python');

SELECT s.name, e.course
FROM practice_students AS s
JOIN practice_enrollments AS e ON s.student_id = e.student_id
ORDER BY s.student_id, e.course;
```

`REFERENCES`로 지정한 **외래 키** 덕분에 학생 명단에 없는 학번으로 수강 정보를 추가하면 DBMS가 거부한다. 수강 테이블의 **복합 기본 키**는 같은 학생이 같은 과목으로 두 번 등록되는 것을 막는다.

`JOIN`은 학번이 일치하는 행을 연결한다. 결과는 **민지–Python, 민지–SQL** 두 행이다. 과목을 신청하지 않은 준호까지 보고 싶다면 위 쿼리의 `JOIN`을 `LEFT JOIN`으로 바꿔 본다. 준호의 과목이 NULL인 행이 추가된다.

## 7. 쿼리 저장과 데이터 저장 구분하기

| 하고 싶은 일 | 방법 | 나중에 다시 열면? |
| --- | --- | --- |
| 작성한 SQL 보관 | 편집기의 저장 기능으로 .sql 파일 저장 | 명령문을 다시 읽거나 실행할 수 있다. |
| 현재 연결에서만 중간 결과 보관 | CREATE TEMP TABLE 사용 | 연결이 끝나면 임시 테이블이 사라진다. |
| 데이터를 다음 연결에서도 사용 | 일반 테이블에 INSERT 후 변경 확정 | 같은 데이터베이스에 접속해 다시 조회할 수 있다. |

예를 들어 위 실습을 .sql 파일로 저장하고 새 연결에서 열면 **작성한 코드**가 보인다. 새 연결에서 임시 성적표를 조회하려면 3절의 생성문과 입력문을 먼저 실행한다.

## 8. 직접 풀어 보기

1. 점수가 입력된 학생 중 상위 2명의 이름과 점수를 조회하자. 동점이면 학생 번호가 작은 사람을 먼저 표시한다.
2. 수강생이 2명 이상인 과목과 해당 수강생 수를 조회하자. 미채점 학생도 인원에 포함한다.
3. 도윤의 미입력 점수를 0점으로 바꾼다면 SQL 과목의 평균은 어떻게 달라질까?

### 정답과 풀이

```sql
-- 1. 정렬한 결과에서 두 행만 가져온다.
SELECT name, score
FROM practice_grades
WHERE score IS NOT NULL
ORDER BY score DESC, student_id
LIMIT 2;

-- 2. HAVING으로 집계 후 그룹에 조건을 건다.
SELECT course, COUNT(*) AS students
FROM practice_grades
GROUP BY course
HAVING COUNT(*) >= 2;
```

1번은 **민지 90점, 서연 85점**이다. 2번은 **SQL, 3명**이다. 3번은 **82.5점에서 55점**으로 바뀐다. 0점을 입력하면 분모가 2명에서 3명으로 늘어난다. 아직 채점하지 않은 점수를 0으로 기록하면 보고서에서 평균의 의미까지 바뀐다.

## 참고 자료

[PostgreSQL 공식 입문 튜토리얼](https://www.postgresql.org/docs/current/tutorial.html) · [SQL 언어 실습](https://www.postgresql.org/docs/current/tutorial-sql.html) · [트랜잭션](https://www.postgresql.org/docs/current/tutorial-transactions.html)
