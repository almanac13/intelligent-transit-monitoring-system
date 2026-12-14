
-- ==========================================
-- JOL - User Management
-- Migration: V5
-- ==========================================

-- 1. Users
CREATE TABLE users (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_user_email
        CHECK (
            email = TRIM(email)
            AND LENGTH(email) > 0
        ),

    CONSTRAINT chk_user_name
        CHECK (LENGTH(TRIM(full_name)) > 0),

    CONSTRAINT chk_user_password
        CHECK (LENGTH(password_hash) > 0)
);

-- Case-insensitive email uniqueness
CREATE UNIQUE INDEX uq_users_email
    ON users (LOWER(email));

-- 2. Roles
CREATE TABLE roles (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,

    CONSTRAINT chk_role_name
        CHECK (name ~ '^[A-Z][A-Z0-9_]*$')
);

-- 3. User-role assignments
CREATE TABLE user_roles (
    user_id BIGINT NOT NULL,
    role_id BIGINT NOT NULL,
    assigned_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_user_roles
        PRIMARY KEY (user_id, role_id),

    CONSTRAINT fk_user_roles_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_user_roles_role
        FOREIGN KEY (role_id)
        REFERENCES roles(id)
        ON DELETE RESTRICT
);

-- ==========================================
-- INDEXES
-- ==========================================

CREATE INDEX idx_user_roles_role
    ON user_roles (role_id);

-- ==========================================
-- INITIAL SYSTEM ROLES
-- ==========================================

INSERT INTO roles (name, description)
VALUES
    ('ADMIN', 'System administration'),
    ('DISPATCHER', 'Transport operations management'),
    ('ANALYST', 'Transport analytics and reporting'),
    ('PASSENGER', 'Public transport information access');
