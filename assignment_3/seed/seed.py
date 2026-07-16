import random
from datetime import datetime, timedelta
from faker import Faker
import psycopg2


fake = Faker('sk_SK')
Faker.seed(0)
random.seed(0)


DB_PARAMS = {
    'dbname': 'test',
    'user': "postgres",
    'password': "qivca5-tYgjev-puzrut", #dopln svoje heslo 
    'host': '127.0.0.1',
    'port': '5432'
}

NUM_USERS = 500
NUM_GENRES = 15
NUM_FILMS = 120
NUM_SALAS = 8
NUM_SEATS_PER_SALA = 120
NUM_SCREENINGS = 800
NUM_RESERVATIONS = 4500

conn = psycopg2.connect(**DB_PARAMS)
cur = conn.cursor()

def reset_db():
    with open('schema.sql', 'r', encoding='utf-8') as f:
        cur.execute(f.read())
    conn.commit()
    print("Schema recreated.")
    
print("trying to reset db")
reset_db()

print("Seeding genres...")
genres = ["Akčný", "Komédia", "Dráma", "Horor", 
        "Sci-Fi", "Fantasy", "Romantický", "Dokumentárny", 
        "Krimi", "Dobrodružný", "Historický", "Vojnový"]

for nazov in genres:
    cur.execute("INSERT INTO zaner (nazov) VALUES (%s) ON CONFLICT DO NOTHING;", (nazov,))
conn.commit()


print("Seeding films...")
film_data = []
for _ in range(NUM_FILMS):
    nazov = fake.catch_phrase()[:180] if random.random() > 0.3 else fake.sentence(nb_words=3)[:180]
    rok = random.randint(1990, 2026)
    dlzka = random.randint(80, 180)
    fake2 = Faker('cz_CZ')
    popis = fake2.paragraph(nb_sentences=4)
    zaner_id = random.randint(1, len(genres))

    film_data.append((nazov, dlzka, popis, rok, zaner_id))

cur.executemany("""
    INSERT INTO film (nazov,  dlzka_min, popis, rok, zaner_id)
    VALUES (%s, %s, %s, %s, %s)
""", film_data)
conn.commit()


print("Seeding halls and seats...")
sala_data = []
for i in range(1, NUM_SALAS + 1):
    nazov = f"Sála {i}" if i <= 5 else fake.word().capitalize() + " Hall"
    kapacita = NUM_SEATS_PER_SALA + random.randint(-20, 40)
    typ = random.choice(['2D', '3D', 'IMAX', '4DX'])
    sala_data.append((nazov, kapacita, typ))

sala_ids = []

for sala in sala_data:
    cur.execute(
        "INSERT INTO sala (nazov, kapacita, typ_projekcie) VALUES (%s, %s, %s) RETURNING id;",
        sala
    )
    sala_ids.append(cur.fetchone()[0])

conn.commit()

seat_data = []
for sala_id in sala_ids:
    rows = ['A','B','C','D','E','F','G','H','I','J','K','L'][:random.randint(8,12)]
    for rad in rows:
        for cislo in range(1, 15):
            if random.random() < 0.92:
                typ = 'vip' if random.random() < 0.15 else 'standard'
                seat_data.append((sala_id, rad, cislo, typ))

cur.executemany("""
    INSERT INTO sedadlo (sala_id, rad, cislo, typ)
    VALUES (%s, %s, %s, %s)
""", seat_data)
conn.commit()
print(f"Created {len(seat_data)} seats.")


print("Seeding users...")
user_data = []
for _ in range(NUM_USERS):
    meno = fake.first_name()
    priezvisko = fake.last_name()
    email = f"{meno.lower()}.{priezvisko.lower()}@{fake.free_email_domain()}"
    heslo_hash = fake.sha256()
    kredity = random.randint(0, 250)
    rola = 'zakaznik' if random.random() < 0.92 else random.choice(['pracovnik', 'manazer'])

    user_data.append((email, heslo_hash, meno, priezvisko, kredity, rola))

