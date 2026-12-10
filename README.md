<div align="center">

# EventFlow

**Spring Boot backend for conferences and fairs: events, sessions, QR-code check-in, personal agendas and reviews.**

![Java](https://img.shields.io/badge/Java-21-ED8B00?logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.1-6DB33F?logo=springboot&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%2B-4169E1?logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Status](https://img.shields.io/badge/Status-In%20progress-yellow)

</div>

---

## At a glance

| | |
| --- | --- |
| **What it does** | Manages events and their sessions, registers participants, checks them in with a single-use QR code, and lets each one build a conflict-free agenda and review the sessions they attended. |
| **How it is built** | Feature-based packages, a database that enforces the critical rules (uniqueness, capacity, rating range), and atomic SQL for the seat booking, so two requests never take the last seat. |
| **Status** | Sprint 0 (setup) done: build, Docker Compose, Flyway schema, context test and CI. Sprint 1 (events and sessions) is next. |
| **Key numbers** | 6 tables · 5 business rules · 3 composite unique constraints · 7 sprints |

## Contents

- [Why this project](#why-this-project)
- [Domain](#domain)
- [Data model](#data-model)
- [Business rules](#business-rules)
- [Design decisions](#design-decisions)
- [Tech stack](#tech-stack)
- [Roadmap](#roadmap)
- [Running locally](#running-locally)

---

## Why this project

EventFlow starts from a software project scope for a mobile event management app (MoSCoW prioritization, sprints). The same domain is rebuilt here as a backend service, to practice Spring Boot, JPA/Hibernate, Spring Security with JWT, automated tests with Testcontainers, and Docker.

## Domain

| Entity | Description |
| --- | --- |
| **User** | A participant or an organizer. |
| **Event** | A conference or fair, with start and end dates, location and status. |
| **Session** | A talk or workshop inside an event, with room, speaker and seat capacity. |
| **Registration** | A user's registration to an event, with a unique QR token and check-in time. |
| **AgendaItem** | A session a registered participant added to their personal agenda. |
| **Review** | A 1 to 5 rating and an optional comment, for a session. |

## Data model

```mermaid
erDiagram
    users ||--o{ events : "organizes"
    users ||--o{ registrations : "registers"
    events ||--o{ registrations : "receives"
    events ||--o{ sessions : "has"
    registrations ||--o{ agenda_items : "builds agenda"
    sessions ||--o{ agenda_items : "appears in"
    users ||--o{ reviews : "writes"
    sessions ||--o{ reviews : "receives"

    users {
        bigint id PK
        varchar name
        varchar email UK
        varchar password_hash
        varchar role "PARTICIPANT | ORGANIZER"
        timestamptz created_at
    }
    events {
        bigint id PK
        bigint organizer_id FK
        varchar title
        text description "NULL"
        varchar location
        timestamptz starts_at
        timestamptz ends_at
        varchar status "DRAFT | PUBLISHED | CANCELLED"
    }
    sessions {
        bigint id PK
        bigint event_id FK
        varchar title
        varchar speaker "NULL (to be announced)"
        varchar room "NULL (to be announced)"
        timestamptz starts_at
        timestamptz ends_at
        int capacity
        int reserved_seats "DEFAULT 0, CHECK <= capacity"
    }
    registrations {
        bigint id PK
        bigint user_id FK
        bigint event_id FK
        uuid qr_token UK
        varchar status "CONFIRMED | CANCELLED"
        timestamptz registered_at
        timestamptz checked_in_at "NULL until check-in"
    }
    agenda_items {
        bigint id PK
        bigint registration_id FK
        bigint session_id FK
        timestamptz added_at
    }
    reviews {
        bigint id PK
        bigint user_id FK
        bigint session_id FK
        smallint rating "CHECK 1..5"
        text comment "NULL"
        timestamptz created_at
    }
```

Composite unique constraints: `registrations (user_id, event_id)`, `agenda_items (registration_id, session_id)`, `reviews (user_id, session_id)`.

Every column not marked `NULL` is `NOT NULL`. The migration (`V1__create_schema.sql`) also adds these constraints and defaults:

- `CHECK (ends_at > starts_at)` on `events` and `sessions`.
- `CHECK (capacity > 0)` and `CHECK (reserved_seats >= 0 AND reserved_seats <= capacity)` on `sessions`.
- `CHECK` on the allowed values of `users.role`, `events.status` and `registrations.status`.
- Defaults: `role = 'PARTICIPANT'`, `events.status = 'DRAFT'`, `registrations.status = 'CONFIRMED'`, `reserved_seats = 0`, and `now()` for `created_at`, `registered_at` and `added_at`.
- `ON DELETE`: `CASCADE` only from an event to its sessions; `RESTRICT` everywhere else (cancelling is a status change, not a delete).

## Business rules

1. Check-in happens only on the day of the event, and each QR code can be used once.
2. A personal agenda cannot contain overlapping sessions.
3. A session has a seat capacity, and it cannot be overbooked, even with concurrent requests.
4. Only participants who checked in can review a session, and only after the session has ended.
5. Only organizers can create and edit events.

The database enforces what it can (uniqueness, value ranges, the capacity check). The rest is enforced in the service layer and covered by tests.

## Design decisions

- **Feature-based packages** (`event/`, `session/`, `registration/`, `agenda/`, `review/`, `user/`): each feature has its own controller, service, repository and DTOs. Features talk to each other through the service, never through another feature's repository. A change to one rule stays inside one folder.
- **Registration is an entity**, not just a join table, because it has its own status, QR token and check-in time, and other tables reference it.
- **Agenda items point to a registration**, not directly to a user. The model itself makes it impossible to add a session from an event the user is not registered for.
- **QR token is a UUID**, while internal IDs are sequential `BIGINT`. The token is public (it goes into a QR code), so it must not be guessable.
- **Role is a column**, not two tables: participants and organizers share the same data, and only the permissions differ.
- **Seat booking uses an atomic conditional update** (`UPDATE ... WHERE reserved_seats < capacity`). The service checks the number of affected rows: `0` means the session is full. Checking first and writing afterwards would let two simultaneous requests both take the last seat. A `CHECK (reserved_seats <= capacity)` constraint is the last safety net.
- **Timestamps are `TIMESTAMPTZ`**, so an event in Madrid and a participant in Brazil see the same instant in their own time zone.

## Tech stack

Java 21 · Spring Boot 4.1 · Spring Web MVC · Spring Data JPA (Hibernate) · PostgreSQL · Flyway · Bean Validation · Spring Security with JWT · springdoc (OpenAPI) · JUnit 5 · Mockito · Testcontainers · Docker Compose · GitHub Actions

## Roadmap

- [x] **Sprint 0: Setup.** Project skeleton, Docker Compose with PostgreSQL, Flyway, data model diagram, context test with Testcontainers, CI.
- [ ] **Sprint 1: Events and sessions.** CRUD, DTOs, Bean Validation, global error handling with `@ControllerAdvice`.
- [ ] **Sprint 2: Users.** Registration, login with JWT, roles with Spring Security.
- [ ] **Sprint 3: Registration and QR check-in.** Capacity and single-use QR rules, transactions, concurrent seat booking.
- [ ] **Sprint 4: Personal agenda.** Overlap rule, JPA queries.
- [ ] **Sprint 5: Reviews.** Check-in and end-of-session rules, average rating per session.
- [ ] **Sprint 6: Quality and delivery.** Integration tests with Testcontainers, CI with GitHub Actions, deploy.

## Running locally

Requirements: JDK 21 and Docker. Maven is not needed: the project ships the Maven Wrapper (`./mvnw`).

1. **Start PostgreSQL** (Docker Compose, PostgreSQL 16 on host port **5433**, so it does not clash with another local Postgres on 5432):

   ```bash
   docker compose up -d
   docker compose ps          # wait until postgres is "healthy"
   ```

2. **Environment (optional).** The local defaults in `application-dev.yml`, `docker-compose.yml` and `.env.example` are the same (`eventflow` / `eventflow` on `localhost:5433`), so a local run needs no variables. The base `application.yml` has no defaults on purpose: outside the `dev` profile the app fails at startup if `DB_URL`, `DB_USERNAME` or `DB_PASSWORD` is missing. To change them, copy the example file and edit it:

   ```bash
   cp .env.example .env
   ```

   Docker Compose reads `.env` automatically. For the app run from IntelliJ, point the run configuration's environment variables to the same `.env` file.

3. **Run the application with the `dev` profile:**

   ```bash
   ./mvnw spring-boot:run -Dspring-boot.run.profiles=dev
   ```

   or, in IntelliJ, set *Active profiles* to `dev`. Flyway applies the migrations on startup.

4. **Check it is up:** `http://localhost:8080/actuator/health` and Swagger UI at `http://localhost:8080/swagger-ui.html`.

**Tests:** `./mvnw verify` (needs Docker running: Testcontainers starts a throwaway PostgreSQL 16 for the integration tests).

To run the API inside Docker as well (app + database): `docker compose --profile app up -d --build`.

Stop with `docker compose down` (data kept) or `docker compose down -v` (deletes the database volume; Flyway recreates the schema on the next start).
