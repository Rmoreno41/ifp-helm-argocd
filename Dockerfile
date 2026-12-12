# Imagen de International Fast Pay en dos etapas (multi-stage):
# la primera compila y la segunda solo lleva lo necesario para ejecutar.

# Etapa 1: compila la aplicación con Maven y el JDK completo
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app
# Primero solo el pom: si no cambian las dependencias, Docker reutiliza esta capa
COPY pom.xml .
RUN mvn -B dependency:go-offline
COPY src ./src
RUN mvn -B package -DskipTests
# Etapa 2: imagen final, solo con Java (JRE) y la aplicación compilada
FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /app/target/quarkus-app/ ./
# Puerto de Quarkus (quarkus.http.port)
EXPOSE 8080
# Usuario sin privilegios: el contenedor no corre como root
USER 1001
CMD ["java", "-jar", "quarkus-run.jar"]