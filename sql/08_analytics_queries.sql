-- 1. Check the number of tickets booked from each AIRLINE
SELECT 
    al.airline_name, 
    COUNT(b.booking_id) as total_tickets_booked
FROM bookings b
JOIN flights f ON b.flight_id = f.flight_id
JOIN airlines al ON f.airline_id = al.airline_id
WHERE b.booking_status IN ('CONFIRMED', 'COMPLETED')
GROUP BY al.airline_name
ORDER BY total_tickets_booked DESC;


-- 2. Check the number of tickets booked from each AIRPLANE / FLIGHT (Route & Time)
SELECT 
    f.flight_number, 
    al.airline_name, 
    dep.city as departure_city, 
    arr.city as arrival_city, 
    f.flight_date,
    COUNT(b.booking_id) as tickets_booked,
    f.total_seats,
    (f.total_seats - COUNT(b.booking_id)) as actual_seats_left
FROM flights f
LEFT JOIN bookings b ON f.flight_id = b.flight_id AND b.booking_status IN ('CONFIRMED', 'COMPLETED')
JOIN airlines al ON f.airline_id = al.airline_id
JOIN airports dep ON f.departure_airport_id = dep.airport_id
JOIN airports arr ON f.arrival_airport_id = arr.airport_id
GROUP BY f.flight_id, f.flight_number, al.airline_name, dep.city, arr.city, f.flight_date, f.total_seats
ORDER BY tickets_booked DESC;


-- 3. Check the number of tickets booked by FLIGHT CLASS
SELECT 
    b.flight_class, 
    COUNT(b.booking_id) as tickets_booked
FROM bookings b
WHERE b.booking_status IN ('CONFIRMED', 'COMPLETED')
GROUP BY b.flight_class
ORDER BY tickets_booked DESC;
