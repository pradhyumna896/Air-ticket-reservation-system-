from flask import Flask, render_template, request, redirect, url_for, session, flash, jsonify
from config import Config, get_db_connection
from psycopg2.extras import RealDictCursor
import psycopg2
import os
import uuid

app = Flask(__name__)
app.config.from_object(Config)

# ==========================================
# CONFIG: Emergency Quota & Class Multipliers
# ==========================================
EMERGENCY_SEAT_QUOTA = 3
CLASS_MULTIPLIERS = {
    'Economy': 1.0,
    'Business': 2.5,
    'First': 5.0,
}

# ==========================================
# HELPER FUNCTIONS
# ==========================================

def get_current_user():
    """Retrieve the current logged in user from the database."""
    if 'passenger_id' in session:
        try:
            conn = get_db_connection()
            cur = conn.cursor(cursor_factory=RealDictCursor)
            cur.execute("SELECT * FROM passengers WHERE passenger_id = %s", (session['passenger_id'],))
            user = cur.fetchone()
            cur.close()
            conn.close()
            return user
        except Exception as e:
            print(f"Error fetching user: {e}")
    return None

def get_all_cities():
    """Get distinct departure cities from airports table."""
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        cur.execute("SELECT DISTINCT city FROM airports ORDER BY city")
        cities = [row['city'] for row in cur.fetchall()]
        cur.close()
        conn.close()
        return cities
    except Exception:
        return []

# ==========================================
# ROUTES
# ==========================================

@app.route('/')
def index():
    """Homepage: Beautiful flight search form (no login required)."""
    cities = get_all_cities()
    user = get_current_user()
    return render_template('index.html', cities=cities, user=user)

@app.route('/search')
def search():
    """Search flights by departure city, arrival city, date, class, and sort."""
    departure = request.args.get('departure', '').strip()
    destination = request.args.get('destination', '').strip()
    date = request.args.get('date', '').strip()
    flight_class = request.args.get('flight_class', 'Economy')
    sort_by = request.args.get('sort_by', 'price_asc')

    if not departure:
        flash("Please select a departure city.", "error")
        return redirect(url_for('index'))

    user = get_current_user()
    multiplier = CLASS_MULTIPLIERS.get(flight_class, 1.0)

    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)

        query = """
            SELECT * FROM v_available_flights 
            WHERE LOWER(departure_city) = LOWER(%s)
        """
        params = [departure]

        if destination:
            query += " AND LOWER(arrival_city) = LOWER(%s)"
            params.append(destination)

        if date:
            query += " AND flight_date = %s"
            params.append(date)

        # Sorting
        if sort_by == 'price_asc':
            query += " ORDER BY base_price ASC"
        elif sort_by == 'price_desc':
            query += " ORDER BY base_price DESC"
        elif sort_by == 'time_asc':
            query += " ORDER BY flight_date ASC, departure_time ASC"
        else:
            query += " ORDER BY base_price ASC"

        query += " LIMIT 50"

        cur.execute(query, tuple(params))
        raw_flights = cur.fetchall()
        cur.close()
        conn.close()

        # Apply class price multiplier to each flight
        flights = []
        for f in raw_flights:
            f = dict(f)
            f['display_price'] = round(float(f['base_price']) * multiplier)
            flights.append(f)

        return render_template('search_results.html',
                               user=user,
                               flights=flights,
                               departure=departure,
                               destination=destination,
                               date=date,
                               flight_class=flight_class,
                               sort_by=sort_by)
    except Exception as e:
        flash(f"Database error: {e}", 'error')
        return redirect(url_for('index'))

@app.route('/api/cities')
def api_cities():
    """API endpoint to get cities for autocomplete."""
    cities = get_all_cities()
    return jsonify(cities)

