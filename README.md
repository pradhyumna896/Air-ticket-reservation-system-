# AeroBook — Air Ticket Reservation System

A full-stack flight search, seat selection, and ticket reservation web application built with **Flask** and **PostgreSQL**. The database is normalized to **Third Normal Form (3NF)** and uses PL/pgSQL triggers and SQL views to manage seat inventory, payments, ticket generation, and cancellations.

## Features

- **Flight Search & Sorting**: Search scheduled flights by departure city, destination city, travel date, and cabin class, with sorting by price (ascending/descending) or departure time.
- **Cabin Class Pricing**: Supports `Economy` (`1.0x`), `Business` (`2.5x`), and `First` (`5.0x`) fare multipliers.
- **Interactive Seat Selection**: Displays available and occupied seats for each flight.
- **Medical Emergency Quota**: Reserves the last `3` seats on a flight (`EMERGENCY_SEAT_QUOTA = 3`) for passengers selecting the medical emergency option with verification details.
- **Automated Database Workflows (PostgreSQL Triggers)**:
  - Decrements `available_seats` when a booking is confirmed.
  - Restores `available_seats` and cancels issued tickets when a booking is cancelled.
  - Automatically generates a ticket (`TKT-<booking_id>-<suffix>`) and marks the booking `COMPLETED` when payment is recorded as `COMPLETED`.
- **Booking & Ticket History**: View booked tickets, confirmation details, and cancel reservations from the **My Tickets** page.

## Tech Stack

- **Backend**: Python, Flask (`Flask>=3.0.0`, `Werkzeug>=3.0.1`)
- **Database**: PostgreSQL (`psycopg2-binary>=2.9.12`)
- **Configuration**: `python-dotenv>=1.0.0`
- **Frontend**: Jinja2 templates, HTML5, CSS3 (`static/css/style.css`)

## Project Structure

```text
air-ticket-reservation/
├── app.py                        # Flask routes and application logic
├── config.py                     # Environment-based configuration and DB connection
├── requirements.txt              # Python dependencies
├── .env.example                  # Template for required environment variables
├── .gitignore                    # Git ignore rules
├── LICENSE                       # MIT License
├── generate_specific_routes.py   # Seed helper for high-density routes
├── seed_massive_flights.py       # Seed helper across priority Indian airports
├── seed_more_flights.py          # Seed helper for 30-day flight schedules
├── sql/
│   ├── 01_schema.sql             # 3NF tables and indexes
│   ├── 02_triggers.sql           # PL/pgSQL trigger functions and triggers
│   ├── 03_views.sql              # Flight schedule, availability, and booking views
│   ├── 04_seed_data.sql          # Initial airports, airlines, passengers, and flights
│   ├── 05_queries.sql            # Reference SQL queries
│   ├── 06_alter_bookings.sql     # View updates for medical requirement fields
│   ├── 07_add_flight_class.sql   # Adds flight_class column and updates view
│   └── 08_analytics_queries.sql  # Airline, flight, and cabin-class analytics queries
├── static/
│   └── css/
│       └── style.css             # Application styling
└── templates/                    # Jinja2 HTML templates
    ├── base.html
    ├── book.html
    ├── confirmation.html
    ├── dashboard.html
    ├── index.html
    ├── login.html
    ├── pay.html
    ├── search_results.html
    └── tickets.html
```

## Getting Started

### 1. Prerequisites

- Python 3.10+
- PostgreSQL 14+

### 2. Clone and Install Dependencies

```bash
git clone <your-repository-url>
cd air-ticket-reservation
python -m venv .venv
```

Activate the virtual environment:

- **Windows (PowerShell)**:
  ```powershell
  .\.venv\Scripts\Activate.ps1
  ```
- **macOS / Linux**:
  ```bash
  source .venv/bin/activate
  ```

Install Python packages:

```bash
pip install -r requirements.txt
```

### 3. Configure Environment Variables

Copy `.env.example` to `.env` and update the values for your local PostgreSQL instance:

```bash
cp .env.example .env
```

On Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

Variables in `.env`:

```env
SECRET_KEY=your-secret-key-here
DB_HOST=localhost
DB_NAME=airreserve_1
DB_USER=postgres
DB_PASSWORD=your-postgres-password
DB_PORT=5432
```

### 4. Set Up the PostgreSQL Database

Create the database (default: `airreserve_1`) and run the SQL scripts in order:

```bash
createdb -U postgres airreserve_1
psql -U postgres -d airreserve_1 -f sql/01_schema.sql
psql -U postgres -d airreserve_1 -f sql/02_triggers.sql
psql -U postgres -d airreserve_1 -f sql/03_views.sql
psql -U postgres -d airreserve_1 -f sql/04_seed_data.sql
```

Then ensure the `bookings` table has the `requirement_type` and `medical_concern` columns before applying the migration views:

```sql
ALTER TABLE bookings
    ADD COLUMN IF NOT EXISTS requirement_type VARCHAR(20) DEFAULT 'GENERAL',
    ADD COLUMN IF NOT EXISTS medical_concern TEXT;
```

```bash
psql -U postgres -d airreserve_1 -f sql/06_alter_bookings.sql
psql -U postgres -d airreserve_1 -f sql/07_add_flight_class.sql
```

*(Optional)* Populate additional upcoming flights using any of the Python seed scripts:

```bash
python seed_more_flights.py
python seed_massive_flights.py
python generate_specific_routes.py
```

### 5. Run the Application

```bash
python app.py
```

Open `http://127.0.0.1:5000` in your browser.

## License

This project is licensed under the [MIT License](LICENSE).
