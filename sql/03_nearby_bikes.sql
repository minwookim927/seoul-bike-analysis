-- 03. Were there bikes nearby, and where could bikes come from?

-- Donor stations: at least 8 bikes about 90% of the time, 6 a.m. to midnight
CREATE OR REPLACE TABLE donors AS
SELECT
    station_id,
    quantile_cont(bikes, 0.1) AS usual_minimum
FROM weekday_bikes
WHERE hour BETWEEN 6 AND 23
GROUP BY station_id
HAVING quantile_cont(bikes, 0.1) >= 8;

-- Nearest donor for each top-100 station (straight-line distance, haversine formula)
CREATE OR REPLACE TABLE moves AS
SELECT
    p.priority_rank,
    p.station_id AS to_id,
    a.station_name AS to_station,
    p.district,
    ROUND(p.empty_pct, 1) AS empty_pct,
    ROUND(p.est_missed_rentals) AS est_missed,
    d.station_id AS from_id,
    b.station_name AS from_station,
    d.usual_minimum,
    ROUND(6371000 * 2 * asin(sqrt(
        pow(sin(radians(b.lat - a.lat) / 2), 2)
        + cos(radians(a.lat)) * cos(radians(b.lat)) * pow(sin(radians(b.lon - a.lon) / 2), 2)
    ))) AS distance_m
FROM priority p
JOIN stations a ON p.station_id = a.station_id
CROSS JOIN donors d
JOIN stations b ON d.station_id = b.station_id
WHERE p.priority_rank <= 100
QUALIFY ROW_NUMBER() OVER (PARTITION BY p.station_id ORDER BY distance_m, d.station_id) = 1;

SELECT
    (SELECT COUNT(*) FROM donors) AS donor_stations,
    COUNT(*) AS priority_stations,
    COUNT(*) FILTER (WHERE distance_m <= 500) AS within_500m,
    COUNT(*) FILTER (WHERE distance_m <= 1000) AS within_1km,
    MEDIAN(distance_m) AS median_distance_m,
    COUNT(DISTINCT from_id) AS different_donors
FROM moves;

-- All stations within 500 m of each top-100 station
CREATE OR REPLACE TABLE nearby AS
SELECT
    p.station_id,
    b.station_id AS neighbor_id
FROM priority p
JOIN stations a ON p.station_id = a.station_id
JOIN stations b ON a.station_id <> b.station_id
WHERE p.priority_rank <= 100
  AND 6371000 * 2 * asin(sqrt(
        pow(sin(radians(b.lat - a.lat) / 2), 2)
        + cos(radians(a.lat)) * cos(radians(b.lat)) * pow(sin(radians(b.lon - a.lon) / 2), 2)
      )) <= 500;

-- How many bikes were within 500 m at the same hour that a top-100 station was empty?
WITH empty_moments AS (
    SELECT w.station_id, w.date, w.hour
    FROM weekday_bikes w
    JOIN priority p ON w.station_id = p.station_id
    WHERE p.priority_rank <= 100 AND w.bikes = 0 AND w.hour BETWEEN 6 AND 23
),
with_nearby AS (
    SELECT e.station_id, e.date, e.hour, COALESCE(SUM(w.bikes), 0) AS bikes_nearby
    FROM empty_moments e
    LEFT JOIN nearby n ON e.station_id = n.station_id
    LEFT JOIN weekday_bikes w ON w.station_id = n.neighbor_id AND w.date = e.date AND w.hour = e.hour
    GROUP BY e.station_id, e.date, e.hour
)
SELECT
    COUNT(*) AS empty_moments,
    ROUND(100.0 * AVG(CASE WHEN bikes_nearby = 0 THEN 1 ELSE 0 END), 1) AS none_nearby_pct,
    ROUND(100.0 * AVG(CASE WHEN bikes_nearby BETWEEN 1 AND 9 THEN 1 ELSE 0 END), 1) AS few_nearby_pct,
    ROUND(100.0 * AVG(CASE WHEN bikes_nearby >= 10 THEN 1 ELSE 0 END), 1) AS ten_plus_nearby_pct,
    MEDIAN(bikes_nearby) AS median_bikes_nearby
FROM with_nearby;

-- Bikes per 100 docks by district
SELECT
    p.district,
    COUNT(*) FILTER (WHERE p.priority_rank <= 100) AS top_100_stations,
    COUNT(d.station_id) AS donor_stations,
    ROUND(100.0 * SUM(p.avg_bikes) / SUM(p.docks), 0) AS bikes_per_100_docks
FROM priority p
LEFT JOIN donors d ON p.station_id = d.station_id
GROUP BY p.district
ORDER BY bikes_per_100_docks;