cur.executemany("""
    INSERT INTO pouzivatel (email, heslo_hash, meno, priezvisko, kredity, rola)
    VALUES (%s, %s, %s, %s, %s, %s)
""", user_data)
conn.commit()


print("Seeding screenings...")
screening_data = []
start_date = datetime.now() - timedelta(days=30)

for _ in range(NUM_SCREENINGS):
    film_id = random.randint(1, NUM_FILMS)
    sala_id = random.choice(sala_ids)
    datum_cas = start_date + timedelta(
        days=random.randint(0, 90),
        hours=random.randint(9, 23),
        minutes=random.choice([0, 15, 30, 45])
    )
    cena = round(random.uniform(7.5, 18.9), 2)

    screening_data.append((film_id, sala_id, datum_cas, cena))

cur.executemany("""
    INSERT INTO premietanie (film_id, sala_id, datum_cas, cena_zaklad)
    VALUES (%s, %s, %s, %s)
""", screening_data)
conn.commit()


print("Seeding reservations and tickets ...")
user_ids = list(range(1, NUM_USERS + 1))
screening_ids = []

cur.execute("SELECT id FROM premietanie;")
screening_ids = [row[0] for row in cur.fetchall()]

reservation_data = []
ticket_data = []

for _ in range(NUM_RESERVATIONS):
    pouzivatel_id = random.choice(user_ids)
    premietanie_id = random.choice(screening_ids)
    
    cur.execute("""
        SELECT s.id FROM sedadlo s 
        WHERE s.sala_id = (SELECT sala_id FROM premietanie WHERE id = %s)
        ORDER BY random() LIMIT %s
    """, (premietanie_id, random.randint(1, 6)))
    seat_ids = [row[0] for row in cur.fetchall()]

    if not seat_ids:
        continue

    celkova_cena = 0.0
    stav_rez = random.choices(['nova', 'potvrdena', 'zaplatena', 'zrusena'], weights=[10, 30, 50, 10])[0]

    cur.execute("""
        INSERT INTO rezervacia (pouzivatel_id, premietanie_id, celkova_cena, stav)
        VALUES (%s, %s, 0, %s) RETURNING id
    """, (pouzivatel_id, premietanie_id, stav_rez))
    rezervacia_id = cur.fetchone()[0]

    for sedadlo_id in seat_ids:
        cena = round(random.uniform(8.5, 19.9), 2)
        celkova_cena += cena
        stav_listok = 'zruseny' if stav_rez == 'zrusena' else random.choice(['rezervovany', 'zaplateny', 'pouzity'])
        qr = fake.uuid4()[:20]

        ticket_data.append((rezervacia_id, sedadlo_id, cena, stav_listok, qr))

    cur.execute("UPDATE rezervacia SET celkova_cena = %s WHERE id = %s", (round(celkova_cena, 2), rezervacia_id))

    if stav_rez in ('zaplatena', 'potvrdena') and random.random() < 0.8:
        cur.execute("""
            INSERT INTO platba (rezervacia_id, cislo_platby, stav)
            VALUES (%s, %s, 'zaplatena')
        """, (rezervacia_id, fake.credit_card_number()[:20]))

conn.commit()

cur.executemany("""
    INSERT INTO listok (rezervacia_id, sedadlo_id, cena, stav, qr_kod)
    VALUES (%s, %s, %s, %s, %s)
""", ticket_data)
conn.commit()

print("SEED COMPLETED")
tables = ['zaner', 'film', 'sala', 'sedadlo', 'premietanie', 'pouzivatel', 'rezervacia', 'listok', 'platba']
for t in tables:
    cur.execute(f"SELECT COUNT(*) FROM {t}")
    count = cur.fetchone()[0]
    print(f"{t:12}: {count:6,} records")

cur.close()
conn.close()
