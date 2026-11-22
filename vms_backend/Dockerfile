FROM eclipse-temurin:21-jdk-alpine
VOLUME /tmp
COPY . /app
WORKDIR /app
RUN ./gradlew bootJar -x test
ENTRYPOINT ["java","-jar","build/libs/vms_backend-0.0.1-SNAPSHOT.jar"]