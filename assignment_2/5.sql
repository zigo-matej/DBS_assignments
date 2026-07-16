WITH train_series AS ( -- select series and dates
    SELECT DISTINCT train_number,--count the series length
                    COUNT(*) OVER (PARTITION BY train_number, part )  series_length,
                    MIN(date) OVER (PARTITION BY train_number, part ) AS  from_date,
                    MAX(date) OVER (PARTITION BY train_number, part ) AS  to_date
    FROM (SELECT t.*,
                 SUM(CASE WHEN previous_status != 'cancelled' THEN 0 ELSE 1 END)--split up by continuous parts
                 OVER (PARTITION BY train_number ORDER BY date) AS part
          FROM (SELECT DISTINCT routes.train_number,
                                rides.date,
                                LAG(status) OVER (PARTITION BY train_number ORDER BY date ASC) AS previous_status
                FROM routes
                         JOIN rides on rides.route_id = routes.id) t) t
    GROUP BY train_number, date, part),
     max_per_trains AS (-- select train nuymber and its max series length
         SELECT train_number, MAX(series_length) max_length
         FROM train_series
         GROUP BY train_number)
SELECT train_series.*
FROM train_series -- join together only on max series
         JOIN max_per_trains ON train_series.train_number = max_per_trains.train_number
    AND train_series.series_length = max_per_trains.max_length
ORDER BY series_length DESC, train_series.train_number ASC, from_date ASC;
