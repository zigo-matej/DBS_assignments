WITH summed AS (--sum the paid tickets for each day 
    SELECT 
        to_char(purchased_at, 'YYYY-MM-DD') AS day,--format date
        SUM(price) AS daily_revenue
    FROM tickets
    WHERE status = 'paid'
    GROUP BY day
)
SELECT --window function to sum 
    day,
    CAST(daily_revenue AS decimal(6,2)),
    CAST(SUM(daily_revenue)OVER (ORDER BY day ASC)AS decimal(8,2)) AS cumulative_revenue
FROM summed
ORDER BY day ASC;
