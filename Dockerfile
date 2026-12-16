# ---------- Étape 1 : build ----------
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app

# Les dépendances changent moins souvent que le code : on les met dans une couche à part
# pour profiter du cache Docker.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

COPY src ./src
# Les tests ont déjà tourné dans le pipeline (job "build-test") : on ne les rejoue pas ici.
RUN mvn -B -q package -DskipTests \
 && java -Djarmode=tools -jar target/catalogue-*.jar extract --layers --launcher --destination extracted

# ---------- Étape 2 : image d'exécution ----------
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Ne jamais tourner en root dans un conteneur
RUN addgroup -S app && adduser -S app -G app
USER app

# Couches du jar Spring Boot, de la moins à la plus souvent modifiée
COPY --from=build /app/extracted/dependencies/ ./
COPY --from=build /app/extracted/spring-boot-loader/ ./
COPY --from=build /app/extracted/snapshot-dependencies/ ./
COPY --from=build /app/extracted/application/ ./

EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "org.springframework.boot.loader.launch.JarLauncher"]
