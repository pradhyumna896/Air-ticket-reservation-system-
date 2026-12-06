-- ============================================================
-- AIR TICKET RESERVATION SYSTEM — QUERIES
-- ============================================================
-- Comprehensive collection of useful SQL queries covering:
--   • SELECT (search, filter, join, aggregate)
--   • INSERT (booking, payment)
--   • UPDATE (cancel, status change)
--   • DELETE (remove records)
--   • Subqueries, GROUP BY, HAVING, ORDER BY
--   • Using views
-- ============================================================


-- ============================================================
-- SECTION 1: AIRPORT & CITY QUERIES
-- ============================================================

-- Q1: Find airports in a specific city (used for login redirect)
-- When a passenger enters their city, this query finds matching airports.
SELECT airport_id, airport_code, airport_name, city, state
FROM airports
WHERE LOWER(city) = LOWER('Delhi');

-- Q2: List all airports sorted by city
SELECT airport_code, airport_name, city, state, country
FROM airports
ORDER BY city;

-- Q3: Find airports in a state
SELECT airport_code, airport_name, city
FROM airports
WHERE state = 'Maharashtra';


-- ============================================================
-- SECTION 2: FLIGHT SEARCH QUERIES
-- ============================================================

-- Q4: Search flights between two cities on a specific date
SELECT *
FROM v_available_flights
WHERE departure_city = 'Delhi'
  AND arrival_city = 'Mumbai'
  AND flight_date = '2026-06-10';

-- Q5: Search flights from a specific airport (by code)
SELECT *
FROM v_flight_schedule
WHERE departure_code = 'DEL'
  AND flight_date = '2026-06-10';

-- Q6: Find cheapest flight between two cities
SELECT flight_number, airline_name, departure_time, arrival_time, base_price
FROM v_available_flights
WHERE departure_city = 'Delhi'
  AND arrival_city = 'Bangalore'
ORDER BY base_price ASC
LIMIT 1;

-- Q7: List all flights by a specific airline
SELECT flight_number, departure_city, arrival_city, flight_date, base_price
FROM v_flight_schedule
WHERE airline_name = 'IndiGo';

-- Q8: Find flights with more than 100 available seats
SELECT flight_number, airline_name, departure_city, arrival_city, available_seats
FROM v_available_flights
WHERE available_seats > 100;

-- Q9: Count flights per airline
SELECT al.airline_name, COUNT(f.flight_id) AS total_flights
FROM flights f
JOIN airlines al ON f.airline_id = al.airline_id
GROUP BY al.airline_name
ORDER BY total_flights DESC;

-- Q10: Find airlines operating on a specific route
SELECT DISTINCT al.airline_name, al.airline_code
FROM flights f
JOIN airlines al ON f.airline_id = al.airline_id
JOIN airports dep ON f.departure_airport_id = dep.airport_id
JOIN airports arr ON f.arrival_airport_id = arr.airport_id
WHERE dep.city = 'Delhi' AND arr.city = 'Mumbai';


-- ============================================================
-- SECTION 3: PASSENGER QUERIES
-- ============================================================

-- Q11: Register a new passenger (INSERT)
INSERT INTO passengers (username, password_hash, first_name, last_name, email, phone, city, dob, gender)
VALUES ('new_user', '$2b$12$hashedpassword', 'New', 'User', 'new@email.com', '9999999999', 'Pune', '1999-05-20', 'Male');

-- Q12: Find a passenger by username (for login authentication)
SELECT passenger_id, username, password_hash, first_name, last_name, city
FROM passengers
WHERE username = 'rahul_sharma';

-- Q13: Update passenger profile
UPDATE passengers
SET phone = '9876500000', city = 'Mumbai'
WHERE passenger_id = 1;

-- Q14: List all passengers from a specific city
SELECT passenger_id, first_name, last_name, email, city
FROM passengers
WHERE LOWER(city) = LOWER('Delhi');

-- Q15: Count passengers by city
SELECT city, COUNT(*) AS passenger_count
FROM passengers
GROUP BY city
ORDER BY passenger_count DESC;

-- Q16: Find passengers who registered in the last 7 days
SELECT first_name, last_name, email, created_at
FROM passengers
WHERE created_at >= CURRENT_TIMESTAMP - INTERVAL '7 days';


-- ============================================================
-- SECTION 4: BOOKING QUERIES
-- ============================================================

-- Q17: Create a new booking (INSERT — triggers seat decrement)
INSERT INTO bookings (passenger_id, flight_id, seat_number, booking_status, total_amount)
VALUES (4, 3, '22A', 'CONFIRMED', 5200.00);

