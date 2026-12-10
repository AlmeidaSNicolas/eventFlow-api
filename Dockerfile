# syntax=docker/dockerfile:1

# ---------------------------------------------------------------------------
# Stage 1: build
# Uses the full JDK because compiling needs javac and Maven. Nothing from this
# stage ends up in the final image except the extracted jar layers.
# ---------------------------------------------------------------------------
FROM eclipse-temurin:21-jdk-jammy AS build
WORKDIR /workspace

# Copy only the build descriptors first. Docker caches each instruction as a
# layer, so as long as pom.xml does not change, the slow dependency download
# below is reused and a code change only re-runs the steps after `COPY src`.
COPY mvnw pom.xml ./
COPY .mvn .mvn
# chmod: the executable bit can be lost when the repo is checked out on Windows.
# --mount=type=cache keeps ~/.m2 in a BuildKit cache between builds, so the
# artifacts that go-offline misses (Surefire providers, some plugins) are not
# downloaded again on every build. The cache is not part of the image.
RUN --mount=type=cache,target=/root/.m2 chmod +x mvnw && ./mvnw -B dependency:go-offline

# Now the source code, which changes on almost every build.
COPY src src
# Tests are skipped here because they run in CI (and Testcontainers would need
# a Docker daemon inside the build). The image build only packages the app.
RUN --mount=type=cache,target=/root/.m2 ./mvnw -B -DskipTests package

# Split the fat jar into layers (dependencies, loader, snapshot deps, app code).
# Requires Spring Boot 3.3+ (`jarmode=tools`). Dependencies rarely change, so
# they become their own image layer and a code change only ships a few KB.
RUN cp target/*.jar application.jar \
    && java -Djarmode=tools -jar application.jar extract --layers --destination extracted

# ---------------------------------------------------------------------------
# Stage 2: runtime
# JRE only (no compiler, no Maven): smaller image and smaller attack surface.
# jammy (Ubuntu, glibc) instead of alpine (musl): it is the most widely tested
# base for the JVM, has images for both amd64 and arm64 (Apple Silicon), and
# keeps a normal shell and tools for debugging inside the container.
# ---------------------------------------------------------------------------
FROM eclipse-temurin:21-jre-jammy
WORKDIR /application

# Run as a non-root user: if the app is compromised, the attacker does not
# get root inside the container.
RUN groupadd --system spring && useradd --system --gid spring --no-create-home spring

# Copy the layers from least to most frequently changed, so Docker can reuse
# the unchanged ones (same reasoning as the pom.xml step above).
COPY --from=build /workspace/extracted/dependencies/ ./
COPY --from=build /workspace/extracted/spring-boot-loader/ ./
COPY --from=build /workspace/extracted/snapshot-dependencies/ ./
COPY --from=build /workspace/extracted/application/ ./

USER spring

# Documentation only: tells readers (and tools) which port the app listens on.
# The real mapping is done with `-p` or `ports:` in docker-compose.yml.
EXPOSE 8080

# Exec form (JSON array) so java is PID 1 and receives SIGTERM directly,
# which lets Spring Boot shut down gracefully on `docker stop`.
# application.jar here is the thin jar from the extract step; its manifest
# points to the libraries copied into lib/.
ENTRYPOINT ["java", "-jar", "application.jar"]
