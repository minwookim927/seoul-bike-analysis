# Data Sources and Assumptions

## Sources

Data provided by the Seoul Metropolitan Government through Seoul Open Data Plaza.

| Data | File used | Save as |
|---|---|---|
| [Bikes available by station, hourly (OA-22382)](https://data.seoul.go.kr/dataList/OA-22382/F/1/datasetView.do) | 2025, fourth quarter | `bikes_2510.csv`, `bikes_2511.csv`, `bikes_2512.csv` |
| [Station information (OA-13252)](https://data.seoul.go.kr/dataList/OA-13252/F/1/datasetView.do) | December 2025 | `stations.xlsx` |
| [Monthly usage by station (OA-15249)](https://data.seoul.go.kr/dataList/OA-15249/F/1/datasetView.do) | July to December 2025 | `monthly_usage.csv` |

District lines in the maps: [southkorea/seoul-maps](https://github.com/southkorea/seoul-maps), based on 2013 Statistics Korea boundaries, Apache License 2.0. The lines were moved by about 300 m to match the station coordinates.

## File preparation

The hourly files use Korean CP949 encoding. Convert them to UTF-8 first. If the original files are saved as `data_2510.csv`, `data_2511.csv` and `data_2512.csv`:

```
for m in 2510 2511 2512; do iconv -f CP949 -t UTF-8 data_$m.csv > bikes_$m.csv; done
```

Put all files in a folder called `data`, then run the four SQL scripts in order.

## Data notes

- One install date in the station file is malformed, so all columns are read as text and converted afterwards.
- The 9 a.m. reading is missing for one day in October.
- The source column name means "dock quantity", but the dataset title says "available bikes" and values can be higher than the number of docks. It is treated as the number of bikes.
- A station can hold more bikes than docks because QR bikes can be parked beside it.

## Assumptions

| Item | Choice | Reason |
|---|---|---|
| Hours | 6 a.m. to midnight | Few people ride overnight |
| Minimum use | 100 rentals in October | Removes new, closed or rarely used stations |
| Donor station | At least 8 bikes about 90% of the time | Can lend a few bikes without running out |
| Nearby | 500 m, straight line | A short walk. Real walking distance is longer |
| Missed rentals | Demand is the same when a station is empty | Gives an upper limit, used mainly to rank stations |

Rentals cover the whole month, while the empty share covers weekdays only.
