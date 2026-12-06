-- ============================================================
-- MIGRATION: Update views after adding medical columns
-- ============================================================

-- Drop the dependent views first
DROP VIEW IF EXISTS v_available_flights CASCADE;
DROP VIEW IF EXISTS v_passenger_bookings CASCADE;

-- Recreate v_available_flights with total_seats included
CREATE OR REPLACE VIEW v_available_flights AS
SELECT
    f.flight_id,
    f.flight_number,
    al.airline_name,
    dep.airport_code     AS departure_code,
    dep.city             AS departure_city,
    arr.airport_code     AS arrival_code,
    arr.city             AS arrival_city,
    f.departure_time,
    f.arrival_time,
    f.flight_date,
    f.base_price,
    f.total_seats,
    f.available_seats
FROM flights f
JOIN airlines al  ON f.airline_id = al.airline_id
JOIN airports dep ON f.departure_airport_id = dep.airport_id
JOIN airports arr ON f.arrival_airport_id = arr.airport_id
WHERE f.status = 'SCHEDULED'
  AND f.available_seats > 0
  AND f.flight_date >= CURRENT_DATE
ORDER BY f.flight_date, f.base_price;

-- Recreate v_passenger_bookings with requirement_type and medical_concern
CREATE OR REPLACE VIEW v_passenger_bookings AS
SELECT
    p.passenger_id,
    p.username,
    p.first_name || ' ' || p.last_name AS passenger_name,
    b.booking_id,
    b.booking_status,
    b.booking_date,
    b.seat_number,
    b.total_amount,
    b.requirement_type,
    b.medical_concern,
    f.flight_number,
    al.airline_name,
    dep.city             AS departure_city,
    dep.airport_code     AS departure_code,
    arr.city             AS arrival_city,
    arr.airport_code     AS arrival_code,
    f.flight_date,
    f.departure_time,
    f.arrival_time,
    t.ticket_number,
    t.ticket_status,
    pay.payment_status,
    pay.payment_method,
    pay.transaction_id
FROM bookings b
JOIN passengers p  ON b.passenger_id = p.passenger_id
JOIN flights f     ON b.flight_id = f.flight_id
JOIN airlines al   ON f.airline_id = al.airline_id
JOIN airports dep  ON f.departure_airport_id = dep.airport_id
JOIN airports arr  ON f.arrival_airport_id = arr.airport_id
LEFT JOIN tickets t   ON b.booking_id = t.booking_id
LEFT JOIN payments pay ON b.booking_id = pay.booking_id
ORDER BY b.booking_date DESC;
