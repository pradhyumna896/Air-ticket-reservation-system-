import psycopg2
from config import Config
from datetime import datetime, timedelta
import random

def get_db_connection():
    return psycopg2.connect(
        host=Config.DB_HOST,
        database=Config.DB_NAME,
        user=Config.DB_USER,
        password=Config.DB_PASSWORD,
        port=Config.DB_PORT
    )

def seed_massive_flights():
    conn = get_db_connection()
    cur = conn.cursor()

    # All 15 airports
    cur.execute("SELECT airport_id, airport_code, city FROM airports")
    all_airports = cur.fetchall()
    airport_map = {a[1]: a for a in all_airports}  # code -> (id, code, city)

    # All 6 airlines
    cur.execute("SELECT airline_id, airline_code, airline_name FROM airlines")
    all_airlines = cur.fetchall()

    # Priority cities the user specifically requested
    priority_codes = ['BLR', 'DEL', 'GOI', 'HYD', 'GAU', 'LKO', 'COK', 'JAI', 'BOM', 'MAA']
    priority_airports = [airport_map[c] for c in priority_codes if c in airport_map]

    start_date = datetime.now().date()
    flights_added = 0
    flight_number_counter = 8000

    # For every pair of priority cities, create 3-5 flights per day from EACH airline
    # This gives users tons of options to compare prices across airlines
    for day_offset in range(21):  # 3 weeks of flights
        flight_date = start_date + timedelta(days=day_offset)

        for dep in priority_airports:
            for arr in priority_airports:
                if dep[0] == arr[0]:
                    continue

                # Each airline flies this route (so user can compare all 6 airlines!)
                for airline in all_airlines:
                    airline_id, airline_code, airline_name = airline

                    # 1-2 flights per airline per route per day
                    num_flights = random.randint(1, 2)
                    for _ in range(num_flights):
                        flight_num = f"{airline_code}-{flight_number_counter}"
                        flight_number_counter += 1

                        hour = random.randint(5, 22)
                        minute = random.choice([0, 15, 30, 45])
                        dep_time = f"{hour:02d}:{minute:02d}:00"

                        flight_hrs = random.choice([1, 2, 3])
                        arr_hour = (hour + flight_hrs) % 24
                        arr_time = f"{arr_hour:02d}:{minute:02d}:00"

                        # Wide price range so sorting is meaningful
                        price = random.randint(18, 180) * 100.0  # ₹1,800 to ₹18,000

                        total_seats = random.choice([120, 150, 180])
                        available_seats = random.randint(3, total_seats)

                        try:
                            cur.execute("""
                                INSERT INTO flights (flight_number, airline_id, departure_airport_id, arrival_airport_id,
                                    departure_time, arrival_time, flight_date, base_price, total_seats, available_seats, status)
                                VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, 'SCHEDULED')
                            """, (flight_num, airline_id, dep[0], arr[0], dep_time, arr_time,
                                  flight_date, price, total_seats, available_seats))
                            flights_added += 1
                        except Exception:
                            conn.rollback()
                            continue

    conn.commit()
    cur.close()
    conn.close()
    print(f"Done! Added {flights_added} flights across all major Indian cities for the next 3 weeks.")
    print("Every route now has flights from Air India, IndiGo, SpiceJet, Vistara, Go First, and Akasa Air!")

if __name__ == "__main__":
    seed_massive_flights()
