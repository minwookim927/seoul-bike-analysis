-- 01. Load and clean the raw files (DuckDB)
-- Paths are relative. In DBeaver, replace data/ with the full path to your data folder.
-- See documentation/Data_Sources_and_Assumptions.md for downloads and file preparation.

-- Hourly bikes per station, October to December 2025 (about 6.15 million rows)
CREATE OR REPLACE TABLE bikes AS
SELECT
    CAST("일시" AS DATE) AS date,
    CAST("시간대" AS INTEGER) AS hour,
    CAST("대여소번호" AS INTEGER) AS station_id,
    CAST("거치대수량" AS INTEGER) AS bikes
FROM read_csv('data/bikes_25*.csv', all_varchar = true);

-- English district names
CREATE OR REPLACE TABLE districts (gu VARCHAR, district VARCHAR);

INSERT INTO districts VALUES
('강남구','Gangnam'),('강동구','Gangdong'),('강북구','Gangbuk'),('강서구','Gangseo'),('관악구','Gwanak'),
('광진구','Gwangjin'),('구로구','Guro'),('금천구','Geumcheon'),('노원구','Nowon'),('도봉구','Dobong'),
('동대문구','Dongdaemun'),('동작구','Dongjak'),('마포구','Mapo'),('서대문구','Seodaemun'),('서초구','Seocho'),
('성동구','Seongdong'),('성북구','Seongbuk'),('송파구','Songpa'),('양천구','Yangcheon'),('영등포구','Yeongdeungpo'),
('용산구','Yongsan'),('은평구','Eunpyeong'),('종로구','Jongno'),('중구','Jung'),('중랑구','Jungnang');

-- Station details. Everything is read as text first because one install date in the source is malformed.
INSTALL excel;
LOAD excel;

CREATE OR REPLACE TABLE stations AS
SELECT
    CAST(TRY_CAST(t.station_id AS DOUBLE) AS INTEGER) AS station_id,
    TRIM(t.name) AS station_name,
    d.district,
    TRY_CAST(t.lat AS DOUBLE) AS lat,
    TRY_CAST(t.lon AS DOUBLE) AS lon,
    CAST(COALESCE(TRY_CAST(t.lcd AS DOUBLE), 0) + COALESCE(TRY_CAST(t.qr AS DOUBLE), 0) AS INTEGER) AS docks
FROM read_xlsx('data/stations.xlsx', range = 'A6:J2804', header = false, all_varchar = true)
    AS t(station_id, name, gu, address, lat, lon, installed, lcd, qr, type)
LEFT JOIN districts d ON TRIM(t.gu) = d.gu;

-- Monthly rentals and returns. The station number is the start of the station name.
CREATE OR REPLACE TABLE monthly_usage AS
SELECT
    TRY_CAST(regexp_extract("대여소명", '^\s*(\d+)\s*\.', 1) AS INTEGER) AS station_id,
    CAST("기준년월" AS INTEGER) AS month,
    CAST("대여건수" AS INTEGER) AS rentals,
    CAST("반납건수" AS INTEGER) AS returns
FROM read_csv('data/monthly_usage.csv', all_varchar = true);

-- Check: every month should have all days and 24 hours
SELECT
    month(date) AS month,
    COUNT(*) AS row_count,
    COUNT(DISTINCT station_id) AS stations,
    COUNT(DISTINCT date) AS days,
    COUNT(DISTINCT hour) AS hours,
    ROUND(100.0 * AVG(CASE WHEN bikes = 0 THEN 1 ELSE 0 END), 1) AS empty_pct
FROM bikes
GROUP BY month
ORDER BY month;

-- Check: 2,799 stations, 25 districts, 0 missing, 33,780 docks, 3,407,811 October rentals
SELECT
    (SELECT COUNT(*) FROM stations) AS stations,
    (SELECT COUNT(DISTINCT district) FROM stations) AS districts,
    (SELECT COUNT(*) FROM stations WHERE district IS NULL OR lat IS NULL OR lon IS NULL) AS missing_info,
    (SELECT SUM(docks) FROM stations) AS docks,
    (SELECT SUM(rentals) FROM monthly_usage WHERE month = 202510 AND station_id IS NOT NULL) AS october_rentals;
