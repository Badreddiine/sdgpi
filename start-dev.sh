#!/bin/bash

# Script de démarrage pour l'environnement de développement SDSGPI
# Ce script démarre les services dans l'ordre correct pour l'environnement local

echo "🚀 Démarrage de l'environnement de développement SDSGPI"
echo "=================================================="

# Vérifier que Java est installé
if ! command -v java &> /dev/null; then
    echo "❌ Java n'est pas installé. Veuillez installer Java 17 ou supérieur."
    exit 1
fi

# Vérifier que Maven est installé
if ! command -v mvn &> /dev/null; then
    echo "❌ Maven n'est pas installé. Veuillez installer Maven."
    exit 1
fi

# Fonction pour attendre qu'un service soit prêt
wait_for_service() {
    local url=$1
    local service_name=$2
    local max_attempts=30
    local attempt=1
    
    echo "⏳ Attente du démarrage de $service_name..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s -f "$url" > /dev/null 2>&1; then
            echo "✅ $service_name est prêt !"
            return 0
        fi
        echo "   Tentative $attempt/$max_attempts..."
        sleep 5
        ((attempt++))
    done
    
    echo "❌ $service_name n'a pas démarré dans les temps impartis."
    return 1
}

# Construire tous les services
echo "🔨 Construction des services..."
cd services

# Config Server
echo "   - Construction du Config Server..."
cd "config server/config-server"
mvn clean package -DskipTests > /dev/null 2>&1
cd ../..

# Discovery Service
echo "   - Construction du Discovery Service..."
cd discovery
mvn clean package -DskipTests > /dev/null 2>&1
cd ..

# Gateway
echo "   - Construction du Gateway..."
cd gateway
mvn clean package -DskipTests > /dev/null 2>&1
cd ..

# Equipment Service
echo "   - Construction de l'Equipment Service..."
cd equipement-service
mvn clean package -DskipTests > /dev/null 2>&1
cd ..

# User Service
echo "   - Construction du User Service..."
cd user-service
mvn clean package -DskipTests > /dev/null 2>&1
cd ..

cd ..

echo "✅ Construction terminée !"

# Démarrer les services dans l'ordre
echo ""
echo "🚀 Démarrage des services..."

# 1. Config Server
echo "1️⃣ Démarrage du Config Server (port 8888)..."
cd "services/config server/config-server"
java -jar target/config-server-*.jar --spring.profiles.active=dev > ../../../logs/config-server.log 2>&1 &
CONFIG_SERVER_PID=$!
cd ../../..

# Attendre que le Config Server soit prêt
if ! wait_for_service "http://localhost:8888/actuator/health" "Config Server"; then
    echo "❌ Échec du démarrage du Config Server"
    exit 1
fi

# 2. Discovery Service
echo "2️⃣ Démarrage du Discovery Service (port 8761)..."
cd services/discovery
java -jar target/discovery-*.jar --spring.profiles.active=dev > ../../logs/discovery-service.log 2>&1 &
DISCOVERY_PID=$!
cd ../..

# Attendre que le Discovery Service soit prêt
if ! wait_for_service "http://localhost:8761/actuator/health" "Discovery Service"; then
    echo "❌ Échec du démarrage du Discovery Service"
    exit 1
fi

# 3. Gateway
echo "3️⃣ Démarrage du Gateway (port 8080)..."
cd services/gateway
java -jar target/gateway-*.jar --spring.profiles.active=dev > ../../logs/gateway.log 2>&1 &
GATEWAY_PID=$!
cd ../..

# Attendre que le Gateway soit prêt
if ! wait_for_service "http://localhost:8080/actuator/health" "Gateway"; then
    echo "❌ Échec du démarrage du Gateway"
    exit 1
fi

# 4. Equipment Service
echo "4️⃣ Démarrage de l'Equipment Service (port 8082)..."
cd services/equipement-service
java -jar target/equipement-service-*.jar --spring.profiles.active=dev > ../../logs/equipment-service.log 2>&1 &
EQUIPMENT_PID=$!
cd ../..

# Attendre que l'Equipment Service soit prêt
if ! wait_for_service "http://localhost:8082/actuator/health" "Equipment Service"; then
    echo "❌ Échec du démarrage de l'Equipment Service"
    exit 1
fi

# 5. User Service
echo "5️⃣ Démarrage du User Service (port 8084)..."
cd services/user-service
java -jar target/user-service-*.jar --spring.profiles.active=dev > ../../logs/user-service.log 2>&1 &
USER_PID=$!
cd ../..

# Attendre que le User Service soit prêt
if ! wait_for_service "http://localhost:8084/actuator/health" "User Service"; then
    echo "❌ Échec du démarrage du User Service"
    exit 1
fi

echo ""
echo "🎉 Tous les services sont démarrés avec succès !"
echo "=================================================="
echo "📊 Eureka Dashboard : http://localhost:8761"
echo "🌐 Gateway : http://localhost:8080"
echo "⚙️  Config Server : http://localhost:8888"
echo "🔧 Equipment Service : http://localhost:8082"
echo "👤 User Service : http://localhost:8084"
echo ""
echo "📝 Logs disponibles dans le dossier 'logs/'"
echo ""
echo "Pour arrêter tous les services, appuyez sur Ctrl+C"

# Créer un fichier avec les PIDs pour pouvoir les arrêter plus tard
echo "$CONFIG_SERVER_PID" > .pids
echo "$DISCOVERY_PID" >> .pids
echo "$GATEWAY_PID" >> .pids
echo "$EQUIPMENT_PID" >> .pids
echo "$USER_PID" >> .pids

# Fonction pour arrêter tous les services
cleanup() {
    echo ""
    echo "🛑 Arrêt des services..."
    if [ -f .pids ]; then
        while read pid; do
            if kill -0 "$pid" 2>/dev/null; then
                kill "$pid"
                echo "   Service avec PID $pid arrêté"
            fi
        done < .pids
        rm .pids
    fi
    echo "✅ Tous les services ont été arrêtés"
    exit 0
}

# Capturer Ctrl+C pour arrêter proprement les services
trap cleanup SIGINT SIGTERM

# Attendre indéfiniment
while true; do
    sleep 1
done