-- Q18: View all bookings for a passenger (using view)
SELECT *
FROM v_passenger_bookings
WHERE passenger_id = 1;

-- Q19: Cancel a booking (UPDATE — triggers seat restore + ticket cancel)
UPDATE bookings
SET booking_status = 'CANCELLED'
WHERE booking_id = 1;

-- Q20: Find all confirmed bookings for a flight
SELECT b.booking_id, p.first_name, p.last_name, b.seat_number, b.total_amount
FROM bookings b
JOIN passengers p ON b.passenger_id = p.passenger_id
WHERE b.flight_id = 1
  AND b.booking_status = 'CONFIRMED';

-- Q21: Count bookings per flight
SELECT f.flight_number, COUNT(b.booking_id) AS booking_count
FROM flights f
LEFT JOIN bookings b ON f.flight_id = b.flight_id AND b.booking_status <> 'CANCELLED'
GROUP BY f.flight_number
ORDER BY booking_count DESC;

-- Q22: Find passengers with more than 1 booking
SELECT p.first_name, p.last_name, COUNT(b.booking_id) AS total_bookings
FROM passengers p
JOIN bookings b ON p.passenger_id = b.passenger_id
GROUP BY p.passenger_id, p.first_name, p.last_name
HAVING COUNT(b.booking_id) > 1;

-- Q23: Find the most booked route
SELECT dep.city AS from_city, arr.city AS to_city, COUNT(*) AS bookings
FROM bookings b
JOIN flights f ON b.flight_id = f.flight_id
JOIN airports dep ON f.departure_airport_id = dep.airport_id
JOIN airports arr ON f.arrival_airport_id = arr.airport_id
WHERE b.booking_status <> 'CANCELLED'
GROUP BY dep.city, arr.city
ORDER BY bookings DESC
LIMIT 5;


-- ============================================================
-- SECTION 5: PAYMENT QUERIES
-- ============================================================

-- Q24: Process a payment (INSERT — triggers ticket creation)
INSERT INTO payments (booking_id, passenger_id, amount, payment_method, payment_status, transaction_id)
VALUES (4, 4, 5200.00, 'UPI', 'COMPLETED', 'TXN-20260610-004');

-- Q25: View payment history for a passenger
SELECT pay.payment_id, pay.amount, pay.payment_method, pay.payment_status,
       pay.transaction_id, pay.payment_date, b.booking_id, f.flight_number
FROM payments pay
JOIN bookings b ON pay.booking_id = b.booking_id
JOIN flights f ON b.flight_id = f.flight_id
WHERE pay.passenger_id = 1
ORDER BY pay.payment_date DESC;

-- Q26: Update payment status (e.g., PENDING → COMPLETED)
-- This triggers trg_update_payment_timestamp and trg_issue_ticket_on_payment_update
UPDATE payments
SET payment_status = 'COMPLETED'
WHERE payment_id = 1;

-- Q27: Refund a payment
UPDATE payments
SET payment_status = 'REFUNDED'
WHERE booking_id = 1;

-- Q28: Total revenue by payment method
SELECT payment_method, COUNT(*) AS transaction_count, SUM(amount) AS total_amount
FROM payments
WHERE payment_status = 'COMPLETED'
GROUP BY payment_method
ORDER BY total_amount DESC;

-- Q29: Payments made today
SELECT pay.payment_id, p.first_name, p.last_name, pay.amount,
       pay.payment_method, pay.transaction_id
FROM payments pay
JOIN passengers p ON pay.passenger_id = p.passenger_id
WHERE DATE(pay.payment_date) = CURRENT_DATE;

-- Q30: Total revenue collected
SELECT SUM(amount) AS total_revenue
FROM payments
WHERE payment_status = 'COMPLETED';


-- ============================================================
-- SECTION 6: TICKET QUERIES
-- ============================================================

-- Q31: View tickets for a passenger
SELECT t.ticket_number, t.ticket_status, t.issue_date,
       f.flight_number, dep.city AS from_city, arr.city AS to_city,
       f.flight_date, f.departure_time
FROM tickets t
JOIN bookings b ON t.booking_id = b.booking_id
JOIN flights f ON b.flight_id = f.flight_id
JOIN airports dep ON f.departure_airport_id = dep.airport_id
JOIN airports arr ON f.arrival_airport_id = arr.airport_id
WHERE b.passenger_id = 1;

-- Q32: Find ticket by ticket number
SELECT t.ticket_number, t.ticket_status, p.first_name, p.last_name,
       f.flight_number, f.flight_date
