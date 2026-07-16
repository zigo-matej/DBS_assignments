--PROCES 1 TOP 10 premietanych filmov s najlepsim mesiacom
WITH tickets_c AS (SELECT p.film_id f_id,
                          date_trunc('month', p.datum_cas)
                                    mesiac,
                          COUNT(*) OVER (PARTITION BY p.film_id) total_count,
                          COUNT(*) OVER (PARTITION BY p.film_id, date_trunc('month', p.datum_cas)) mesacny_divaci
                   FROM listok l
                            JOIN rezervacia r ON l.rezervacia_id = r.id
                            JOIN premietanie p ON r.premietanie_id = p.id
                   WHERE l.stav = 'pouzity'),
     ranked AS (SELECT f_id,
                       mesacny_divaci,
                       mesiac,
                       total_count,
                       RANK() OVER (PARTITION BY f_id ORDER BY mesacny_divaci DESC) rank_m
                FROM tickets_c)
SELECT DISTINCT f.nazov          film_nazov,
                total_count    celkovo_divakov,
                mesacny_divaci pocet_divakov_mesiac,
                to_char(mesiac, 'YYYY-MM') najlepsi_mesiac
FROM ranked
         JOIN film f ON f.id = ranked.f_id
WHERE rank_m = 1
ORDER BY total_count DESC, pocet_divakov_mesiac DESC
LIMIT 10;

-------------------------------------------------------------------------------