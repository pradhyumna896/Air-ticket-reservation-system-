-- ============================================================
-- AIR TICKET RESERVATION SYSTEM — VIEWS
-- ============================================================

-- ============================================================
-- VIEW 1: v_flight_schedule
-- ============================================================
-- User-friendly view of the flight schedule joining flights,
-- airports (for departure & arrival), and airlines.
-- Shows airport names and cities instead of IDs.
-- ============================================================

CREATE OR REPLACE VIEW v_flight_schedule AS
SELECT
    f.flight_id,
    f.flight_number,
    al.airline_name,
    al.airline_code,
    dep.airport_code AS departure_code,
    dep.airport_name AS departure_airport,
    dep.city AS departure_city,
    arr.airport_code AS arrival_code,
    arr.airport_name AS arrival_airport,
    arr.city AS arrival_city,
    f.departure_time,
    f.arrival_time,
    f.flight_date,
    f.base_price,
    f.total_seats,
    f.available_seats,
    f.status AS flight_status
FROM
    flights f
    JOIN airlines al ON f.airline_id = al.airline_id
    JOIN airports dep ON f.departure_airport_id = dep.airport_id
    JOIN airports arr ON f.arrival_airport_id = arr.airport_id
ORDER BY f.flight_date, f.departure_time;

-- ============================================================
-- VIEW 2: v_available_flights
-- ============================================================
-- Shows only flights that are scheduled (not cancelled/completed)
-- and have at least 1 available seat and are on future dates.
-- This is what passengers see when searching for flights.
-- ============================================================

CREATE OR REPLACE VIEW v_available_flights AS
SELECT
    f.flight_id,
    f.flight_number,
    al.airline_name,
    dep.airport_code AS departure_code,
    dep.city AS departure_city,
    arr.airport_code AS arrival_code,
    arr.city AS arrival_city,
    f.departure_time,
    f.arrival_time,
    f.flight_date,
    f.base_price,
    f.available_seats
FROM
    flights f
    JOIN airlines al ON f.airline_id = al.airline_id
    JOIN airports dep ON f.departure_airport_id = dep.airport_id
    JOIN airports arr ON f.arrival_airport_id = arr.airport_id
WHERE
    f.status = 'SCHEDULED'
    AND f.available_seats > 0
    AND f.flight_date >= CURRENT_DATE
ORDER BY f.flight_date, f.base_price;

-- ============================================================
-- VIEW 3: v_passenger_bookings
-- ============================================================
-- Shows each passenger's bookings with full flight details,
-- ticket info, and payment status. Useful for the "My Bookings"
-- page in the application.
-- ============================================================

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
    f.flight_number,
    al.airline_name,
    dep.city AS departure_city,
    dep.airport_code AS departure_code,
    arr.city AS arrival_city,
    arr.airport_code AS arrival_code,
    f.flight_date,
    f.departure_time,
    f.arrival_time,
    t.ticket_number,
    t.ticket_status,
    pay.payment_status,
    pay.payment_method,
    pay.transaction_id
FROM
    bookings b
    JOIN passengers p ON b.passenger_id = p.passenger_id
    JOIN flights f ON b.flight_id = f.flight_id
    JOIN airlines al ON f.airline_id = al.airline_id
    JOIN airports dep ON f.departure_airport_id = dep.airport_id
    JOIN airports arr ON f.arrival_airport_id = arr.airport_id
    LEFT JOIN tickets t ON b.booking_id = t.booking_id
    LEFT JOIN payments pay ON b.booking_id = pay.booking_id
ORDER BY b.booking_date DESC;

-- ============================================================
-- VIEW 4: v_revenue_report
-- ============================================================
-- Aggregated revenue report: total revenue, total bookings,
-- and average ticket price grouped by airline and route.
-- Useful for admin/analytics.
-- ============================================================

CREATE OR REPLACE VIEW v_revenue_report AS
SELECT
    al.airline_name,
    dep.city AS departure_city,
    arr.city AS arrival_city,
    COUNT(b.booking_id) AS total_bookings,
    SUM(pay.amount) AS total_revenue,
    ROUND(AVG(pay.amount), 2) AS avg_ticket_price
FROM
    bookings b
    JOIN flights f ON b.flight_id = f.flight_id
    JOIN airlines al ON f.airline_id = al.airline_id
    JOIN airports dep ON f.departure_airport_id = dep.airport_id
    JOIN airports arr ON f.arrival_airport_id = arr.airport_id
    JOIN payments pay ON b.booking_id = pay.booking_id
WHERE
    b.booking_status <> 'CANCELLED'
    AND pay.payment_status = 'COMPLETED'
GROUP BY
    al.airline_name,
    dep.city,
    arr.city
ORDER BY total_revenue DESC;

-- ============================================================
-- VIEW 5 (BONUS): v_airport_traffic
-- ============================================================
-- Shows departure and arrival flight counts per airport.
-- Useful for analytics and airport management.
-- ============================================================

CREATE OR REPLACE VIEW v_airport_traffic AS
SELECT
    a.airport_id,
    a.airport_code,
    a.airport_name,
    a.city,
    COALESCE(dep_counts.departures, 0) AS total_departures,
    COALESCE(arr_counts.arrivals, 0) AS total_arrivals,
    COALESCE(dep_counts.departures, 0) + COALESCE(arr_counts.arrivals, 0) AS total_flights
FROM
    airports a
    LEFT JOIN (
        SELECT
            departure_airport_id,
            COUNT(*) AS departures
        FROM flights
        GROUP BY
            departure_airport_id
    ) dep_counts ON a.airport_id = dep_counts.departure_airport_id
    LEFT JOIN (
        SELECT arrival_airport_id, COUNT(*) AS arrivals
        FROM flights
        GROUP BY
            arrival_airport_id
    ) arr_counts ON a.airport_id = arr_counts.arrival_airport_id
ORDER BY total_flights DESC;