\set ON_ERROR_STOP on

BEGIN;

-- 1. Temporary staging tables

CREATE TEMP TABLE staging_routes (
    route_id UUID,
    agency_id TEXT,
    route_long_name TEXT,
    route_type INTEGER,
    route_short_name TEXT
) ON COMMIT DROP;

CREATE TEMP TABLE staging_stops (
    stop_id UUID,
    stop_name TEXT,
    stop_lat DOUBLE PRECISION,
    stop_lon DOUBLE PRECISION
) ON COMMIT DROP;

CREATE TEMP TABLE staging_trips (
    route_id UUID,
    service_id TEXT,
    trip_id BIGINT,
    direction_id SMALLINT,
    start_time INTERVAL,
    end_time INTERVAL,
    vehicle_id UUID
) ON COMMIT DROP;


-- 2. Load source files

\copy staging_routes FROM 'C:/Users/nuras/Desktop/Diploma/04_Datasets/Extracted/gtfs_data/gtfs_data/routes.txt' WITH (FORMAT CSV, HEADER TRUE, DELIMITER E'\t', ENCODING 'WIN1252')

\copy staging_stops FROM 'C:/Users/nuras/Desktop/Diploma/04_Datasets/Extracted/gtfs_data/gtfs_data/stops.txt' WITH (FORMAT CSV, HEADER TRUE, DELIMITER E'\t', ENCODING 'WIN1252')

\copy staging_trips FROM 'C:/Users/nuras/Desktop/Diploma/04_Datasets/Extracted/gtfs_data/gtfs_data/trips.txt' WITH (FORMAT CSV, HEADER TRUE, DELIMITER E'\t', ENCODING 'WIN1252')


-- 3. Validate source data

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM staging_trips
        WHERE direction_id IS NULL
           OR direction_id NOT IN (1, 2)
    ) THEN
        RAISE EXCEPTION 'Invalid trip direction';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM staging_trips t
        LEFT JOIN staging_routes r
            ON r.route_id = t.route_id
        WHERE r.route_id IS NULL
    ) THEN
        RAISE EXCEPTION 'Unknown route in trips';
    END IF;

    IF EXISTS (
        SELECT trip_id
        FROM staging_trips
        GROUP BY trip_id
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate trip ID';
    END IF;
END $$;


-- 4. Import routes

INSERT INTO routes (
    route_number,
    name,
    external_id
)
SELECT
    route_short_name,
    route_long_name,
    route_id
FROM staging_routes

ON CONFLICT (route_number)
DO NOTHING;


-- 5. Verify route mapping

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM staging_routes s
        LEFT JOIN routes r
            ON r.external_id = s.route_id
           AND r.route_number = s.route_short_name
        WHERE r.id IS NULL
    ) THEN
        RAISE EXCEPTION 'Route mapping conflict';
    END IF;
END $$;


-- 6. Import stops

INSERT INTO stops (
    stop_code,
    name,
    location
)
SELECT
    stop_id::TEXT,
    stop_name,
    ST_SetSRID(
        ST_MakePoint(stop_lon, stop_lat),
        4326
    )
FROM staging_stops

ON CONFLICT (stop_code)
DO NOTHING;


-- 7. Import historical trips

INSERT INTO historical_trips (
    source_trip_id,
    route_id,
    service_date,
    source_direction,
    start_time,
    end_time,
    external_vehicle_id
)
SELECT
    t.trip_id,
    r.id,
    REPLACE(t.service_id, 'service_', '')::DATE,
    t.direction_id,
    t.start_time,
    t.end_time,
    t.vehicle_id
FROM staging_trips t
JOIN routes r
    ON r.external_id = t.route_id

ON CONFLICT (source_trip_id)
DO NOTHING;


-- 8. Verify imported records

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM staging_trips s
        LEFT JOIN historical_trips h
            ON h.source_trip_id = s.trip_id
        LEFT JOIN routes r
            ON r.id = h.route_id
        WHERE h.source_trip_id IS NULL
           OR r.external_id IS DISTINCT FROM s.route_id
           OR h.service_date IS DISTINCT FROM
               REPLACE(s.service_id, 'service_', '')::DATE
           OR h.source_direction IS DISTINCT FROM s.direction_id
           OR h.start_time IS DISTINCT FROM s.start_time
           OR h.end_time IS DISTINCT FROM s.end_time
           OR h.external_vehicle_id IS DISTINCT FROM s.vehicle_id
    ) THEN
        RAISE EXCEPTION 'Historical trip mapping conflict';
    END IF;
END $$;

COMMIT;


-- 9. Import summary

SELECT COUNT(*) AS imported_routes
FROM routes
WHERE external_id IS NOT NULL;

SELECT COUNT(*) AS total_stops
FROM stops;

SELECT COUNT(*) AS historical_trips
FROM historical_trips;