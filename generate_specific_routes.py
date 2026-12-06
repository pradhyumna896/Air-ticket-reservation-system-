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

def generate_specific_routes():
    conn = get_db_connection()
    cur = conn.cursor()
    
    # Specific airports requested
    requested_codes = ['BLR', 'GOI', 'GAU', 'HYD', 'JAI', 'COK']
    
    cur.execute("SELECT airport_id, airport_code FROM airports WHERE airport_code IN %s", (tuple(requested_codes),))
    target_airports = cur.fetchall()
    
    cur.execute("SELECT airline_id, airline_code FROM airlines")
    airlines = cur.fetchall()
    
    start_date = datetime.now().date()
    flights_added = 0
    flight_number_counter = 5000
    
    # We want a high density of flights between these specific pairs to allow good sorting
    for day_offset in range(15):
        flight_date = start_date + timedelta(days=day_offset)
        
        for dep_airport in target_airports:
            for arr_airport in target_airports:
                if dep_airport[0] == arr_airport[0]:
                    continue
                
                # Generate 2-4 flights per specific route pair per day!
                num_flights = random.randint(2, 4)
                for _ in range(num_flights):
                    airline_id, airline_code = random.choice(airlines)
                    flight_num = f"{airline_code}-{flight_number_counter}"
                    flight_number_counter += 1
                    
                    hour = random.randint(5, 22)
                    minute = random.choice([0, 15, 30, 45])
                    dep_time = f"{hour:02d}:{minute:02d}:00"
                    
                    arr_hour = (hour + random.randint(1, 3)) % 24
                    arr_time = f"{arr_hour:02d}:{minute:02d}:00"
                    
                    # Very wide range of prices for sorting demonstration (₹2,000 to ₹15,000)
                    price = random.randint(20, 150) * 100.0  
                    total_seats = random.choice([120, 150, 180])
                    available_seats = random.randint(1, total_seats)
                    
                    try:
                        cur.execute("""
                            INSERT INTO flights (flight_number, airline_id, departure_airport_id, arrival_airport_id, departure_time, arrival_time, flight_date, base_price, total_seats, available_seats, status)
                            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, 'SCHEDULED')
                        """, (flight_num, airline_id, dep_airport[0], arr_airport[0], dep_time, arr_time, flight_date, price, total_seats, available_seats))
                        flights_added += 1
                    except Exception:
                        conn.rollback()
                        continue
                        
    conn.commit()
    cur.close()
    conn.close()
    print(f"Successfully added {flights_added} targeted flights for the requested routes!")

if __name__ == "__main__":
    generate_specific_routes()