FROM tickets t
JOIN bookings b ON t.booking_id = b.booking_id
JOIN passengers p ON b.passenger_id = p.passenger_id
JOIN flights f ON b.flight_id = f.flight_id
WHERE t.ticket_number = 'TKT-1-0001';

-- Q33: Count issued vs cancelled tickets
SELECT ticket_status, COUNT(*) AS count
FROM tickets
GROUP BY ticket_status;


-- ============================================================
-- SECTION 7: ANALYTICS & REPORT QUERIES (Using Views)
-- ============================================================

-- Q34: Revenue report by airline and route (using view)
SELECT * FROM v_revenue_report;

-- Q35: Airport traffic summary (using view)
SELECT * FROM v_airport_traffic;

-- Q36: Busiest day by booking count
SELECT DATE(booking_date) AS booking_day, COUNT(*) AS bookings
FROM bookings
WHERE booking_status <> 'CANCELLED'
GROUP BY DATE(booking_date)
ORDER BY bookings DESC;

-- Q37: Average ticket price per airline
SELECT al.airline_name, ROUND(AVG(b.total_amount), 2) AS avg_price
FROM bookings b
JOIN flights f ON b.flight_id = f.flight_id
JOIN airlines al ON f.airline_id = al.airline_id
WHERE b.booking_status <> 'CANCELLED'
GROUP BY al.airline_name
ORDER BY avg_price DESC;

-- Q38: Flight occupancy rate (booked vs total seats)
SELECT f.flight_number,
       f.total_seats,
       f.available_seats,
       f.total_seats - f.available_seats AS booked_seats,
       ROUND(((f.total_seats - f.available_seats)::DECIMAL / f.total_seats) * 100, 1) AS occupancy_pct
FROM flights f
ORDER BY occupancy_pct DESC;


-- ============================================================
-- SECTION 8: SUBQUERY EXAMPLES
-- ============================================================

-- Q39: Find passengers who have never booked a flight
SELECT passenger_id, first_name, last_name, email
FROM passengers
WHERE passenger_id NOT IN (
    SELECT DISTINCT passenger_id FROM bookings
);

-- Q40: Find flights that are more expensive than the average price
SELECT flight_number, base_price
FROM flights
WHERE base_price > (
    SELECT AVG(base_price) FROM flights
)
ORDER BY base_price DESC;

-- Q41: Find the passenger who spent the most money
SELECT p.first_name, p.last_name, total_spent
FROM passengers p
JOIN (
    SELECT passenger_id, SUM(amount) AS total_spent
    FROM payments
    WHERE payment_status = 'COMPLETED'
    GROUP BY passenger_id
    ORDER BY total_spent DESC
    LIMIT 1
) top_spender ON p.passenger_id = top_spender.passenger_id;

-- Q42: Flights with bookings above the average booking amount
SELECT f.flight_number, AVG(b.total_amount) AS avg_booking_amount
FROM flights f
JOIN bookings b ON f.flight_id = b.flight_id
GROUP BY f.flight_number
HAVING AVG(b.total_amount) > (
    SELECT AVG(total_amount) FROM bookings
);


-- ============================================================
-- SECTION 9: DELETE QUERIES
-- ============================================================

-- Q43: Delete a cancelled booking's payment (if refunded)
-- DELETE FROM payments
-- WHERE booking_id = 1 AND payment_status = 'REFUNDED';

-- Q44: Delete a passenger (CASCADE will remove bookings, payments, tickets)
-- WARNING: Only for admin use. Uncomment to execute.
-- DELETE FROM passengers WHERE passenger_id = 5;

-- Q45: Remove old completed flights (archiving)
-- DELETE FROM flights
-- WHERE flight_date < CURRENT_DATE - INTERVAL '1 year'
--   AND status = 'COMPLETED';


-- ============================================================
-- SECTION 10: CITY → AIRPORT REDIRECT QUERY
-- ============================================================
-- This is the core query used when a passenger logs in.
-- It finds the airport(s) matching the passenger's city,
-- then retrieves available flights from that airport.

-- Step 1: Find airport(s) in passenger's city
SELECT a.airport_id, a.airport_code, a.airport_name
FROM airports a
JOIN passengers p ON LOWER(a.city) = LOWER(p.city)
WHERE p.username = 'rahul_sharma';

-- Step 2: Get available flights from passenger's city airport
SELECT vf.*
FROM v_available_flights vf
WHERE vf.departure_city = (
    SELECT city FROM passengers WHERE username = 'rahul_sharma'
);
