
-- ==========================================
-- JOL - Real-time Vehicle Monitoring
-- Migration: V4
-- ==========================================

-- 1. Vehicle GPS positions
CREATE TABLE vehicle_positions (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_id BIGINT NOT NULL,
    trip_id BIGINT,
    location GEOMETRY(Point, 4326) NOT NULL,
    speed_kmh DOUBLE PRECISION,
    heading DOUBLE PRECISION,
    accuracy_meters DOUBLE PRECISION,
    recorded_at TIMESTAMPTZ NOT NULL,
    received_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,
    source VARCHAR(30) NOT NULL,

    CONSTRAINT fk_position_vehicle
        FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_position_trip
        FOREIGN KEY (trip_id)
        REFERENCES trips(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_position_coordinates
        CHECK (
            NOT ST_IsEmpty(location)
            AND ST_X(location) BETWEEN -180 AND 180
            AND ST_Y(location) BETWEEN -90 AND 90
        ),

    CONSTRAINT chk_position_speed
        CHECK (speed_kmh BETWEEN 0 AND 200),

    CONSTRAINT chk_position_heading
        CHECK (heading >= 0 AND heading < 360),

    CONSTRAINT chk_position_accuracy
        CHECK (
            accuracy_meters >= 0
            AND accuracy_meters < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT chk_position_source
        CHECK (source IN (
            'GPS',
            'SIMULATOR',
            'EXTERNAL_API',
            'MANUAL'
        )),

    CONSTRAINT uq_vehicle_position
        UNIQUE (vehicle_id, recorded_at, source)
);

-- 2. Passenger occupancy records
CREATE TABLE occupancy_records (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_id BIGINT NOT NULL,
    trip_id BIGINT,
    passenger_count INTEGER NOT NULL,
    capacity_snapshot INTEGER NOT NULL,
    source VARCHAR(30) NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL,
    received_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_occupancy_vehicle
        FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_occupancy_trip
        FOREIGN KEY (trip_id)
        REFERENCES trips(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_passenger_count
        CHECK (passenger_count >= 0),

    CONSTRAINT chk_occupancy_capacity
        CHECK (capacity_snapshot > 0),

    CONSTRAINT chk_occupancy_source
        CHECK (source IN (
            'SENSOR',
            'TICKETING',
            'MANUAL',
            'PASSENGER_REPORT',
            'ESTIMATION',
            'SIMULATOR'
        )),

    CONSTRAINT uq_occupancy_record
        UNIQUE (vehicle_id, recorded_at, source)
);

-- ==========================================
-- INDEXES
-- ==========================================

-- Spatial search
CREATE INDEX idx_vehicle_positions_location
    ON vehicle_positions USING GIST (location);

-- Latest vehicle position and movement history
CREATE INDEX idx_vehicle_positions_vehicle_time
    ON vehicle_positions (vehicle_id, recorded_at DESC);

-- Trip movement history
CREATE INDEX idx_vehicle_positions_trip_time
    ON vehicle_positions (trip_id, recorded_at DESC);

-- Latest passenger occupancy
CREATE INDEX idx_occupancy_vehicle_time
    ON occupancy_records (vehicle_id, recorded_at DESC);

-- Trip occupancy history
CREATE INDEX idx_occupancy_trip_time
    ON occupancy_records (trip_id, recorded_at DESC);