@app.route('/login', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        action = request.form.get('action')
        
        try:
            conn = get_db_connection()
            cur = conn.cursor(cursor_factory=RealDictCursor)
            
            if action == 'login':
                username = request.form.get('username')
                cur.execute("SELECT * FROM passengers WHERE username = %s", (username,))
                user = cur.fetchone()
                
                if user:
                    session['passenger_id'] = user['passenger_id']
                    flash('Login successful!', 'success')
                    # Redirect to the page they were trying to visit
                    next_page = request.args.get('next') or url_for('index')
                    return redirect(next_page)
                else:
                    flash('Username not found.', 'error')
                    
            elif action == 'register':
                username = request.form.get('username')
                first_name = request.form.get('first_name')
                last_name = request.form.get('last_name')
                email = request.form.get('email')
                city = request.form.get('city')
                
                cur.execute("SELECT passenger_id FROM passengers WHERE username = %s OR email = %s", (username, email))
                if cur.fetchone():
                    flash('Username or email already exists.', 'error')
                else:
                    cur.execute(
                        """
                        INSERT INTO passengers (username, password_hash, first_name, last_name, email, city)
                        VALUES (%s, %s, %s, %s, %s, %s) RETURNING passenger_id
                        """,
                        (username, 'dummy_hash', first_name, last_name, email, city)
                    )
                    new_user_id = cur.fetchone()['passenger_id']
                    conn.commit()
                    session['passenger_id'] = new_user_id
                    flash('Registration successful!', 'success')
                    next_page = request.args.get('next') or url_for('index')
                    return redirect(next_page)
                    
            cur.close()
            conn.close()
        except Exception as e:
            flash(f"Database error: {e}", 'error')

    next_page = request.args.get('next', '')
    return render_template('login.html', user=None, next_page=next_page)

@app.route('/logout')
def logout():
    session.pop('passenger_id', None)
    flash('You have been logged out.', 'success')
    return redirect(url_for('index'))

@app.route('/book/<int:flight_id>', methods=['GET', 'POST'])
def book(flight_id):
    user = get_current_user()
    if not user:
        flash("Please login or register to book a flight.", "info")
        return redirect(url_for('login', next=url_for('book', flight_id=flight_id)))
        
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        # Get flight details (join with flights to get total_seats)
        cur.execute("""
            SELECT v.*, f.total_seats 
            FROM v_available_flights v
            JOIN flights f ON v.flight_id = f.flight_id
            WHERE v.flight_id = %s
        """, (flight_id,))
        flight = cur.fetchone()
        
        if not flight:
            flash("Flight not found or no longer available.", "error")
            return redirect(url_for('index'))

        # Get booked seats
        cur.execute("SELECT seat_number FROM bookings WHERE flight_id = %s AND booking_status IN ('CONFIRMED', 'COMPLETED')", (flight_id,))
        booked_seats = [row['seat_number'] for row in cur.fetchall()]
        
        # --- SEED DATA DISCREPANCY FIX ---
        # The seeder creates flights with random 'available_seats' without creating actual booking rows.
        # To make the visual seat map match the 'available_seats' number perfectly, we need to artificially
        # "occupy" seats in the UI if there is a discrepancy.
        import random
        expected_booked_count = flight['total_seats'] - flight['available_seats']
        if expected_booked_count > len(booked_seats):
            missing_count = expected_booked_count - len(booked_seats)
            all_possible_seats = []
            rows_count = flight['total_seats'] // 6
            for r in range(1, rows_count + 1):
                for letter in ['A', 'B', 'C', 'D', 'E', 'F']:
                    seat_str = f"{r}{letter}"
                    if seat_str not in booked_seats:
                        all_possible_seats.append(seat_str)
            
            # Randomly select 'missing_count' seats to mark as occupied
            if missing_count > len(all_possible_seats):
                missing_count = len(all_possible_seats)
            
            fake_booked = random.sample(all_possible_seats, missing_count)
            booked_seats.extend(fake_booked)
        # ---------------------------------
        
        # Calculate emergency quota info
        emergency_only = flight['available_seats'] <= EMERGENCY_SEAT_QUOTA

        # Read flight_class (from GET for display, from POST for saving)
        if request.method == 'POST':
            flight_class = request.form.get('flight_class', 'Economy')
        else:
            flight_class = request.args.get('flight_class', 'Economy')
        multiplier = CLASS_MULTIPLIERS.get(flight_class, 1.0)
        adjusted_price = round(float(flight['base_price']) * multiplier, 2)
            
        if request.method == 'POST':
            seat_number = request.form.get('seat_number')
            requirement_type = request.form.get('requirement_type', 'GENERAL')
            medical_concern = request.form.get('medical_concern', '').strip() or None
            total_amount = flight['base_price']

            # Medical Emergency Priority Logic
            if emergency_only and requirement_type == 'GENERAL':
                flash(
                    f"Only {flight['available_seats']} emergency-reserved seat(s) remain on this flight. "
                    "These seats are reserved for medical emergencies only. "
                    "Please select 'Medical Emergency' if applicable.",
                    'error'
                )
                return render_template('book.html', user=user, flight=flight, 
                                       booked_seats=booked_seats,
                                       emergency_only=emergency_only,
                                       emergency_quota=EMERGENCY_SEAT_QUOTA)

            # Validate medical concern is provided for medical bookings
            if requirement_type == 'MEDICAL' and not medical_concern:
                flash("Please provide your medical concerns for verification.", "error")
                return render_template('book.html', user=user, flight=flight,
                                       booked_seats=booked_seats,
                                       emergency_only=emergency_only,
                                       emergency_quota=EMERGENCY_SEAT_QUOTA)
            
            # Insert booking with requirement type and class
            cur.execute(
                """
                INSERT INTO bookings (passenger_id, flight_id, seat_number, booking_status, total_amount, requirement_type, medical_concern, flight_class)
                VALUES (%s, %s, %s, 'CONFIRMED', %s, %s, %s, %s) RETURNING booking_id
                """,
                (user['passenger_id'], flight_id, seat_number, adjusted_price, requirement_type, medical_concern, flight_class)
            )
            booking_id = cur.fetchone()['booking_id']
            conn.commit()
            
            flash("Flight booked successfully! Proceed to payment.", "success")
            return redirect(url_for('pay', booking_id=booking_id))
            
        cur.close()
        conn.close()
        
        return render_template('book.html', user=user, flight=flight,
                               booked_seats=booked_seats,
                               emergency_only=emergency_only,
                               emergency_quota=EMERGENCY_SEAT_QUOTA,
                               flight_class=flight_class,
                               adjusted_price=adjusted_price,
                               multiplier=multiplier)
        
    except psycopg2.errors.RaiseException as e:
        conn.rollback()
        flash(f"Booking failed: {e}", 'error')
        return redirect(url_for('index'))
    except Exception as e:
        if 'conn' in locals():
            conn.rollback()
        flash(f"Database error: {e}", 'error')
        return redirect(url_for('index'))

@app.route('/pay/<int:booking_id>', methods=['GET', 'POST'])
def pay(booking_id):
    user = get_current_user()
    if not user:
        return redirect(url_for('login'))
        
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        cur.execute("SELECT * FROM bookings WHERE booking_id = %s AND passenger_id = %s", (booking_id, user['passenger_id']))
        booking = cur.fetchone()
        
        if not booking:
            flash("Booking not found.", "error")
            return redirect(url_for('index'))
            
        cur.execute("SELECT * FROM payments WHERE booking_id = %s AND payment_status = 'COMPLETED'", (booking_id,))
        existing_payment = cur.fetchone()
        if existing_payment:
            flash("This booking is already paid.", "info")
            return redirect(url_for('tickets'))
            
        if request.method == 'POST':
            payment_method = request.form.get('payment_method')
            
            transaction_id = f"TXN-{uuid.uuid4().hex[:8].upper()}"
            
            cur.execute(
                """
                INSERT INTO payments (booking_id, passenger_id, amount, payment_method, payment_status, transaction_id)
                VALUES (%s, %s, %s, %s, 'COMPLETED', %s)
                """,
                (booking_id, user['passenger_id'], booking['total_amount'], payment_method, transaction_id)
            )
            conn.commit()
            
            flash("Payment successful! Your ticket has been generated.", "success")
            return redirect(url_for('confirmation', booking_id=booking_id))
            
        cur.close()
        conn.close()
        
        return render_template('pay.html', user=user, booking=booking)
    except Exception as e:
        if 'conn' in locals():
            conn.rollback()
        flash(f"Database error: {e}", 'error')
        return redirect(url_for('index'))

@app.route('/cancel/<int:booking_id>', methods=['POST'])
def cancel(booking_id):
    user = get_current_user()
    if not user:
        return redirect(url_for('login'))
        
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        cur.execute("SELECT * FROM bookings WHERE booking_id = %s AND passenger_id = %s", (booking_id, user['passenger_id']))
        booking = cur.fetchone()
        
        if not booking:
            flash("Booking not found.", "error")
            return redirect(url_for('tickets'))
            
        if booking['booking_status'] == 'CANCELLED':
            flash("Booking is already cancelled.", "info")
            return redirect(url_for('tickets'))
            
        cur.execute("UPDATE bookings SET booking_status = 'CANCELLED' WHERE booking_id = %s", (booking_id,))
        conn.commit()
        
        flash("Your booking has been successfully cancelled. The seat has been restored.", "success")
        
        cur.close()
        conn.close()
    except Exception as e:
        if 'conn' in locals():
            conn.rollback()
        flash(f"Error cancelling booking: {e}", "error")
        
    return redirect(url_for('tickets'))

@app.route('/confirmation/<int:booking_id>')
def confirmation(booking_id):
    """Show the booked ticket and PNR after successful payment."""
    user = get_current_user()
    if not user:
        return redirect(url_for('login'))
        
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        cur.execute("SELECT * FROM v_passenger_bookings WHERE booking_id = %s AND passenger_id = %s", (booking_id, user['passenger_id']))
        ticket = cur.fetchone()
        
        cur.close()
        conn.close()
        
        if not ticket:
            flash("Ticket not found.", "error")
            return redirect(url_for('tickets'))
            
        return render_template('confirmation.html', user=user, ticket=ticket)
    except Exception as e:
        flash(f"Database error: {e}", 'error')
        return redirect(url_for('tickets'))

@app.route('/tickets')
def tickets():
    user = get_current_user()
    if not user:
        return redirect(url_for('login'))
        
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        cur.execute("""
            SELECT * FROM v_passenger_bookings 
            WHERE passenger_id = %s 
            ORDER BY booking_date DESC
        """, (user['passenger_id'],))
        bookings = cur.fetchall()
        
        cur.close()
        conn.close()
        
        return render_template('tickets.html', user=user, bookings=bookings)
    except Exception as e:
        flash(f"Database error: {e}", 'error')
        return render_template('tickets.html', user=user, bookings=[])

if __name__ == '__main__':
    os.makedirs('templates', exist_ok=True)
    os.makedirs('static/css', exist_ok=True)
    app.run(debug=True, port=5000)
