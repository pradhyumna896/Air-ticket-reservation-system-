-- ============================================================
-- AIR TICKET RESERVATION SYSTEM — DATABASE SCHEMA
-- Database: PostgreSQL
-- All tables are in Third Normal Form (3NF)
-- ============================================================

-- Clean up existing tables (in reverse dependency order)
DROP TABLE IF EXISTS payments CASCADE;

DROP TABLE IF EXISTS tickets CASCADE;

DROP TABLE IF EXISTS bookings CASCADE;

DROP TABLE IF EXISTS flights CASCADE;

DROP TABLE IF EXISTS airlines CASCADE;

DROP TABLE IF EXISTS airports CASCADE;

DROP TABLE IF EXISTS passengers CASCADE;

-- ============================================================
-- TABLE 1: PASSENGERS
-- ============================================================
-- Stores registered passenger/user information.
-- A new row is inserted when a user signs up.
--
-- 3NF PROOF:
--   1NF: All columns are atomic (single values). No repeating groups.
--   2NF: PK is a single column (passenger_id), so no partial dependency possible.
--   3NF: No transitive dependencies exist.
--        - username, password_hash, first_name, last_name, email, phone,
--          city, dob, gender, created_at ALL depend directly on passenger_id.
--        - city does NOT determine any other non-key attribute in this table.
--        - No non-key attribute determines another non-key attribute.
-- ============================================================
CREATE TABLE passengers (
    passenger_id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(15),
    city VARCHAR(100),
    dob DATE,
    gender VARCHAR(10) CHECK (
        gender IN ('Male', 'Female', 'Other')
    ),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- TABLE 2: AIRPORTS
-- ============================================================
-- Master table of airports. Each airport belongs to a city.
-- Used for city → airport redirect: when a passenger enters
-- their city, we query this table to find matching airports.
--
-- 3NF PROOF:
--   1NF: All columns are atomic. No repeating groups.
--   2NF: PK is a single column (airport_id), so no partial dependency possible.
--   3NF: No transitive dependencies.
--        - airport_code, airport_name, city, state, country all depend
--          directly on airport_id.
--        - city does NOT determine state uniquely in all countries
--          (e.g., Portland exists in Oregon and Maine).
--        - state does NOT determine country uniquely
--          (e.g., "Georgia" is a US state and a country).
--        - Each attribute is an independent fact about the airport itself.
-- ============================================================
CREATE TABLE airports (
    airport_id SERIAL PRIMARY KEY,
    airport_code VARCHAR(10) NOT NULL UNIQUE, -- e.g., 'DEL', 'BOM'
    airport_name VARCHAR(150) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100),
    country VARCHAR(100) NOT NULL DEFAULT 'India'
);

-- Index on city for fast lookup during login redirect
CREATE INDEX idx_airports_city ON airports (LOWER(city));

-- ============================================================
-- TABLE 3: AIRLINES
-- ============================================================
-- Master table of airline companies operating flights.
--
-- 3NF PROOF:
--   1NF: All columns are atomic. No repeating groups.
--   2NF: PK is a single column (airline_id), so no partial dependency possible.
--   3NF: No transitive dependencies.
--        - airline_code, airline_name, country all depend directly on airline_id.
--        - airline_name does NOT determine country (multiple airlines per country).
--        - country does NOT determine airline_name.
-- ============================================================
CREATE TABLE airlines (
    airline_id SERIAL PRIMARY KEY,
    airline_code VARCHAR(10) NOT NULL UNIQUE, -- e.g., 'AI', '6E'
    airline_name VARCHAR(100) NOT NULL,
    country VARCHAR(100) NOT NULL DEFAULT 'India'
);

