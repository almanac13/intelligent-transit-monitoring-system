
-- ==========================================
-- JOL - Transport Operations
-- Migration: V3
-- ==========================================

-- 1. Drivers
CREATE TABLE drivers (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_number VARCHAR(50) NOT NULL UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    license_number VARCHAR(50) NOT NULL UNIQUE,
    phone_number VARCHAR(30),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Driver shifts
CREATE TABLE shifts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    driver_id BIGINT NOT NULL,
    vehicle_id BIGINT NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'SCHEDULED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_shift_driver
        FOREIGN KEY (driver_id)
        REFERENCES drivers(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_shift_vehicle
        FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_shift_time
        CHECK (end_time > start_time),

    CONSTRAINT chk_shift_status
        CHECK (status IN (
            'SCHEDULED',
            'ACTIVE',
            'COMPLETED',
            'CANCELLED'
        ))
);

-- 3. Trips
CREATE TABLE trips (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shift_id BIGINT NOT NULL,
    route_direction_id BIGINT NOT NULL,
    scheduled_start TIMESTAMPTZ NOT NULL,
    scheduled_end TIMESTAMPTZ NOT NULL,
    actual_start TIMESTAMPTZ,
    actual_end TIMESTAMPTZ,
    status VARCHAR(30) NOT NULL DEFAULT 'SCHEDULED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_trip_shift
        FOREIGN KEY (shift_id)
        REFERENCES shifts(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_trip_direction
        FOREIGN KEY (route_direction_id)
        REFERENCES route_directions(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_trip_scheduled_time
        CHECK (scheduled_end > scheduled_start),

    CONSTRAINT chk_trip_actual_time
        CHECK (
            actual_end IS NULL
            OR (
                actual_start IS NOT NULL
                AND actual_end >= actual_start
            )
        ),

    CONSTRAINT chk_trip_status
        CHECK (status IN (
            'SCHEDULED',
            'IN_PROGRESS',
            'COMPLETED',
            'CANCELLED'
        )),

    CONSTRAINT uq_trip_direction
        UNIQUE (id, route_direction_id)
);

-- Ensure a trip stop belongs to the trip's route
ALTER TABLE route_stops
    ADD CONSTRAINT uq_route_stop_direction
    UNIQUE (id, route_direction_id);

-- 4. Trip stop times
CREATE TABLE trip_stop_times (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id BIGINT NOT NULL,
    route_stop_id BIGINT NOT NULL,
    route_direction_id BIGINT NOT NULL,
    scheduled_arrival TIMESTAMPTZ NOT NULL,
    scheduled_departure TIMESTAMPTZ NOT NULL,
    actual_arrival TIMESTAMPTZ,
    actual_departure TIMESTAMPTZ,

    CONSTRAINT fk_stop_time_trip
        FOREIGN KEY (trip_id, route_direction_id)
        REFERENCES trips(id, route_direction_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_stop_time_route_stop
        FOREIGN KEY (route_stop_id, route_direction_id)
        REFERENCES route_stops(id, route_direction_id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_trip_stop
        UNIQUE (trip_id, route_stop_id),

    CONSTRAINT chk_scheduled_stop_time
        CHECK (scheduled_departure >= scheduled_arrival),

    CONSTRAINT chk_actual_stop_time
        CHECK (
            actual_departure IS NULL
            OR (
                actual_arrival IS NOT NULL
                AND actual_departure >= actual_arrival
            )
        )
);

-- ==========================================
-- INDEXES
-- ==========================================

CREATE INDEX idx_shifts_driver_time
    ON shifts (driver_id, start_time);

CREATE INDEX idx_shifts_vehicle_time
    ON shifts (vehicle_id, start_time);

CREATE INDEX idx_trips_shift
    ON trips (shift_id);

CREATE INDEX idx_trips_direction_time
    ON trips (route_direction_id, scheduled_start);

CREATE INDEX idx_trips_status
    ON trips (status);

CREATE INDEX idx_trip_stop_times_route_stop
    ON trip_stop_times (route_stop_id, route_direction_id);

CREATE INDEX idx_trip_stop_times_arrival
    ON trip_stop_times (scheduled_arrival);
