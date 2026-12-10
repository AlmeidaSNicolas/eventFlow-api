-- =====================================================================
-- V1__create_schema.sql  (PostgreSQL 16)
-- Initial EventFlow schema: users, events, sessions, registrations,
-- agenda_items, reviews. Source of truth: README "Data model".
--
-- Flyway owns the schema. Never edit this file after it has run anywhere:
-- create V2__..., V3__... instead (Flyway checksums applied migrations).
--
-- Naming: pk_ primary key, fk_ foreign key, uk_ unique, ck_ check,
-- idx_ index. Named constraints give readable error messages and let the
-- app map a violation (e.g. uk_registrations_user_event) to a 409.
--
-- Primary keys: BIGINT GENERATED ALWAYS AS IDENTITY instead of BIGSERIAL.
--   * Both work with JPA GenerationType.IDENTITY: Hibernate leaves the id
--     out of the INSERT and reads the generated value back.
--   * IDENTITY is the SQL standard; BIGSERIAL is a Postgres shortcut that
--     creates a loosely attached sequence (grants and ownership are separate).
--   * ALWAYS (not BY DEFAULT) rejects an INSERT that sends its own id, so no
--     one can bypass the sequence by accident. Test fixtures that need fixed
--     ids must use INSERT ... OVERRIDING SYSTEM VALUE.
--
-- ON DELETE policy:
--   * CASCADE only for "part of" children that make no sense alone:
--     sessions of an event.
--   * RESTRICT on agenda items: deleting an agenda item must go through the
--     service, which also gives the seat back (reserved_seats - 1). A cascade
--     would delete the rows silently and leave "ghost" reserved seats.
--   * RESTRICT for anything with history value (registrations, reviews,
--     events of an organizer). Cancelling is done with status = 'CANCELLED',
--     not with DELETE, so a delete that would destroy history fails loudly.
-- =====================================================================


-- ---------------------------------------------------------------------
-- users
-- ---------------------------------------------------------------------
CREATE TABLE users (
    id            BIGINT       GENERATED ALWAYS AS IDENTITY,
    name          VARCHAR(100) NOT NULL,
    -- The app stores email in lower case, so this UNIQUE is effectively
    -- case-insensitive. (Alternative: a unique index on lower(email).)
    email         VARCHAR(255) NOT NULL,
    -- Only the hash is stored, never the password (BCrypt hash = 60 chars).
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(20)  NOT NULL DEFAULT 'PARTICIPANT',
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT pk_users       PRIMARY KEY (id),
    CONSTRAINT uk_users_email UNIQUE (email),
    -- VARCHAR + CHECK instead of a Postgres ENUM type: maps directly to
    -- @Enumerated(EnumType.STRING), and adding a value later is a simple
    -- constraint change instead of ALTER TYPE.
    CONSTRAINT ck_users_role  CHECK (role IN ('PARTICIPANT', 'ORGANIZER'))
);


