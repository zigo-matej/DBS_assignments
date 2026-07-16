WITH first_ba AS (SELECT DISTINCT route_id,
                                  MIN(route_stops.stop_order) first_stop-- find rides with bratislava staation and stop order of first bratislava station
                  FROM route_stops
                           JOIN stations ON stations.id = route_stops.station_id
                  WHERE stations.name LIKE 'Bratislava%'
                  GROUP BY route_stops.route_id
                  ORDER BY route_stops.route_id)
SELECT DISTINCT stations.name                              AS destination,
                COUNT(*) OVER (PARTITION BY stations.name) AS routes_count-- count rows for each station
FROM first_ba
         JOIN route_stops ON route_stops.route_id = first_ba.route_id--join again with route stops
         JOIN stations ON stations.id = route_stops.station_id
WHERE route_stops.stop_order > first_stop
  AND stations.name NOT LIKE 'Bratislava%'--stop is later than first ba and ignore ba stations
ORDER BY routes_count DESC, destination ASC
