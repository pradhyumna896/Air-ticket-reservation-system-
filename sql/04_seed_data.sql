-- ============================================================
-- AIR TICKET RESERVATION SYSTEM — SEED DATA
-- ============================================================
-- Sample data for testing and demonstration purposes.
-- Run this AFTER 01_schema.sql, 02_triggers.sql, 03_views.sql
-- ============================================================


-- ============================================================
-- AIRPORTS (15 major Indian airports)
-- ============================================================
INSERT INTO airports (airport_code, airport_name, city, state, country) VALUES
('DEL', 'Indira Gandhi International Airport',    'Delhi',       'Delhi',           'India'),
('BOM', 'Chhatrapati Shivaji Maharaj International Airport', 'Mumbai', 'Maharashtra', 'India'),
('BLR', 'Kempegowda International Airport',       'Bangalore',   'Karnataka',       'India'),
('MAA', 'Chennai International Airport',          'Chennai',     'Tamil Nadu',      'India'),
('CCU', 'Netaji Subhas Chandra Bose International Airport', 'Kolkata', 'West Bengal', 'India'),
('HYD', 'Rajiv Gandhi International Airport',     'Hyderabad',   'Telangana',       'India'),
('COK', 'Cochin International Airport',           'Kochi',       'Kerala',          'India'),
('GOI', 'Goa International Airport',              'Goa',         'Goa',             'India'),
('PNQ', 'Pune Airport',                           'Pune',        'Maharashtra',     'India'),
('JAI', 'Jaipur International Airport',           'Jaipur',      'Rajasthan',       'India'),
('AMD', 'Sardar Vallabhbhai Patel International Airport', 'Ahmedabad', 'Gujarat',   'India'),
('LKO', 'Chaudhary Charan Singh International Airport', 'Lucknow', 'Uttar Pradesh', 'India'),
('PAT', 'Jay Prakash Narayan Airport',            'Patna',       'Bihar',           'India'),
('IXC', 'Chandigarh Airport',                     'Chandigarh',  'Chandigarh',      'India'),
('GAU', 'Lokpriya Gopinath Bordoloi International Airport', 'Guwahati', 'Assam',    'India');


-- ============================================================
-- AIRLINES (6 major Indian airlines)
-- ============================================================
INSERT INTO airlines (airline_code, airline_name, country) VALUES
('AI',  'Air India',             'India'),
('6E',  'IndiGo',                'India'),
('SG',  'SpiceJet',              'India'),
('UK',  'Vistara',               'India'),
('G8',  'Go First',              'India'),
('QP',  'Akasa Air',             'India');


-- ============================================================
-- PASSENGERS (5 sample passengers)
-- ============================================================
-- Note: password_hash is bcrypt hash of 'password123' for testing
-- In production, use actual bcrypt hashing in the application layer.
INSERT INTO passengers (username, password_hash, first_name, last_name, email, phone, city, dob, gender) VALUES
('rahul_sharma',  '$2b$12$LJ3mFGv1Z5z5z5z5z5z5zO', 'Rahul',   'Sharma',   'rahul.sharma@email.com',   '9876543210', 'Delhi',     '1995-03-15', 'Male'),
('priya_patel',   '$2b$12$LJ3mFGv1Z5z5z5z5z5z5zO', 'Priya',   'Patel',    'priya.patel@email.com',    '9876543211', 'Mumbai',    '1998-07-22', 'Female'),
('amit_kumar',    '$2b$12$LJ3mFGv1Z5z5z5z5z5z5zO', 'Amit',    'Kumar',    'amit.kumar@email.com',     '9876543212', 'Bangalore', '1992-11-08', 'Male'),
('sneha_reddy',   '$2b$12$LJ3mFGv1Z5z5z5z5z5z5zO', 'Sneha',   'Reddy',    'sneha.reddy@email.com',    '9876543213', 'Hyderabad', '2000-01-30', 'Female'),
('vikram_singh',  '$2b$12$LJ3mFGv1Z5z5z5z5z5z5zO', 'Vikram',  'Singh',    'vikram.singh@email.com',   '9876543214', 'Jaipur',    '1997-06-18', 'Male');


