# Étape 1: Build avec Maven
FROM maven:3.9-openjdk-17 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN mvn clean package -DskipTests

# Étape 2: Runtime avec OpenJDK
FROM openjdk:17-jre-slim
WORKDIR /app

# Créer un utilisateur non-root
RUN addgroup --system spring && adduser --system spring --ingroup spring

# Copier le JAR de l'étape de build
COPY --from=build /app/target/demo-k8s-0.0.1-SNAPSHOT.jar app.jar

# Changer le propriétaire des fichiers
RUN chown spring:spring app.jar

# Utiliser l'utilisateur non-root
USER spring:spring

# Exposer le port
EXPOSE 8080

# Variables d'environnement
ENV JAVA_OPTS="-Xmx256m -Xms256m"
ENV SPRING_PROFILES_ACTIVE=prod

# Commande de démarrage
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
