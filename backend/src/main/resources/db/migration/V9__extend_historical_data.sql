-- ==========================================
-- JOL - Historical Data Extension
-- Migration: V9
-- ==========================================

-- 1. External route identifier

ALTER TABLE routes
    ADD COLUMN external_id UUID;

ALTER TABLE routes
    ADD CONSTRAINT uq_routes_external_id
    UNIQUE (external_id);


-- 2. Historical trip metadata

ALTER TABLE historical_trips
    ADD COLUMN service_date DATE,
    ADD COLUMN source_direction SMALLINT,
    ADD COLUMN start_time INTERVAL,
    ADD COLUMN end_time INTERVAL,
    ADD COLUMN external_vehicle_id UUID;

ALTER TABLE historical_trips
    ADD CONSTRAINT chk_historical_trip_direction
    CHECK (source_direction IN (1, 2));

ALTER TABLE historical_trips
    ADD CONSTRAINT chk_historical_trip_time
    CHECK (
        start_time >= INTERVAL '0 seconds'
        AND end_time >= INTERVAL '0 seconds'
    );


-- 3. Historical stop times

CREATE TABLE historical_stop_times (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    source_trip_id BIGINT NOT NULL,
    stop_id BIGINT NOT NULL,
    stop_sequence INTEGER NOT NULL,

    arrival_time INTERVAL NOT NULL,
    departure_time INTERVAL NOT NULL,

    CONSTRAINT fk_historical_stop_time_trip
        FOREIGN KEY (source_trip_id)
        REFERENCES historical_trips(source_trip_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_historical_stop_time_stop
        FOREIGN KEY (stop_id)
        REFERENCES stops(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_historical_stop_sequence
        CHECK (stop_sequence >= 0),

    CONSTRAINT chk_historical_stop_time
        CHECK (
            arrival_time >= INTERVAL '0 seconds'
            AND departure_time >= arrival_time
        ),

    CONSTRAINT uq_historical_trip_stop_sequence
        UNIQUE (source_trip_id, stop_sequence)
);


-- 4. Segment observation stop references

ALTER TABLE segment_observations
    ADD COLUMN start_stop_id BIGINT,
    ADD COLUMN end_stop_id BIGINT;

ALTER TABLE segment_observations
    ADD CONSTRAINT fk_observation_start_stop
        FOREIGN KEY (start_stop_id)
        REFERENCES stops(id)
        ON DELETE RESTRICT,

    ADD CONSTRAINT fk_observation_end_stop
        FOREIGN KEY (end_stop_id)
        REFERENCES stops(id)
        ON DELETE RESTRICT;


-- ==========================================
-- INDEXES
-- ==========================================

CREATE INDEX idx_historical_trips_service_date
    ON historical_trips (service_date);

CREATE INDEX idx_historical_trips_vehicle
    ON historical_trips (external_vehicle_id);

CREATE INDEX idx_historical_stop_times_stop
    ON historical_stop_times (stop_id);

CREATE INDEX idx_observations_start_stop
    ON segment_observations (start_stop_id);

CREATE INDEX idx_observations_end_stop
    ON segment_observations (end_stop_id);

CREATE INDEX idx_observations_trip_segment
    ON segment_observations (
        source_trip_id,
        segment_number
    );