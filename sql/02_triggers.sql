-- ============================================================
-- AIR TICKET RESERVATION SYSTEM — TRIGGERS
-- ============================================================
-- All triggers use PL/pgSQL (PostgreSQL procedural language).
-- DROP TRIGGER IF EXISTS is used so this file can be re-run safely.
-- ============================================================


-- ============================================================
-- TRIGGER 1: Auto-decrement available seats on new booking
-- ============================================================
-- When a new booking is inserted with status 'CONFIRMED',
-- the corresponding flight's available_seats is decremented by 1.
-- Raises an exception if no seats are available.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_update_available_seats()
RETURNS TRIGGER AS $$
BEGIN
    -- Only decrement if the booking is confirmed
    IF NEW.booking_status = 'CONFIRMED' THEN
        -- Check if seats are available
        IF (SELECT available_seats FROM flights WHERE flight_id = NEW.flight_id) <= 0 THEN
            RAISE EXCEPTION 'No available seats on flight ID %', NEW.flight_id;
        END IF;

        -- Decrement available seats
        UPDATE flights
        SET available_seats = available_seats - 1
        WHERE flight_id = NEW.flight_id;

        RAISE NOTICE 'Seat decremented for flight ID %. Booking ID: %', NEW.flight_id, NEW.booking_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_available_seats ON bookings;

CREATE TRIGGER trg_update_available_seats
    AFTER INSERT ON bookings
    FOR EACH ROW
    EXECUTE FUNCTION fn_update_available_seats();


-- ============================================================
-- TRIGGER 2: Restore seats when a booking is cancelled
-- ============================================================
-- When a booking's status changes to 'CANCELLED',
-- the flight's available_seats is incremented by 1.
-- Also cancels the associated ticket if one exists.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_restore_seats_on_cancel()
RETURNS TRIGGER AS $$
BEGIN
    -- Only act when status changes TO 'CANCELLED'
    IF OLD.booking_status <> 'CANCELLED' AND NEW.booking_status = 'CANCELLED' THEN
        -- Restore the seat
        UPDATE flights
        SET available_seats = available_seats + 1
        WHERE flight_id = NEW.flight_id;

        -- Cancel the associated ticket (if exists)
        UPDATE tickets
        SET ticket_status = 'CANCELLED'
        WHERE booking_id = NEW.booking_id AND ticket_status = 'ISSUED';

        RAISE NOTICE 'Seat restored for flight ID %. Booking ID % cancelled.', NEW.flight_id, NEW.booking_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_restore_seats_on_cancel ON bookings;

CREATE TRIGGER trg_restore_seats_on_cancel
    AFTER UPDATE ON bookings
    FOR EACH ROW
    EXECUTE FUNCTION fn_restore_seats_on_cancel();


-- ============================================================
-- TRIGGER 3: Auto-issue ticket when payment is completed
-- ============================================================
-- When a payment record is inserted or updated with status
-- 'COMPLETED', a ticket is automatically generated for the
-- associated booking.
-- Ticket number format: TKT-<booking_id>-<random_suffix>
-- ============================================================

CREATE OR REPLACE FUNCTION fn_issue_ticket_on_payment()
RETURNS TRIGGER AS $$
DECLARE
    v_ticket_number VARCHAR(20);
    v_ticket_exists INT;
BEGIN
    -- Only act when payment status is COMPLETED
    IF NEW.payment_status = 'COMPLETED' THEN
        -- Check if a ticket already exists for this booking
        SELECT COUNT(*) INTO v_ticket_exists
        FROM tickets
        WHERE booking_id = NEW.booking_id;

        IF v_ticket_exists = 0 THEN
            -- Generate a unique ticket number
            v_ticket_number := 'TKT-' || NEW.booking_id || '-' || LPAD(FLOOR(RANDOM() * 10000)::TEXT, 4, '0');

            -- Insert the ticket
            INSERT INTO tickets (ticket_number, booking_id, ticket_status, issue_date)
            VALUES (v_ticket_number, NEW.booking_id, 'ISSUED', CURRENT_TIMESTAMP);

            -- Update booking status to COMPLETED
            UPDATE bookings
            SET booking_status = 'COMPLETED'
            WHERE booking_id = NEW.booking_id;

            RAISE NOTICE 'Ticket % issued for booking ID %', v_ticket_number, NEW.booking_id;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_issue_ticket_on_payment ON payments;

CREATE TRIGGER trg_issue_ticket_on_payment
    AFTER INSERT ON payments
    FOR EACH ROW
    EXECUTE FUNCTION fn_issue_ticket_on_payment();

-- Also trigger on UPDATE (e.g., payment status changes from PENDING → COMPLETED)
DROP TRIGGER IF EXISTS trg_issue_ticket_on_payment_update ON payments;

CREATE TRIGGER trg_issue_ticket_on_payment_update
    AFTER UPDATE ON payments
    FOR EACH ROW
    EXECUTE FUNCTION fn_issue_ticket_on_payment();


-- ============================================================
-- TRIGGER 4: Auto-update payment timestamp on status change
-- ============================================================
-- Whenever a payment record is updated, the payment_date
-- is automatically set to the current timestamp.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_update_payment_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    -- Update the payment_date to current time on any status change
    IF OLD.payment_status <> NEW.payment_status THEN
        NEW.payment_date := CURRENT_TIMESTAMP;
        RAISE NOTICE 'Payment ID % timestamp updated. Status: % → %',
            NEW.payment_id, OLD.payment_status, NEW.payment_status;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_payment_timestamp ON payments;

CREATE TRIGGER trg_update_payment_timestamp
    BEFORE UPDATE ON payments
    FOR EACH ROW
    EXECUTE FUNCTION fn_update_payment_timestamp();


-- ============================================================
-- TRIGGER 5 (BONUS): Log passenger creation timestamp
-- ============================================================
-- Ensures created_at is always set to CURRENT_TIMESTAMP on insert
-- even if a different value is provided.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_set_passenger_created_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.created_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_set_passenger_created_at ON passengers;

CREATE TRIGGER trg_set_passenger_created_at
    BEFORE INSERT ON passengers
    FOR EACH ROW
    EXECUTE FUNCTION fn_set_passenger_created_at();
