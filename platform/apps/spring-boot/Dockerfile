FROM registry.corp.local/library/eclipse-temurin:21-jre-alpine
WORKDIR /app
# In real builds, copy the Spring Boot fat jar from CI artifact stage
COPY src/app.jar /app/app.jar
USER 1000
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/app.jar"]
