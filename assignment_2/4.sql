SELECT first_name, last_name, count_1_class, count_2_class
FROM (
SELECT DISTINCT customers.first_name, customers.last_name,
	COUNT(CASE WHEN tickets.class = 1 THEN 1 ELSE NULL END) OVER(PARTITION BY customers.id) AS count_1_class,
	COUNT(CASE WHEN tickets.class = 2 THEN 1 ELSE NULL END) OVER(PARTITION BY customers.id) AS count_2_class
FROM customers
JOIN tickets on tickets.customer_id = customers.id
WHERE tickets.status = 'paid'
) paid
WHERE count_1_class > 0
	AND count_2_class > 0
ORDER BY last_name COLLATE "unicode" ASC , first_name COLLATE "unicode" ASC


