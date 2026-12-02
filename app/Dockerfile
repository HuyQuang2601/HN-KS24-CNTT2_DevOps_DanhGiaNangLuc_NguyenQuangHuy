FROM gradle:8.10.2-jdk17-jammy AS build
WORKDIR /workspace
COPY build.gradle settings.gradle ./
RUN gradle dependencies --no-daemon
COPY src ./src
RUN gradle bootJar --no-daemon

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
RUN addgroup -S shoplite && adduser -S shoplite -G shoplite
COPY --from=build --chown=shoplite:shoplite /workspace/build/libs/shoplite.jar ./shoplite.jar
USER shoplite
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=5 \
  CMD wget -q -T 5 -O /dev/null http://localhost:8080/actuator/health || exit 1
ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]