-- ============================================================
-- TABLE 4: FLIGHTS
-- ============================================================
-- Scheduled flights between two airports, operated by an airline.
-- Tracks pricing, total seats, and available seats.
--
-- 3NF PROOF:
--   1NF: All columns are atomic. No repeating groups.
--   2NF: PK is a single column (flight_id), so no partial dependency possible.
--   3NF: No transitive dependencies.
--        - flight_number, airline_id, departure_airport_id, arrival_airport_id,
--          departure_time, arrival_time, flight_date, base_price, total_seats,
--          available_seats, status ALL depend directly on flight_id.
--        - airline_id is a FK (not a determinant of other non-key columns here).
--        - departure_airport_id/arrival_airport_id are FKs, not determinants.
--        - Airline details (name, code) are stored in the airlines table (no redundancy).
--        - Airport details (name, city) are stored in the airports table (no redundancy).
-- ============================================================
CREATE TABLE flights (
    flight_id               SERIAL          PRIMARY KEY,
    flight_number           VARCHAR(20)     NOT NULL UNIQUE,
    airline_id              INT             NOT NULL REFERENCES airlines(airline_id),
    departure_airport_id    INT             NOT NULL REFERENCES airports(airport_id),
    arrival_airport_id      INT             NOT NULL REFERENCES airports(airport_id),
    departure_time          TIME            NOT NULL,
    arrival_time            TIME            NOT NULL,
    flight_date             DATE            NOT NULL,
    base_price              DECIMAL(10, 2)  NOT NULL CHECK (base_price > 0),
    total_seats             INT             NOT NULL CHECK (total_seats > 0),
    available_seats         INT             NOT NULL CHECK (available_seats >= 0),
    status                  VARCHAR(20)     NOT NULL DEFAULT 'SCHEDULED'
                            CHECK (status IN ('SCHEDULED', 'DELAYED', 'CANCELLED', 'COMPLETED')),

    -- Ensure departure and arrival are different airports
    CONSTRAINT chk_diff_airports CHECK (departure_airport_id <> arrival_airport_id),
    -- Ensure available seats never exceed total
    CONSTRAINT chk_seats CHECK (available_seats <= total_seats)
);

-- Index for searching flights by date and airports
CREATE INDEX idx_flights_schedule ON flights (
    flight_date,
    departure_airport_id,
    arrival_airport_id
);

-- ============================================================
-- TABLE 5: BOOKINGS
-- ============================================================
-- A booking is created when a passenger reserves a seat on a flight.
-- Booking status tracks the lifecycle: CONFIRMED → CANCELLED / COMPLETED.
--
-- 3NF PROOF:
--   1NF: All columns are atomic. No repeating groups.
--   2NF: PK is a single column (booking_id), so no partial dependency possible.
--   3NF: No transitive dependencies.
--        - passenger_id, flight_id, seat_number, booking_status,
--          booking_date, total_amount all depend directly on booking_id.
--        - passenger_id and flight_id are FKs pointing to their own tables.
--        - total_amount is the amount for THIS booking (may include taxes/fees),
--          not derivable from base_price alone (could have discounts, etc.).
-- ============================================================
CREATE TABLE bookings (
    booking_id SERIAL PRIMARY KEY,
    passenger_id INT NOT NULL REFERENCES passengers (passenger_id),
    flight_id INT NOT NULL REFERENCES flights (flight_id),
    seat_number VARCHAR(10),
    booking_status VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED' CHECK (
        booking_status IN (
            'CONFIRMED',
            'CANCELLED',
            'COMPLETED'
        )
    ),
    booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount >= 0)
);

-- Index for looking up a passenger's bookings
CREATE INDEX idx_bookings_passenger ON bookings (passenger_id);

CREATE INDEX idx_bookings_flight ON bookings (flight_id);

