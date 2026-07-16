SELECT DISTINCT customer,
                COUNT(*)         month_count,
                MIN(spent_month) min_monthly_spent,
                MAX(spent_month) max_monthly_spent
FROM (SELECT *,
             COUNT(CASE WHEN spent_month > spent_prev THEN 1 END)
             OVER (PARTITION BY customer ORDER BY month ASC),
             RANK() OVER (PARTITION BY customer ORDER BY month ASC) -
             COUNT(CASE WHEN spent_month > spent_prev THEN 1 END)
             OVER (PARTITION BY customer ORDER BY month ASC) diff
      FROM (SELECT *, LAG(spent_month) OVER (PARTITION BY customer ORDER BY month ASC ) spent_prev
            FROM (SELECT DISTINCT first_name || ' ' || last_name                                                       customer,
                                  SUM(t.price)
                                  OVER (PARTITION BY first_name || ' ' || last_name, to_char(purchased_at, 'YYYY-MM')) spent_month,
                                  to_char(purchased_at, 'YYYY--MM') AS                                                 month
                  FROM customers
                           JOIN tickets t ON customers.id = t.customer_id
                  WHERE status = 'paid'
                  ORDER BY customer) t) t) t
GROUP BY customer
HAVING MAX(diff) = 1
   AND COUNT(*) >= 3
ORDER BY month_count DESC, max_monthly_spent DESC, customer ASC;