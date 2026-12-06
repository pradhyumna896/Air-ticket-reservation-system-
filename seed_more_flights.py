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

def seed_more_flights():
    conn = get_db_connection()
    cur = conn.cursor()
    
    # Get all airports
    cur.execute("SELECT airport_id, airport_code FROM airports")
    airports = cur.fetchall()
    
    # Get all airlines
    cur.execute("SELECT airline_id, airline_code FROM airlines")
    airlines = cur.fetchall()
    
    # Generate flights for next 30 days
    start_date = datetime.now().date()
    
    flights_added = 0
    flight_number_counter = 1000
    
    for day_offset in range(30):
        flight_date = start_date + timedelta(days=day_offset)
        
        # For each airport, create 2 departing flights to random other airports
        for dep_airport in airports:
            dep_id, dep_code = dep_airport
            
            # Pick 3 random destinations that are not the departure
            destinations = random.sample([a for a in airports if a[0] != dep_id], 3)
            
            for arr_airport in destinations:
                arr_id, arr_code = arr_airport
                
                airline_id, airline_code = random.choice(airlines)
                
                flight_num = f"{airline_code}-{flight_number_counter}"
                flight_number_counter += 1
                
                # Random time between 6 AM and 8 PM
                hour = random.randint(6, 20)
                minute = random.choice([0, 15, 30, 45])
                dep_time = f"{hour:02d}:{minute:02d}:00"
                
                # Arrival time 2 hours later
                arr_hour = (hour + 2) % 24
                arr_time = f"{arr_hour:02d}:{minute:02d}:00"
                
                price = random.randint(30, 150) * 100.0  # 3000 to 15000
                total_seats = random.choice([120, 150, 180])
                available_seats = random.randint(1, total_seats)  # Sometimes full, sometimes empty
                
                try:
                    cur.execute("""
                        INSERT INTO flights (flight_number, airline_id, departure_airport_id, arrival_airport_id, departure_time, arrival_time, flight_date, base_price, total_seats, available_seats, status)
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, 'SCHEDULED')
                    """, (flight_num, airline_id, dep_id, arr_id, dep_time, arr_time, flight_date, price, total_seats, available_seats))
                    flights_added += 1
                except Exception as e:
                    # Ignore duplicate flight numbers if they happen
                    conn.rollback()
                    continue
                    
    conn.commit()
    cur.close()
    conn.close()
    print(f"Successfully added {flights_added} flights across all cities for the next 30 days!")

if __name__ == "__main__":
    seed_more_flights()
