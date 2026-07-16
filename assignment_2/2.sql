SELECT
    routes.train_number AS train_number,
    rides.date, 
    stations.name AS station, 
    ride_stops.departure_delay_min AS departure_delay,
    ride_stops.departure_delay_min - LAG(ride_stops.departure_delay_min) 
        OVER(PARTITION BY rides.id ORDER BY route_stops.stop_order) AS delay_change
FROM rides
JOIN routes ON routes.id = rides.route_id
LEFT JOIN ride_stops ON rides.id = ride_stops.ride_id
JOIN stations ON stations.id = ride_stops.station_id
JOIN route_stops ON route_stops.station_id = ride_stops.station_id 
                AND route_stops.route_id = rides.route_id
WHERE rides.status IN ('completed', 'delayed') AND train_number = '{{train_number}}'
ORDER BY date ASC, ride_stops.stop_order