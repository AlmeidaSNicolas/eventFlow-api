package io.github.almeidasnicolas.eventflow;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.jdbc.core.JdbcTemplate;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Context test: starts the whole application against a real PostgreSQL.
 *
 * If this passes, three things are proven at once:
 * 1. every bean is wired correctly;
 * 2. Flyway applies V1__create_schema.sql on a real PostgreSQL 16 (same image as docker-compose);
 * 3. Hibernate's ddl-auto=validate accepts the schema.
 *
 * Why Testcontainers and not H2: the migrations use PostgreSQL-specific SQL
 * (TIMESTAMPTZ, GENERATED ALWAYS AS IDENTITY, CHECK constraints), so H2 would
 * test a different database than production.
 */
@SpringBootTest
@Testcontainers
class EventFlowApplicationTests {

    // static: one container for the whole class, not one per test method.
    // @ServiceConnection: Spring Boot reads the container's URL, user and password
    // and configures the DataSource, so no DB_* variables are needed in tests.
    @Container
    @ServiceConnection
    static PostgreSQLContainer postgres = new PostgreSQLContainer("postgres:16-alpine");

    @Autowired
    JdbcTemplate jdbcTemplate;

    @Test
    void contextLoadsAndFlywayAppliesTheSchema() {
        Integer applied = jdbcTemplate.queryForObject(
                "SELECT count(*) FROM flyway_schema_history WHERE success", Integer.class);

        assertThat(applied).isGreaterThanOrEqualTo(1);
    }
}
