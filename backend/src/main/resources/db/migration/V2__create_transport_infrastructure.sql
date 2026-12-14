-- 1.Routes
CREATE TABLE routes(
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    route_number VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

--2. Route directions
CREATE TABLE route_directions(
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    route_id BIGINT NOT NULL,
    direction SMALLINT NOT NULL,
    headsign VARCHAR(255) NOT NULL,
    path GEOMETRY(LineString, 4326),
    distance_meters DOUBLE PRECISION,

    CONSTRAINT fk_direction_route 
        FOREIGN KEY (route_id) 
        REFERENCES routes(id) 
        ON DELETE RESTRICT,

    CONSTRAINT chk_direction 
        CHECK (direction IN (0, 1)),

    CONSTRAINT uq_route_direction
        UNIQUE (route_id, direction),

    CONSTRAINT chk_route_distance
        CHECK (distance_meters >= 0)
);

-- 3. Bus stops
CREATE TABLE stops (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    stop_code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    location GEOMETRY(Point, 4326) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_stop_coordinates
        CHECK (
            NOT ST_IsEmpty(location)
            AND ST_X(location) BETWEEN -180 AND 180
            AND ST_Y(location) BETWEEN -90 AND 90
        )
);

-- 4. Ordered route stops
CREATE TABLE route_stops (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    route_direction_id BIGINT NOT NULL,
    stop_id BIGINT NOT NULL,
    stop_sequence INTEGER NOT NULL,
    distance_from_start_meters DOUBLE PRECISION,

    CONSTRAINT fk_route_stop_direction
        FOREIGN KEY (route_direction_id)
        REFERENCES route_directions(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_route_stop_stop
        FOREIGN KEY (stop_id)
        REFERENCES stops(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_route_stop_sequence
        UNIQUE (route_direction_id, stop_sequence),

    CONSTRAINT chk_stop_sequence
        CHECK (stop_sequence > 0),

    CONSTRAINT chk_stop_distance
        CHECK (distance_from_start_meters >= 0)
);

-- 5. Vehicles
CREATE TABLE vehicles (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fleet_number VARCHAR(50) NOT NULL UNIQUE,
    plate_number VARCHAR(20) NOT NULL UNIQUE,
    model VARCHAR(100),
    capacity INTEGER NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_vehicle_capacity
        CHECK (capacity > 0),

    CONSTRAINT chk_vehicle_status
        CHECK (status IN (
            'ACTIVE',
            'INACTIVE',
            'MAINTENANCE',
            'OUT_OF_SERVICE'
        ))
);

-- INDEXES
-- Spatial indexes
CREATE INDEX idx_stops_location
    ON stops USING GIST (location);

CREATE INDEX idx_route_directions_path
    ON route_directions USING GIST (path);

-- Foreign key indexes
CREATE INDEX idx_route_stops_stop_id
    ON route_stops (stop_id);