-- 04. Check the October ranking on November data, then export results for Power BI

-- Were the same 100 stations still a problem a month later?
CREATE OR REPLACE TABLE november_check AS
SELECT
    CASE WHEN p.priority_rank <= 100 THEN 'Top 100' ELSE 'Other stations' END AS station_group,
    COUNT(DISTINCT b.station_id) AS stations,
    ROUND(100.0 * AVG(CASE WHEN b.bikes = 0 THEN 1 ELSE 0 END), 1) AS november_empty_pct
FROM bikes b
JOIN priority p ON b.station_id = p.station_id
WHERE b.date BETWEEN '2025-11-01' AND '2025-11-30'
  AND isodow(b.date) <= 5
  AND b.hour BETWEEN 6 AND 23
GROUP BY station_group;

SELECT * FROM november_check;

COPY (
    SELECT hour, 100.0 * AVG(CASE WHEN bikes = 0 THEN 1 ELSE 0 END) AS empty_pct, AVG(bikes) AS avg_bikes
    FROM weekday_bikes
    GROUP BY hour
    ORDER BY hour
) TO 'data/hourly.csv' (HEADER);

COPY (
    SELECT p.*, s.station_name, s.lat, s.lon, d.usual_minimum,
           m.from_id, m.from_station, m.distance_m
    FROM priority p
    JOIN stations s ON p.station_id = s.station_id
    LEFT JOIN donors d ON p.station_id = d.station_id
    LEFT JOIN moves m ON p.station_id = m.to_id
    ORDER BY p.priority_rank
) TO 'data/station_results.csv' (HEADER);

COPY november_check TO 'data/november_check.csv' (HEADER);
