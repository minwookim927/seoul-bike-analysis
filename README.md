# Seoul Bike: Where and When Do Stations Run Empty?

Seoul's public bike system, Ttareungyi, has about 2,800 stations. On weekdays, stations had no bikes 9.2% of the time. Which stations should the city fix first, and how?

This project uses 6 million rows of hourly public data to find the 100 stations to start with, explain where the bikes are instead, and suggest what to test.

**Tools:** SQL (DuckDB), Power BI, PowerPoint

## Key findings

1. **The problem is concentrated.** 10% of stations account for 40% of all empty hours.
2. **100 stations come first.** They are 4% of stations but hold 21% of estimated missed rentals. 61 of them are in four eastern districts: Nowon, Songpa, Gwangjin and Gangdong.
3. **Empty does not mean no bikes in the area.** When a top-100 station was empty, there were 10 or more bikes within 500 m 64% of the time.
4. **Bikes sit in the southwest.** Geumcheon holds 200 bikes per 100 docks. Nowon holds 80.
5. **The pattern repeated.** The 100 stations were chosen using October data. In November they were still empty about three times as often as the others (22.9% against 7.5%).

![Map of the top 100 stations](images/01_priority_stations_map.png)

![Bikes per 100 docks by district](images/02_bikes_per_dock_map.png)

![November check](images/03_november_check.png)

## Recommendations

| Action | What to do | How to test it |
|---|---|---|
| **Focus** | Put the 100 stations first on the refill route, starting in Nowon and before 10 a.m. | Empty rate against similar stations left as they are |
| **Guide** | When a station is empty, show the nearest one with bikes in the app | Share of users who rent nearby after seeing it |
| **Rebalance** | Move spare bikes overnight from Geumcheon and Guro to Nowon and Gwangjin | Extra rentals against the cost of each truck trip |

The full story is in [the 14-slide presentation](presentation/Seoul_Bike_Analysis.pptx).

## Dashboard

![Power BI dashboard](dashboard/seoul_bike_dashboard.png)

## Method

1. **Load:** combine three months of hourly station counts with station details and monthly rentals.
2. **Clean:** keep normal weekdays in October. Remove the Oct 3-9 holiday period, stations with fewer than 100 rentals, and stations with no bikes all month. This leaves 2,713 stations.
3. **Measure:** calculate how often each station is empty between 6 a.m. and midnight.
4. **Rank:** estimate missed rentals as `rentals x empty share / share of time with bikes`.
5. **Explain:** check how many bikes were within 500 m at each empty moment, and compare districts.
6. **Test:** apply the October ranking to November.

## Limitations

- Missed rentals (257,000 a month) is an upper limit. It assumes demand stays the same when a station is empty and that nobody walks to another station.
- The causes of empty stations were not studied.
- The ranking was tested on one more month, not a full year.
- Truck and staff costs are not included, and the city's current rebalancing work was not reviewed.

## Repository

```
sql/             Four scripts, run in order
dashboard/       Power BI dashboard image
presentation/    14-slide presentation with speaker notes
images/          Slides shown in this README
documentation/   Data sources, file preparation and assumptions
```

The raw data is not included. See [data sources and assumptions](documentation/Data_Sources_and_Assumptions.md) for the download links and steps.

## About

Independent student project by Minwoo Kim, Schulich School of Business, York University. Not affiliated with the City of Seoul. An AI assistant was used to help write SQL, check figures and draft documents.
