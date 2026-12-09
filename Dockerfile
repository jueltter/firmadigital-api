################################################################################

# Create a stage for downloading the application dependencies.
FROM docker.io/library/maven:3.9.2-eclipse-temurin-17 AS package

WORKDIR /build

# Copy the project descriptor
COPY minka-firmadigital-api/pom.xml ./pom.xml

# Download dependencies
RUN --mount=type=cache,target=/root/.m2/repository \
    mvn -B dependency:go-offline -DskipTests

# Copy the source code
COPY minka-firmadigital-api/src ./src

# Build the application artifact
RUN --mount=type=cache,target=/root/.m2/repository \
    mvn -B package -DskipTests

################################################################################

# Final stage.
FROM docker.io/payara/micro:6.2025.11-jdk17

USER payara

# Set the timezone environment variable
ENV TZ=America/Guayaquil \
    FIRMADIGITAL_SERVICIO_URL=http://localhost:8080/servicio

# Copy the post-boot.asadmin configuration file
COPY --chown=payara:payara .devops/image-build/post-boot.asadmin /opt/payara/post-boot.asadmin

# Copy the native Java health check script
COPY --chown=payara:payara .devops/image-build/HealthCheck.java /opt/payara/HealthCheck.java

# Copy the compiled WAR file
COPY --from=package --chown=payara:payara build/target/api.war /opt/payara/deployments/api.war

# Pass arguments to the default Payara Micro entrypoint
CMD ["--postbootcommandfile", "/opt/payara/post-boot.asadmin", "--deploy", "/opt/payara/deployments/api.war"]