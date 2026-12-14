
-- ==========================================
-- JOL - Incident Management
-- Migration: V6
-- ==========================================

-- 1. Incidents
CREATE TABLE incidents (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    vehicle_id BIGINT,
    trip_id BIGINT,
    route_direction_id BIGINT,

    incident_type VARCHAR(40) NOT NULL,
    severity VARCHAR(20) NOT NULL DEFAULT 'MEDIUM',
    status VARCHAR(30) NOT NULL DEFAULT 'OPEN',
    source VARCHAR(30) NOT NULL,

    title VARCHAR(255) NOT NULL,
    description TEXT,

    location GEOMETRY(Point, 4326),

    reported_by BIGINT,
    assigned_to BIGINT,

    detected_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    acknowledged_at TIMESTAMPTZ,
    resolved_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_incident_vehicle
        FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_incident_trip
        FOREIGN KEY (trip_id)
        REFERENCES trips(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_incident_direction
        FOREIGN KEY (route_direction_id)
        REFERENCES route_directions(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_incident_reporter
        FOREIGN KEY (reported_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_incident_assignee
        FOREIGN KEY (assigned_to)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_incident_type
        CHECK (incident_type IN (
            'DELAY',
            'ROUTE_DEVIATION',
            'OVERCROWDING',
            'BREAKDOWN',
            'GPS_SIGNAL_LOSS',
            'ACCIDENT',
            'SERVICE_DISRUPTION',
            'OTHER'
        )),

    CONSTRAINT chk_incident_severity
        CHECK (severity IN (
            'LOW',
            'MEDIUM',
            'HIGH',
            'CRITICAL'
        )),

    CONSTRAINT chk_incident_status
        CHECK (status IN (
            'OPEN',
            'ACKNOWLEDGED',
            'IN_PROGRESS',
            'RESOLVED',
            'CLOSED',
            'DISMISSED'
        )),

    CONSTRAINT chk_incident_source
        CHECK (source IN (
            'AUTOMATIC',
            'DISPATCHER',
            'PASSENGER',
            'EXTERNAL_API',
            'SIMULATOR'
        )),

    CONSTRAINT chk_incident_title
        CHECK (LENGTH(TRIM(title)) > 0),

    CONSTRAINT chk_incident_coordinates
        CHECK (
            location IS NULL
            OR (
                NOT ST_IsEmpty(location)
                AND ST_X(location) BETWEEN -180 AND 180
                AND ST_Y(location) BETWEEN -90 AND 90
            )
        ),

    CONSTRAINT chk_incident_acknowledged_time
        CHECK (
            acknowledged_at IS NULL
            OR acknowledged_at >= detected_at
        ),

    CONSTRAINT chk_incident_resolved_time
        CHECK (
            resolved_at IS NULL
            OR (
                resolved_at >= detected_at
                AND (
                    acknowledged_at IS NULL
                    OR resolved_at >= acknowledged_at
                )
            )
        ),

    CONSTRAINT chk_incident_resolution
        CHECK (
            status NOT IN ('RESOLVED', 'CLOSED')
            OR resolved_at IS NOT NULL
        )
);

-- 2. Passenger reports
CREATE TABLE passenger_reports (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    user_id BIGINT,
    vehicle_id BIGINT,
    trip_id BIGINT,
    stop_id BIGINT,
    incident_id BIGINT,

    report_type VARCHAR(40) NOT NULL,
    description TEXT NOT NULL,

    location GEOMETRY(Point, 4326),

    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',

    submitted_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    reviewed_at TIMESTAMPTZ,
    reviewed_by BIGINT,

    CONSTRAINT fk_report_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_report_vehicle
        FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_report_trip
        FOREIGN KEY (trip_id)
        REFERENCES trips(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_report_stop
        FOREIGN KEY (stop_id)
        REFERENCES stops(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_report_incident
        FOREIGN KEY (incident_id)
        REFERENCES incidents(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_report_reviewer
        FOREIGN KEY (reviewed_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_report_type
        CHECK (report_type IN (
            'DELAY',
            'OVERCROWDING',
            'BREAKDOWN',
            'MISSED_STOP',
            'UNSAFE_DRIVING',
            'SERVICE_QUALITY',
            'OTHER'
        )),

    CONSTRAINT chk_report_status
        CHECK (status IN (
            'PENDING',
            'REVIEWED',
            'ACCEPTED',
            'REJECTED'
        )),

    CONSTRAINT chk_report_description
        CHECK (LENGTH(TRIM(description)) > 0),

    CONSTRAINT chk_report_coordinates
        CHECK (
            location IS NULL
            OR (
                NOT ST_IsEmpty(location)
                AND ST_X(location) BETWEEN -180 AND 180
                AND ST_Y(location) BETWEEN -90 AND 90
            )
        ),

    CONSTRAINT chk_report_review_time
        CHECK (
            reviewed_at IS NULL
            OR reviewed_at >= submitted_at
        ),

    CONSTRAINT chk_report_review
        CHECK (
            status = 'PENDING'
            OR (
                reviewed_at IS NOT NULL
                AND reviewed_by IS NOT NULL
            )
        )
);

-- 3. Dispatcher actions
CREATE TABLE dispatcher_actions (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    incident_id BIGINT NOT NULL,
    dispatcher_id BIGINT NOT NULL,

    action_type VARCHAR(40) NOT NULL,
    description TEXT NOT NULL,

    previous_status VARCHAR(30),
    new_status VARCHAR(30),

    performed_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_action_incident
        FOREIGN KEY (incident_id)
        REFERENCES incidents(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_action_dispatcher
        FOREIGN KEY (dispatcher_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_action_type
        CHECK (action_type IN (
            'ACKNOWLEDGE',
            'ASSIGN',
            'CONTACT_DRIVER',
            'REPLACE_VEHICLE',
            'ADJUST_SCHEDULE',
            'REQUEST_ASSISTANCE',
            'UPDATE_SEVERITY',
            'ADD_NOTE',
            'RESOLVE',
            'CLOSE',
            'DISMISS',
            'OTHER'
        )),

    CONSTRAINT chk_action_description
        CHECK (LENGTH(TRIM(description)) > 0),

    CONSTRAINT chk_action_previous_status
        CHECK (previous_status IN (
            'OPEN',
            'ACKNOWLEDGED',
            'IN_PROGRESS',
            'RESOLVED',
            'CLOSED',
            'DISMISSED'
        )),

    CONSTRAINT chk_action_new_status
        CHECK (new_status IN (
            'OPEN',
            'ACKNOWLEDGED',
            'IN_PROGRESS',
            'RESOLVED',
            'CLOSED',
            'DISMISSED'
        ))
);

-- ==========================================
-- INDEXES
-- ==========================================

CREATE INDEX idx_incidents_vehicle
    ON incidents (vehicle_id);

CREATE INDEX idx_incidents_trip
    ON incidents (trip_id);

CREATE INDEX idx_incidents_direction
    ON incidents (route_direction_id);

CREATE INDEX idx_incidents_status_severity
    ON incidents (status, severity);

CREATE INDEX idx_incidents_detected_at
    ON incidents (detected_at DESC);

CREATE INDEX idx_incidents_assigned_to
    ON incidents (assigned_to);

CREATE INDEX idx_incidents_location
    ON incidents USING GIST (location);

CREATE INDEX idx_passenger_reports_user
    ON passenger_reports (user_id);

CREATE INDEX idx_passenger_reports_incident
    ON passenger_reports (incident_id);

CREATE INDEX idx_passenger_reports_status_time
    ON passenger_reports (status, submitted_at DESC);

CREATE INDEX idx_dispatcher_actions_incident_time
    ON dispatcher_actions (incident_id, performed_at);

CREATE INDEX idx_dispatcher_actions_dispatcher
    ON dispatcher_actions (dispatcher_id);
