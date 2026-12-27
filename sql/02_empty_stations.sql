-- 02. When and where do stations run empty? (October 2025)

-- Normal weekdays only, without the Oct 3-9 holiday period.
-- Stations with fewer than 100 rentals, or with no bikes all month, are removed.
CREATE OR REPLACE TABLE weekday_bikes AS
SELECT
    b.date,
    b.hour,
    b.station_id,
    s.district,
    s.docks,
    u.rentals,
    b.bikes
FROM bikes b
JOIN stations s ON b.station_id = s.station_id
JOIN monthly_usage u ON b.station_id = u.station_id AND u.month = 202510
WHERE b.date BETWEEN '2025-10-01' AND '2025-10-31'
  AND isodow(b.date) <= 5
  AND b.date NOT BETWEEN '2025-10-03' AND '2025-10-09'
  AND u.rentals >= 100
QUALIFY MAX(b.bikes) OVER (PARTITION BY b.station_id) > 0;

-- When: empty rate by hour
SELECT
    hour,
    COUNT(DISTINCT station_id) AS stations,
    COUNT(DISTINCT date) AS days,
    ROUND(100.0 * AVG(CASE WHEN bikes = 0 THEN 1 ELSE 0 END), 1) AS empty_pct,
    ROUND(AVG(bikes), 1) AS avg_bikes
FROM weekday_bikes
GROUP BY hour
ORDER BY hour;

-- Where: one row per station, 6 a.m. to midnight
CREATE OR REPLACE TABLE station_summary AS
SELECT
    station_id,
    ANY_VALUE(district) AS district,
    ANY_VALUE(docks) AS docks,
    ANY_VALUE(rentals) AS rentals,
    COUNT(*) AS hours_checked,
    SUM(CASE WHEN bikes = 0 THEN 1 ELSE 0 END) AS empty_hours,
    100.0 * AVG(CASE WHEN bikes = 0 THEN 1 ELSE 0 END) AS empty_pct,
    100.0 * AVG(CASE WHEN bikes = 0 THEN 1 ELSE 0 END) FILTER (WHERE hour BETWEEN 9 AND 12) AS late_morning_empty_pct,
    100.0 * AVG(CASE WHEN bikes = 0 THEN 1 ELSE 0 END) FILTER (WHERE hour BETWEEN 17 AND 20) AS evening_empty_pct,
    AVG(bikes) AS avg_bikes
FROM weekday_bikes
WHERE hour BETWEEN 6 AND 23
GROUP BY station_id;

-- How concentrated is the problem?
SELECT
    CASE
        WHEN empty_pct = 0 THEN '1. Never empty'
        WHEN empty_pct < 10 THEN '2. Under 10%'
        WHEN empty_pct < 25 THEN '3. 10-25%'
        WHEN empty_pct < 50 THEN '4. 25-50%'
        ELSE '5. 50% or more'
    END AS how_often_empty,
    COUNT(*) AS stations,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_stations,
    ROUND(100.0 * SUM(empty_hours) / SUM(SUM(empty_hours)) OVER (), 1) AS pct_of_empty_hours,
    ROUND(AVG(rentals)) AS avg_monthly_rentals
FROM station_summary
GROUP BY how_often_empty
ORDER BY how_often_empty;

-- Rank stations by estimated missed rentals.
-- missed = rentals x empty share / share of time with bikes (an upper limit)
CREATE OR REPLACE TABLE priority AS
SELECT
    *,
    rentals * empty_pct / (100 - empty_pct) AS est_missed_rentals,
    ROW_NUMBER() OVER (ORDER BY rentals * empty_pct / (100 - empty_pct) DESC, station_id) AS priority_rank
FROM station_summary
WHERE empty_pct < 100;

-- Total estimate and the share held by the top 100 and top 300
SELECT
    COUNT(*) AS stations,
    ROUND(SUM(est_missed_rentals)) AS est_missed,
    ROUND(100.0 * SUM(est_missed_rentals) / SUM(rentals), 1) AS missed_pct_of_rentals,
    ROUND(100.0 * SUM(est_missed_rentals) FILTER (WHERE priority_rank <= 100) / SUM(est_missed_rentals), 1) AS top_100_share,
    ROUND(100.0 * SUM(est_missed_rentals) FILTER (WHERE priority_rank <= 300) / SUM(est_missed_rentals), 1) AS top_300_share
FROM priority;

-- By district
SELECT
    district,
    COUNT(*) AS stations,
    ROUND(100.0 * SUM(empty_hours) / SUM(hours_checked), 1) AS empty_pct,
    ROUND(SUM(est_missed_rentals)) AS est_missed,
    COUNT(*) FILTER (WHERE priority_rank <= 100) AS top_100_stations
FROM priority
GROUP BY district
ORDER BY est_missed DESC;
