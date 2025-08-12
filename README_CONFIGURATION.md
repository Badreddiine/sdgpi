# Configuration Corrigée - SDSGPI Microservices

## Problèmes Identifiés et Solutions

### 1. Problème Principal : Services ne s'enregistrent pas dans Eureka

**Cause :** 
- Configurations incorrectes pour les environnements local et Docker
- Config Server et Discovery Service mal configurés
- Keycloak non configuré correctement

**Solutions Appliquées :**

### 2. Configuration des Environnements

#### Environnement Local (Dev)
- **Config Server** : `http://localhost:8888`
- **Eureka Server** : `http://localhost:8761`
- **Keycloak** : `http://localhost:8181`
- **Base de données** : `localhost:5432`

#### Environnement Docker
- **Config Server** : `http://config-server:8888`
- **Eureka Server** : `http://discovery-service:8761`
- **Keycloak** : `http://keycloak:8080`
- **Base de données** : `postgres_db:5432`

### 3. Services Configurés

#### Config Server
- **IMPORTANT** : Ne s'enregistre PAS à Eureka (doit être disponible avant Eureka)
- Utilise `eureka.client.enabled=false`
- Configurations séparées pour dev/docker

#### Discovery Service (Eureka Server)
- **IMPORTANT** : Ne s'enregistre PAS à lui-même
- Utilise `eureka.client.register-with-eureka=false`
- Utilise `eureka.client.fetch-registry=false`

#### Gateway Service
- S'enregistre à Eureka
- Configuration Keycloak pour dev et docker
- Profils séparés pour chaque environnement

#### Equipment Service
- S'enregistre à Eureka
- Configuration base de données PostgreSQL
- Endpoints de management configurés

#### User Service
- S'enregistre à Eureka
- Configuration base de données PostgreSQL
- Retry configuration pour Config Server

### 4. Ordre de Démarrage Recommandé

1. **Config Server** (port 8888)
2. **Discovery Service** (port 8761)
3. **Base de données PostgreSQL** (port 5432)
4. **Keycloak** (port 8181 en dev, 8080 en docker)
5. **Services métier** (Gateway, Equipment, User, etc.)

### 5. Utilisation des Profils

#### Pour l'environnement local :
```bash
java -jar service.jar --spring.profiles.active=dev
```

#### Pour Docker :
```yaml
environment:
  SPRING_PROFILES_ACTIVE: docker
```

### 6. Vérification du Fonctionnement

#### Eureka Dashboard
- Local : `http://localhost:8761`
- Docker : `http://discovery-service:8761`

#### Config Server
- Local : `http://localhost:8888/actuator/health`
- Docker : `http://config-server:8888/actuator/health`

#### Endpoints de Health Check
- Gateway : `http://localhost:8080/actuator/health`
- Equipment : `http://localhost:8082/actuator/health`
- User : `http://localhost:8084/actuator/health`

### 7. Configuration Keycloak

#### Environnement Dev
- URL : `http://localhost:8181/realms/auth-service-realm`
- Client ID : `gateway-client`

#### Environnement Docker
- URL : `http://keycloak:8080/realms/auth-service-realm`
- Client ID : `gateway-client`

### 8. Fichiers de Configuration Créés

Pour chaque service, les fichiers suivants ont été créés/modifiés :
- `application.properties` (configuration par défaut avec profil dev)
- `application-dev.properties` (configuration spécifique dev)
- `application-docker.properties` (configuration spécifique docker)

### 9. Points Importants

1. **Config Server** ne doit JAMAIS s'enregistrer à Eureka
2. **Discovery Service** ne doit JAMAIS s'enregistrer à lui-même
3. Les autres services doivent attendre que Config Server et Discovery Service soient démarrés
4. Utiliser les bons hostnames selon l'environnement (localhost vs noms de services Docker)
5. Keycloak doit être configuré différemment selon l'environnement

### 10. Dépannage

Si un service ne s'enregistre pas :
1. Vérifier que le profil correct est activé
2. Vérifier que Config Server est accessible
3. Vérifier que Discovery Service est démarré
4. Consulter les logs pour les erreurs de connexion
5. Vérifier les configurations Eureka dans les fichiers properties