-- ============================================================
-- TABLE 6: TICKETS
-- ============================================================
-- A ticket is issued after successful payment for a booking.
-- Each booking has exactly one ticket.
--
-- 3NF PROOF:
--   1NF: All columns are atomic. No repeating groups.
--   2NF: PK is a single column (ticket_id), so no partial dependency possible.
--   3NF: No transitive dependencies.
--        - ticket_number, booking_id, ticket_status, issue_date
--          all depend directly on ticket_id.
--        - booking_id is a FK. Booking details are in the bookings table.
--        - ticket_status is about the ticket itself (ISSUED/CANCELLED/USED),
--          independent of booking_status.
-- ============================================================
CREATE TABLE tickets (
    ticket_id SERIAL PRIMARY KEY,
    ticket_number VARCHAR(20) NOT NULL UNIQUE,
    booking_id INT NOT NULL UNIQUE REFERENCES bookings (booking_id),
    ticket_status VARCHAR(20) NOT NULL DEFAULT 'ISSUED' CHECK (
        ticket_status IN ('ISSUED', 'CANCELLED', 'USED')
    ),
    issue_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- TABLE 7: PAYMENTS
-- ============================================================
-- Records every payment transaction. Updated when a transaction
-- is completed, failed, or refunded.
--
-- 3NF PROOF:
--   1NF: All columns are atomic. No repeating groups.
--   2NF: PK is a single column (payment_id), so no partial dependency possible.
--   3NF: No transitive dependencies.
--        - booking_id, passenger_id, amount, payment_method, payment_status,
--          transaction_id, payment_date all depend directly on payment_id.
--        - booking_id and passenger_id are FKs referencing their own tables.
--        - amount is the payment amount (could differ from booking total in
--          case of partial payments).
--        - payment_method (UPI/CARD/NET_BANKING) does not determine any
--          other non-key column.
--        - transaction_id is a unique external reference, not a determinant
--          of other attributes.
-- ============================================================
CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    booking_id INT NOT NULL REFERENCES bookings (booking_id),
    passenger_id INT NOT NULL REFERENCES passengers (passenger_id),
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    payment_method VARCHAR(30) NOT NULL CHECK (
        payment_method IN (
            'CREDIT_CARD',
            'DEBIT_CARD',
            'UPI',
            'NET_BANKING',
            'WALLET'
        )
    ),
    payment_status VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (
        payment_status IN (
            'PENDING',
            'COMPLETED',
            'FAILED',
            'REFUNDED'
        )
    ),
    transaction_id VARCHAR(100) UNIQUE,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Index for looking up a passenger's payments
CREATE INDEX idx_payments_passenger ON payments (passenger_id);

CREATE INDEX idx_payments_booking ON payments (booking_id);

-- ============================================================
-- SUMMARY: 3NF COMPLIANCE FOR ALL TABLES
-- ============================================================
--
-- ALL 7 tables satisfy Third Normal Form (3NF):
--
-- 1) FIRST NORMAL FORM (1NF):
--    - Every column stores atomic (indivisible) values.
--    - No column contains arrays, lists, or repeating groups.
--    - Every table has a primary key.
--
-- 2) SECOND NORMAL FORM (2NF):
--    - All tables use a single-column surrogate primary key (SERIAL).
--    - Since no composite primary keys exist, partial functional
--      dependencies are impossible. 2NF is automatically satisfied.
--
-- 3) THIRD NORMAL FORM (3NF):
--    - In every table, each non-key attribute depends ONLY on the
--      primary key and NOT on any other non-key attribute.
--    - Foreign keys (airline_id, airport_id, passenger_id, etc.)
--      reference separate tables, avoiding data redundancy.
--    - No transitive dependencies exist:
--        * passengers: city does not determine email, phone, etc.
--        * airports: city does not determine airport_name uniquely.
--        * flights: airline_id doesn't determine base_price or seats.
--        * bookings: flight_id doesn't determine total_amount.
--        * payments: payment_method doesn't determine amount or status.
--    - All multi-valued facts are separated into their own tables
--      (airlines, airports are separate from flights).
--
-- CONCLUSION: The schema is in 3NF with no redundancy, no partial
-- dependencies, and no transitive dependencies.
-- ============================================================