-- ============================================================
-- FLIGHTS (12 sample flights)
-- ============================================================
-- Dates set to near-future. Adjust as needed.
INSERT INTO flights (flight_number, airline_id, departure_airport_id, arrival_airport_id, departure_time, arrival_time, flight_date, base_price, total_seats, available_seats, status) VALUES
-- Delhi ↔ Mumbai
('AI-101',  1, 1, 2, '06:00', '08:15', '2026-06-10', 4500.00,  180, 180, 'SCHEDULED'),
('6E-201',  2, 2, 1, '09:30', '11:45', '2026-06-10', 3800.00,  180, 180, 'SCHEDULED'),
-- Delhi ↔ Bangalore
('UK-301',  4, 1, 3, '07:00', '09:45', '2026-06-10', 5200.00,  150, 150, 'SCHEDULED'),
('6E-302',  2, 3, 1, '14:00', '16:30', '2026-06-10', 4800.00,  180, 180, 'SCHEDULED'),
-- Mumbai ↔ Chennai
('SG-401',  3, 2, 4, '10:00', '12:00', '2026-06-11', 3500.00,  160, 160, 'SCHEDULED'),
('AI-402',  1, 4, 2, '16:00', '18:00', '2026-06-11', 3700.00,  180, 180, 'SCHEDULED'),
-- Kolkata ↔ Hyderabad
('6E-501',  2, 5, 6, '08:00', '10:30', '2026-06-12', 4200.00,  180, 180, 'SCHEDULED'),
('G8-502',  5, 6, 5, '12:00', '14:30', '2026-06-12', 3900.00,  170, 170, 'SCHEDULED'),
-- Bangalore ↔ Goa
('QP-601',  6, 3, 8, '11:00', '12:15', '2026-06-12', 2800.00,  180, 180, 'SCHEDULED'),
('SG-602',  3, 8, 3, '15:00', '16:15', '2026-06-12', 2900.00,  160, 160, 'SCHEDULED'),
-- Delhi ↔ Jaipur
('AI-701',  1, 1, 10, '07:30', '08:30', '2026-06-13', 2200.00, 120, 120, 'SCHEDULED'),
('6E-702',  2, 10, 1, '17:00', '18:00', '2026-06-13', 2100.00, 180, 180, 'SCHEDULED');


-- ============================================================
-- SAMPLE BOOKINGS (3 bookings to demonstrate triggers)
-- ============================================================
-- These INSERTs will fire trg_update_available_seats trigger
-- which decrements available_seats on the flight automatically.

INSERT INTO bookings (passenger_id, flight_id, seat_number, booking_status, total_amount) VALUES
(1, 1,  '12A', 'CONFIRMED', 4500.00),   -- Rahul books AI-101 (DEL→BOM)
(2, 5,  '8B',  'CONFIRMED', 3500.00),   -- Priya books SG-401 (BOM→MAA)
(3, 9,  '15C', 'CONFIRMED', 2800.00);   -- Amit books QP-601 (BLR→GOI)


-- ============================================================
-- SAMPLE PAYMENTS (3 payments to demonstrate triggers)
-- ============================================================
-- These INSERTs will fire trg_issue_ticket_on_payment trigger
-- which auto-creates tickets for each completed payment.

INSERT INTO payments (booking_id, passenger_id, amount, payment_method, payment_status, transaction_id) VALUES
(1, 1, 4500.00, 'UPI',         'COMPLETED', 'TXN-20260610-001'),   -- Rahul pays via UPI
(2, 2, 3500.00, 'CREDIT_CARD', 'COMPLETED', 'TXN-20260610-002'),   -- Priya pays via card
(3, 3, 2800.00, 'NET_BANKING', 'COMPLETED', 'TXN-20260610-003');   -- Amit pays via net banking


-- ============================================================
-- VERIFY SEED DATA
-- ============================================================

-- Check all tables have data
SELECT 'airports'   AS table_name, COUNT(*) AS row_count FROM airports
UNION ALL
SELECT 'airlines',   COUNT(*) FROM airlines
UNION ALL
SELECT 'passengers', COUNT(*) FROM passengers
UNION ALL
SELECT 'flights',    COUNT(*) FROM flights
UNION ALL
SELECT 'bookings',   COUNT(*) FROM bookings
UNION ALL
SELECT 'tickets',    COUNT(*) FROM tickets      -- Should have 3 (auto-created by trigger)
UNION ALL
SELECT 'payments',   COUNT(*) FROM payments;

-- Verify triggers worked: available_seats should be decremented
SELECT flight_number, total_seats, available_seats
FROM flights
WHERE flight_id IN (1, 5, 9);

-- Verify tickets were auto-created by payment trigger
SELECT t.ticket_number, t.ticket_status, b.booking_id, p.first_name
FROM tickets t
JOIN bookings b ON t.booking_id = b.booking_id
JOIN passengers p ON b.passenger_id = p.passenger_id;
