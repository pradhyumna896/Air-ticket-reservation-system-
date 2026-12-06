-- Add flight_class to bookings
ALTER TABLE bookings ADD COLUMN IF NOT EXISTS flight_class VARCHAR(20) DEFAULT 'Economy';

-- Recreate view to include flight_class
DROP VIEW IF EXISTS v_passenger_bookings;

CREATE VIEW v_passenger_bookings AS
SELECT
    b.booking_id,
    b.passenger_id,
    p.first_name || ' ' || p.last_name AS passenger_name,
    p.email,
    b.flight_id,
    f.flight_number,
    al.airline_name,
    dep.airport_code AS departure_code,
    dep.city AS departure_city,
    arr.airport_code AS arrival_code,
    arr.city AS arrival_city,
    f.departure_time,
    f.arrival_time,
    f.flight_date,
    b.seat_number,
    b.booking_status,
    b.total_amount,
    b.booking_date,
    b.requirement_type,
    b.medical_concern,
    b.flight_class,
    t.ticket_number,
    t.ticket_status
FROM bookings b
JOIN passengers p ON b.passenger_id = p.passenger_id
JOIN flights f ON b.flight_id = f.flight_id
JOIN airlines al ON f.airline_id = al.airline_id
JOIN airports dep ON f.departure_airport_id = dep.airport_id
JOIN airports arr ON f.arrival_airport_id = arr.airport_id
LEFT JOIN tickets t ON b.booking_id = t.booking_id;
