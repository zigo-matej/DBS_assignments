SELECT month, ROUND(avg_price, 2), ROUND(previous_month_avg, 2),
         ROUND(precise_change, 2) change_percentage
FROM (SELECT DISTINCT to_char(purchased_at, 'YYYY-MM') AS month,
		AVG(price) AS avg_price,
		LAG(AVG(price)) OVER(ORDER BY to_char(purchased_at, 'YYYY-MM') ) AS previous_month_avg,
        (AVG(price) / LAG(AVG(PRICE))  OVER(ORDER BY to_char(purchased_at, 'YYYY-MM') ) - 1.00) * 100 AS precise_change-- -1 bc the result will be 1,26 but the change is only +26%
	FROM tickets
	WHERE status = 'paid'
	GROUP BY month
    ORDER BY month
) months
ORDER BY month