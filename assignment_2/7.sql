SELECT DISTINCT *, ROUND(CAST(sold AS numeric) / CAST(capacity AS numeric) * 100, 2) usage_percentage
FROM (SELECT r.train_number,
             rides.date,
             rw.position,
             wagon_t.name                                              railcar_type,
             wagon_t.seat_count                                        capacity,
             COUNT(CASE WHEN t.status IN ('paid', 'used') THEN 1 END) OVER (PARTITION BY train_number, date, position)  sold
      FROM rides
               JOIN routes r ON r.id = rides.route_id
               JOIN ride_wagons rw ON rw.ride_id = rides.id
               JOIN wagons w ON w.id = rw.wagon_id
               JOIN wagon_types wagon_t ON wagon_t.id = w.wagon_type_id
               LEFT JOIN tickets t ON t.ride_id = rides.id AND t.wagon_position = rw.position
      WHERE wagon_t.category = 'passenger'
        ) t

ORDER BY usage_percentage DESC, train_number ASC, railcar_type ASC, date ASC, position ASC;