-- ---------------------------------------------------------------------
-- events
-- ---------------------------------------------------------------------
CREATE TABLE events (
    id           BIGINT       GENERATED ALWAYS AS IDENTITY,
    organizer_id BIGINT       NOT NULL,
    title        VARCHAR(200) NOT NULL,
    description  TEXT,
    location     VARCHAR(255) NOT NULL,
    starts_at    TIMESTAMPTZ  NOT NULL,
    ends_at      TIMESTAMPTZ  NOT NULL,
    status       VARCHAR(20)  NOT NULL DEFAULT 'DRAFT',

    CONSTRAINT pk_events PRIMARY KEY (id),
    -- RESTRICT: deleting an organizer must not silently wipe their events
    -- (and, through them, other people's registrations).
    CONSTRAINT fk_events_organizer FOREIGN KEY (organizer_id)
        REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_events_status CHECK (status IN ('DRAFT', 'PUBLISHED', 'CANCELLED')),
    CONSTRAINT ck_events_dates  CHECK (ends_at > starts_at)
    -- "Only organizers can create events" (rule 5) is NOT checked here:
    -- a CHECK cannot read another table. Spring Security enforces it.
);

-- Postgres does NOT index foreign key columns automatically. Without this
-- index, "events of organizer X" is a full scan, and deleting a user scans
-- events to check the RESTRICT.
CREATE INDEX idx_events_organizer_id ON events (organizer_id);


-- ---------------------------------------------------------------------
-- sessions
-- ---------------------------------------------------------------------
CREATE TABLE sessions (
    id             BIGINT       GENERATED ALWAYS AS IDENTITY,
    event_id       BIGINT       NOT NULL,
    title          VARCHAR(200) NOT NULL,
    speaker        VARCHAR(150),
    room           VARCHAR(100),
    starts_at      TIMESTAMPTZ  NOT NULL,
    ends_at        TIMESTAMPTZ  NOT NULL,
    capacity       INTEGER      NOT NULL,
    reserved_seats INTEGER      NOT NULL DEFAULT 0,

    CONSTRAINT pk_sessions PRIMARY KEY (id),
    -- CASCADE: a session is part of its event and has no meaning alone.
    -- (If any session already has reviews, the RESTRICT on reviews still
    -- blocks the delete: history wins.)
    CONSTRAINT fk_sessions_event FOREIGN KEY (event_id)
        REFERENCES events (id) ON DELETE CASCADE,
    CONSTRAINT ck_sessions_capacity_positive CHECK (capacity > 0),
    -- Rule 3 (no overbooking). The real protection is the atomic
    --   UPDATE sessions SET reserved_seats = reserved_seats + 1
    --   WHERE id = ? AND reserved_seats < capacity
    -- in the service (0 affected rows = full). This CHECK is the LAST SAFETY
    -- NET: if some future code path does read-then-write, or a bug skips the
    -- WHERE, the database still refuses the extra seat instead of storing
    -- an overbooked session. Defense in depth.
    CONSTRAINT ck_sessions_reserved_seats CHECK (reserved_seats >= 0 AND reserved_seats <= capacity),
    CONSTRAINT ck_sessions_dates CHECK (ends_at > starts_at)
    -- "Session must be inside the event dates" needs the events row, so it
    -- belongs to the service layer, not to a CHECK.
);

CREATE INDEX idx_sessions_event_id ON sessions (event_id);


-- ---------------------------------------------------------------------
-- registrations
-- ---------------------------------------------------------------------
CREATE TABLE registrations (
    id            BIGINT      GENERATED ALWAYS AS IDENTITY,
    user_id       BIGINT      NOT NULL,
    event_id      BIGINT      NOT NULL,
    -- Public token that goes into the QR code: random UUID, not guessable,
    -- unlike the sequential id. No DB default on purpose: the app generates
    -- it (UUID.randomUUID()) so the entity already has it before the INSERT
    -- and no extra round trip is needed to read it back.
    qr_token      UUID        NOT NULL,
    status        VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
    registered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- NULL until check-in. Rule 1 (QR used once) is an atomic
    --   UPDATE ... SET checked_in_at = now() WHERE qr_token = ? AND checked_in_at IS NULL
    -- (0 rows = already used). The "only on event day" part is service logic.
    checked_in_at TIMESTAMPTZ,

    CONSTRAINT pk_registrations PRIMARY KEY (id),
    -- RESTRICT on both: a registration is history (check-in, reviews depend
    -- on it). Cancel it with status = 'CANCELLED' instead of deleting.
    CONSTRAINT fk_registrations_user FOREIGN KEY (user_id)
        REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_registrations_event FOREIGN KEY (event_id)
        REFERENCES events (id) ON DELETE RESTRICT,
    CONSTRAINT uk_registrations_qr_token UNIQUE (qr_token),
    -- One registration per user per event. Even if two "register" requests
    -- arrive at the same time, the second INSERT fails here (-> 409).
    -- Note: a CANCELLED registration still occupies the slot; re-registering
    -- means reactivating it (status back to CONFIRMED), not inserting again.
    CONSTRAINT uk_registrations_user_event UNIQUE (user_id, event_id),
    CONSTRAINT ck_registrations_status CHECK (status IN ('CONFIRMED', 'CANCELLED'))
);

-- user_id needs no extra index: it is the leading column of
-- uk_registrations_user_event, and that unique index already serves it.
CREATE INDEX idx_registrations_event_id ON registrations (event_id);


-- ---------------------------------------------------------------------
-- agenda_items
-- ---------------------------------------------------------------------
-- Points to a registration (not to a user): you cannot add a session from
-- an event you are not registered for. Checking that the session belongs
-- to the registration's event, and the no-overlap rule (rule 2), are
-- service logic.
CREATE TABLE agenda_items (
    id              BIGINT      GENERATED ALWAYS AS IDENTITY,
    registration_id BIGINT      NOT NULL,
    session_id      BIGINT      NOT NULL,
    added_at        TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT pk_agenda_items PRIMARY KEY (id),
    -- RESTRICT on both: a cascade would delete agenda items without
    -- decrementing sessions.reserved_seats, leaving seats taken by nobody.
    -- The service removes agenda items explicitly (and frees the seat) first.
    CONSTRAINT fk_agenda_items_registration FOREIGN KEY (registration_id)
        REFERENCES registrations (id) ON DELETE RESTRICT,
    CONSTRAINT fk_agenda_items_session FOREIGN KEY (session_id)
        REFERENCES sessions (id) ON DELETE RESTRICT,
    -- The same session cannot be added twice to the same agenda.
    CONSTRAINT uk_agenda_items_registration_session UNIQUE (registration_id, session_id)
);

-- registration_id is covered by the unique index (leading column).
CREATE INDEX idx_agenda_items_session_id ON agenda_items (session_id);


-- ---------------------------------------------------------------------
-- reviews
-- ---------------------------------------------------------------------
CREATE TABLE reviews (
    id         BIGINT      GENERATED ALWAYS AS IDENTITY,
    user_id    BIGINT      NOT NULL,
    session_id BIGINT      NOT NULL,
    -- SMALLINT: map it as Short in the entity, or ddl-auto=validate fails
    -- (Integer expects int4, this column is int2).
    rating     SMALLINT    NOT NULL,
    comment    TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT pk_reviews PRIMARY KEY (id),
    -- RESTRICT: reviews feed the session's average rating; deleting a user
    -- or a session must not erase them silently.
    CONSTRAINT fk_reviews_user FOREIGN KEY (user_id)
        REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_reviews_session FOREIGN KEY (session_id)
        REFERENCES sessions (id) ON DELETE RESTRICT,
    -- One review per user per session.
    CONSTRAINT uk_reviews_user_session UNIQUE (user_id, session_id),
    -- Bean Validation (@Min/@Max) gives a nice 400; this CHECK guarantees
    -- the range even for writes that skip the API (scripts, other code).
    CONSTRAINT ck_reviews_rating CHECK (rating BETWEEN 1 AND 5)
    -- Rule 4 (checked in + session ended) needs other tables: service logic.
);

-- user_id is covered by the unique index (leading column).
-- session_id also serves "average rating per session" (Sprint 5).
CREATE INDEX idx_reviews_session_id ON reviews (session_id);
