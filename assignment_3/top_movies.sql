EXPLAIN (ANALYZE, BUFFERS)
WITH tickets_c AS (
            SELECT p.film_id                                                                       f_id,
                          date_trunc('month', p.datum_cas)                                         mesiac,
                          COUNT(*) OVER (PARTITION BY p.film_id)                                   total_count,
                          COUNT(*) OVER (PARTITION BY p.film_id, date_trunc('month', p.datum_cas)) mesacny_divaci
                   FROM listok l
                            JOIN rezervacia r ON l.rezervacia_id = r.id
                            JOIN premietanie p ON r.premietanie_id = p.id
                   WHERE l.stav = 'pouzity'),
     ranked AS (SELECT f_id,
                       mesacny_divaci,
                       mesiac,
                       total_count,
                       ROW_NUMBER() OVER (PARTITION BY f_id ORDER BY mesacny_divaci DESC) rank_m
                FROM tickets_c)
SELECT DISTINCT f.nazov                    film_nazov,
                total_count                celkovo_divakov,
                mesacny_divaci             pocet_divakov_mesiac,
                to_char(mesiac, 'YYYY-MM') najlepsi_mesiac
FROM ranked
         JOIN film f ON f.id = ranked.f_id
WHERE rank_m = 1
ORDER BY total_count DESC, pocet_divakov_mesiac DESC
LIMIT 10;

--PROCES 2 Vytvorenie rezervacie zakaznikom online
WITH seat_prices AS (
    SELECT sed.sedadlo_id,
           prem.cena_zaklad * (CASE WHEN s.typ = 'vip' THEN 1.3 ELSE 1.0 END) AS cena
    FROM (VALUES (497), (496), (577)) AS sed(sedadlo_id)
             JOIN sedadlo s ON s.id = sed.sedadlo_id
             JOIN premietanie prem ON prem.id = 156
),
     nova_rezervacia AS (
         INSERT INTO rezervacia (pouzivatel_id, premietanie_id, celkova_cena, stav)
             VALUES (42, 156, (SELECT SUM(cena) FROM seat_prices), 'nova')
             RETURNING id, celkova_cena
     ),
     inserted_listky AS (
         INSERT INTO listok (rezervacia_id, sedadlo_id, cena, stav, qr_kod)
             SELECT nr.id, sp.sedadlo_id, sp.cena,
                    'rezervovany', 'QR_' || md5(random()::text)
             FROM nova_rezervacia nr
                      CROSS JOIN seat_prices sp
             RETURNING rezervacia_id, cena, qr_kod
     )
SELECT nr.id AS rezervacia_id, nr.celkova_cena,
       COUNT(il.qr_kod) AS pocet_listkov,
       string_agg(il.qr_kod, ', ') AS qr_kody
FROM nova_rezervacia nr
         JOIN inserted_listky il ON il.rezervacia_id = nr.id
GROUP BY nr.id, nr.celkova_cena;

----------------------------------------------------------------


CREATE INDEX film_datum ON premietanie (film_id, date_trunc('month', datum_cas));
DROP INDEX film_datum;

SELECT *
    FROM listok l
         JOIN rezervacia r ON l.rezervacia_id = r.id
         JOIN premietanie p ON r.premietanie_id = p.id
         JOIN film f ON p.film_id = f.id
WHERE f.nazov = 'Secured content-based structure';

EXPLAIN (ANALYSE, BUFFERS )
SELECT *
FROM rezervacia
WHERE pouzivatel_id = 35;

CREATE INDEX p_id_hash ON rezervacia USING HASH(pouzivatel_id);
DROP INDEX p_id_hash;

EXPLAIN(ANALYSE , BUFFERS )
SELECT p.*, f.nazov
FROM premietanie p
JOIN film f ON p.film_id = f.id
WHERE film_id = 35 and datum_cas > CURRENT_TIMESTAMP
ORDER BY film_id, datum_cas;

CREATE INDEX film_datum ON premietanie USING btree(film_id, datum_cas);
DROP INDEX film_datum



