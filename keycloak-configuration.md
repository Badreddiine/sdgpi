# Configuration Keycloak pour SDSGPI

## Vue d'ensemble

Keycloak est configuré pour fournir l'authentification et l'autorisation pour l'ensemble des microservices SDSGPI.

## Configuration par Environnement

### Environnement Dev (Local)
- **URL Keycloak** : `http://localhost:8181`
- **Realm** : `auth-service-realm`
- **Port** : 8181 (mappé depuis le port 8080 du conteneur)

### Environnement Docker
- **URL Keycloak** : `http://keycloak:8080`
- **Realm** : `auth-service-realm`
- **Port** : 8080 (port interne du conteneur)

## Services Configurés avec Keycloak

### Gateway Service
Le Gateway Service est le point d'entrée principal et gère l'authentification OAuth2 avec Keycloak.

#### Configuration Dev (`application-dev.properties`)
```properties
# Configuration Keycloak pour Dev (localhost)
spring.security.oauth2.client.registration.keycloak.client-id=gateway-client
spring.security.oauth2.client.registration.keycloak.client-secret=change-me
spring.security.oauth2.client.registration.keycloak.authorization-grant-type=authorization_code
spring.security.oauth2.client.registration.keycloak.redirect-uri={baseUrl}/login/oauth2/code/{registrationId}
spring.security.oauth2.client.registration.keycloak.scope=openid,profile,email

spring.security.oauth2.client.provider.keycloak.authorization-uri=http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/auth
spring.security.oauth2.client.provider.keycloak.token-uri=http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/token
spring.security.oauth2.client.provider.keycloak.user-info-uri=http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/userinfo
spring.security.oauth2.client.provider.keycloak.jwk-set-uri=http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/certs
spring.security.oauth2.client.provider.keycloak.user-name-attribute=preferred_username
```

#### Configuration Docker (`application-docker.properties`)
```properties
# Configuration Keycloak pour Docker
spring.security.oauth2.client.registration.keycloak.client-id=gateway-client
spring.security.oauth2.client.registration.keycloak.client-secret=change-me
spring.security.oauth2.client.registration.keycloak.authorization-grant-type=authorization_code
spring.security.oauth2.client.registration.keycloak.redirect-uri={baseUrl}/login/oauth2/code/{registrationId}
spring.security.oauth2.client.registration.keycloak.scope=openid,profile,email

spring.security.oauth2.client.provider.keycloak.authorization-uri=http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/auth
spring.security.oauth2.client.provider.keycloak.token-uri=http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/token
spring.security.oauth2.client.provider.keycloak.user-info-uri=http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/userinfo
spring.security.oauth2.client.provider.keycloak.jwk-set-uri=http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/certs
spring.security.oauth2.client.provider.keycloak.user-name-attribute=preferred_username
```

## Configuration Keycloak Realm

### Realm : auth-service-realm

#### Clients
1. **gateway-client**
   - Client ID : `gateway-client`
   - Client Secret : `change-me` (à modifier en production)
   - Valid Redirect URIs : `http://localhost:8080/login/oauth2/code/keycloak` (dev), `http://gateway:8080/login/oauth2/code/keycloak` (docker)
   - Client Protocol : `openid-connect`
   - Access Type : `confidential`

#### Utilisateurs
- Admin : `admin` / `admin`
- Utilisateurs de test selon les besoins

#### Rôles
- `admin` : Administrateur système
- `user` : Utilisateur standard
- `manager` : Gestionnaire

## Endpoints Keycloak

### Environnement Dev
- **Admin Console** : `http://localhost:8181/admin`
- **Realm** : `http://localhost:8181/realms/auth-service-realm`
- **Auth Endpoint** : `http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/auth`
- **Token Endpoint** : `http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/token`
- **UserInfo Endpoint** : `http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/userinfo`
- **JWK Set** : `http://localhost:8181/realms/auth-service-realm/protocol/openid-connect/certs`

### Environnement Docker
- **Admin Console** : `http://keycloak:8080/admin`
- **Realm** : `http://keycloak:8080/realms/auth-service-realm`
- **Auth Endpoint** : `http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/auth`
- **Token Endpoint** : `http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/token`
- **UserInfo Endpoint** : `http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/userinfo`
- **JWK Set** : `http://keycloak:8080/realms/auth-service-realm/protocol/openid-connect/certs`

## Flux d'Authentification

1. L'utilisateur accède à l'application via le Gateway
2. Le Gateway redirige vers Keycloak pour l'authentification
3. L'utilisateur s'authentifie sur Keycloak
4. Keycloak redirige vers le Gateway avec un code d'autorisation
5. Le Gateway échange le code contre un token d'accès
6. Le Gateway utilise le token pour accéder aux informations utilisateur
7. L'utilisateur est authentifié dans l'application

## Sécurité

### Recommandations de Production
1. Changer le client secret par défaut `change-me`
2. Utiliser HTTPS pour tous les endpoints
3. Configurer des certificats SSL valides
4. Restreindre les redirect URIs aux domaines autorisés
5. Activer la validation des tokens JWT
6. Configurer des politiques de mot de passe robustes

### Variables d'Environnement Recommandées
```bash
# Pour le Gateway
KEYCLOAK_CLIENT_SECRET=your-secure-secret-here
KEYCLOAK_REALM_URL=https://your-keycloak-domain.com/realms/auth-service-realm

# Pour Keycloak
KEYCLOAK_ADMIN=admin
KEYCLOAK_ADMIN_PASSWORD=secure-admin-password
```

## Dépannage

### Problèmes Courants
1. **Erreur de connexion à Keycloak** : Vérifier que Keycloak est démarré et accessible
2. **Redirect URI invalide** : Vérifier la configuration des redirect URIs dans Keycloak
3. **Token invalide** : Vérifier la configuration des endpoints et du realm
4. **Client non trouvé** : Vérifier que le client `gateway-client` existe dans le realm

### Logs à Consulter
- Logs du Gateway Service pour les erreurs OAuth2
- Logs de Keycloak pour les erreurs d'authentification
- Logs réseau pour les problèmes de connectivité

## Tests

### Test de Connectivité
```bash
# Test de l'endpoint de santé Keycloak
curl http://localhost:8181/health/ready

# Test de l'endpoint du realm
curl http://localhost:8181/realms/auth-service-realm
```

### Test d'Authentification
1. Accéder à `http://localhost:8080` (Gateway)
2. Être redirigé vers Keycloak
3. S'authentifier avec les identifiants configurés
4. Être redirigé vers l'application avec succès

