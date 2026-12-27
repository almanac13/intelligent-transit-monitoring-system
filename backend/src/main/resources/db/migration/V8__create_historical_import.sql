-- ==========================================
-- JOL - Historical Data Import
-- Migration: V8
-- ==========================================

-- 1. Import batches

CREATE TABLE import_batches (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    file_name VARCHAR(255) NOT NULL,
    file_sha256 CHAR(64) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'QUEUED',

    total_rows INTEGER NOT NULL DEFAULT 0,
    accepted_rows INTEGER NOT NULL DEFAULT 0,
    flagged_rows INTEGER NOT NULL DEFAULT 0,
    rejected_rows INTEGER NOT NULL DEFAULT 0,

    failure_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    finished_at TIMESTAMPTZ,

    CONSTRAINT chk_import_status
        CHECK (status IN (
            'QUEUED',
            'RUNNING',
            'COMPLETED',
            'FAILED',
            'INTERRUPTED'
        )),

    CONSTRAINT chk_import_non_negative
        CHECK (
            total_rows >= 0
            AND accepted_rows >= 0
            AND flagged_rows >= 0
            AND rejected_rows >= 0
        ),

    CONSTRAINT chk_import_reconciliation
        CHECK (
            total_rows = accepted_rows
                       + flagged_rows
                       + rejected_rows
        )
);

CREATE UNIQUE INDEX uq_import_active_file
    ON import_batches (file_sha256)
    WHERE status IN ('QUEUED', 'RUNNING', 'COMPLETED');

-- 2. Historical trips

CREATE TABLE historical_trips (
    source_trip_id BIGINT PRIMARY KEY,
    route_id BIGINT,

    CONSTRAINT fk_historical_trip_route
        FOREIGN KEY (route_id)
        REFERENCES routes(id)
        ON DELETE RESTRICT
);

CREATE INDEX idx_historical_trips_route
    ON historical_trips (route_id);


-- 3. Segment observations

CREATE TABLE segment_observations (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    import_batch_id BIGINT NOT NULL,
    source_row INTEGER NOT NULL,

    source_trip_id BIGINT NOT NULL,
    service_date DATE NOT NULL,

    device_id INTEGER NOT NULL,
    device_guid UUID NOT NULL,

    source_direction SMALLINT NOT NULL,
    segment_number INTEGER NOT NULL,

    start_stop_code INTEGER NOT NULL,
    end_stop_code INTEGER NOT NULL,

    start_stop_guid UUID NOT NULL,
    end_stop_guid UUID NOT NULL,

    started_at TIMESTAMP NOT NULL,
    arrived_at TIMESTAMP NOT NULL,
    departed_at TIMESTAMP NOT NULL,

    run_time_seconds INTEGER NOT NULL,
    dwell_time_seconds INTEGER NOT NULL,

    quality_flags VARCHAR(200),

    CONSTRAINT fk_observation_batch
        FOREIGN KEY (import_batch_id)
        REFERENCES import_batches(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_observation_trip
        FOREIGN KEY (source_trip_id)
        REFERENCES historical_trips(source_trip_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_observation_direction
        CHECK (source_direction IN (1, 2)),

    CONSTRAINT chk_observation_durations
        CHECK (
            run_time_seconds >= 0
            AND dwell_time_seconds >= 0
        ),

    CONSTRAINT chk_observation_source_row
        CHECK (source_row > 0),

    CONSTRAINT uq_observation_source_row
        UNIQUE (import_batch_id, source_row),

    CONSTRAINT uq_segment_observation
        UNIQUE (
            source_trip_id,
            segment_number,
            start_stop_code,
            end_stop_code,
            started_at
        )
);

-- Indexes for analytics

CREATE INDEX idx_observations_stop_pair
    ON segment_observations (
        source_direction,
        start_stop_code,
        end_stop_code
    );

CREATE INDEX idx_observations_service_date
    ON segment_observations (service_date);

CREATE INDEX idx_observations_batch
    ON segment_observations (import_batch_id);

-- 4. Rejected import rows

CREATE TABLE import_rejected_rows (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    import_batch_id BIGINT NOT NULL,
    source_row INTEGER NOT NULL,

    reason VARCHAR(50) NOT NULL,
    raw_line TEXT NOT NULL,

    CONSTRAINT fk_rejected_batch
        FOREIGN KEY (import_batch_id)
        REFERENCES import_batches(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_rejected_source_row
        CHECK (source_row > 0),

    CONSTRAINT uq_rejected_row
        UNIQUE (import_batch_id, source_row)
);