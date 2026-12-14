
-- ==========================================
-- JOL - Intelligent Analytics
-- Migration: V7
-- ==========================================

-- 1. ETA predictions
CREATE TABLE eta_predictions (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    trip_id BIGINT NOT NULL,
    route_stop_id BIGINT NOT NULL,
    route_direction_id BIGINT NOT NULL,

    predicted_arrival TIMESTAMPTZ NOT NULL,

    predicted_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    confidence_score DOUBLE PRECISION,

    prediction_method VARCHAR(30) NOT NULL,
    model_version VARCHAR(100) NOT NULL,

    CONSTRAINT fk_eta_trip
        FOREIGN KEY (trip_id, route_direction_id)
        REFERENCES trips(id, route_direction_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_eta_route_stop
        FOREIGN KEY (route_stop_id, route_direction_id)
        REFERENCES route_stops(id, route_direction_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_eta_arrival
        CHECK (predicted_arrival >= predicted_at),

    CONSTRAINT chk_eta_confidence
        CHECK (confidence_score BETWEEN 0 AND 1),

    CONSTRAINT chk_eta_method
        CHECK (prediction_method IN (
            'SCHEDULE_BASED',
            'DISTANCE_SPEED',
            'HISTORICAL_AVERAGE',
            'MACHINE_LEARNING',
            'HYBRID'
        )),

    CONSTRAINT chk_eta_model_version
        CHECK (LENGTH(TRIM(model_version)) > 0),

    CONSTRAINT uq_eta_prediction
        UNIQUE (
            trip_id,
            route_stop_id,
            predicted_at,
            prediction_method,
            model_version
        )
);

-- 2. Aggregated route performance metrics
CREATE TABLE route_metrics (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    route_direction_id BIGINT NOT NULL,

    period_start TIMESTAMPTZ NOT NULL,
    period_end TIMESTAMPTZ NOT NULL,

    total_trips INTEGER NOT NULL DEFAULT 0,
    completed_trips INTEGER NOT NULL DEFAULT 0,
    cancelled_trips INTEGER NOT NULL DEFAULT 0,

    avg_delay_seconds DOUBLE PRECISION,
    on_time_percentage DOUBLE PRECISION,
    avg_occupancy_percentage DOUBLE PRECISION,

    total_incidents INTEGER NOT NULL DEFAULT 0,
    avg_resolution_seconds DOUBLE PRECISION,

    calculated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_metrics_direction
        FOREIGN KEY (route_direction_id)
        REFERENCES route_directions(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_metrics_period
        CHECK (period_end > period_start),

    CONSTRAINT chk_metrics_total_trips
        CHECK (total_trips >= 0),

    CONSTRAINT chk_metrics_completed_trips
        CHECK (completed_trips >= 0),

    CONSTRAINT chk_metrics_cancelled_trips
        CHECK (cancelled_trips >= 0),

    CONSTRAINT chk_metrics_trip_counts
        CHECK (
            completed_trips + cancelled_trips <= total_trips
        ),

    CONSTRAINT chk_metrics_avg_delay
        CHECK (
            avg_delay_seconds > '-Infinity'::DOUBLE PRECISION
            AND avg_delay_seconds < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT chk_metrics_on_time
        CHECK (on_time_percentage BETWEEN 0 AND 100),

    CONSTRAINT chk_metrics_occupancy
        CHECK (
            avg_occupancy_percentage >= 0
            AND avg_occupancy_percentage
                < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT chk_metrics_incidents
        CHECK (total_incidents >= 0),

    CONSTRAINT chk_metrics_resolution
        CHECK (
            avg_resolution_seconds >= 0
            AND avg_resolution_seconds
                < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT uq_route_metrics_period
        UNIQUE (
            route_direction_id,
            period_start,
            period_end
        )
);

-- ==========================================
-- INDEXES
-- ==========================================

CREATE INDEX idx_eta_trip_stop_time
    ON eta_predictions (
        trip_id,
        route_stop_id,
        predicted_at DESC
    );

CREATE INDEX idx_eta_route_stop
    ON eta_predictions (route_stop_id, route_direction_id);

CREATE INDEX idx_eta_direction_time
    ON eta_predictions (
        route_direction_id,
        predicted_at DESC
    );

CREATE INDEX idx_eta_model_version
    ON eta_predictions (model_version);

CREATE INDEX idx_route_metrics_direction_time
    ON route_metrics (
        route_direction_id,
        period_start DESC
    );

CREATE INDEX idx_route_metrics_period
    ON route_metrics (period_start, period_end);
