# Guide d'Intégration - Analysis Service

## Vue d'ensemble de l'intégration

Ce guide détaille comment intégrer l'Analysis Service dans votre architecture microservices existante pour gérer les analyses, recommandations de maintenance, métriques KPI, modèles prédictifs et analyses de tendance de manière centralisée et intelligente.

## Architecture d'intégration

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│    Keycloak     │    │   API Gateway   │    │ Analysis Service│
│  (Auth Server)  │────│  (Entry Point)  │────│ (AI & Analytics)│
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │                        │
                                │                        │
                       ┌────────▼────────┐              │
                       │  Microservices  │◄─────────────┘
                       │   (Equipment,   │
                       │ User, Notification)│
                       └─────────────────┘
```

## Étape 1 : Mise à jour de votre docker-compose.yml

### 1.1 Ajout du script d'initialisation de la base de données

Ajoutez le contenu suivant à votre fichier `postgres-init/init-analysis-db.sql` :

```sql
-- Création de la base de données pour l'analysis-service
CREATE DATABASE analysis_db;
CREATE USER analysis_user WITH ENCRYPTED PASSWORD 'analysis_password';
GRANT ALL PRIVILEGES ON DATABASE analysis_db TO analysis_user;

\c analysis_db;
GRANT ALL ON SCHEMA public TO analysis_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO analysis_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO analysis_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO analysis_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO analysis_user;
```

### 1.2 Ajout du service analysis-service

Ajoutez cette section à votre `docker-compose.yml` existant :

```yaml
  analysis-service:
    build:
      context: ./services/analysis-service
    container_name: analysis_service_container
    hostname: analysis-service
    ports:
      - "8085:8085"
      - "9004:9004"
    depends_on:
      postgres_db:
        condition: service_healthy
      config-server:
        condition: service_healthy
      discovery-service:
        condition: service_healthy
      user-service:
        condition: service_healthy
    networks:
      - sdsgpi_net
    environment:
      # Spring Configuration
      - SPRING_PROFILES_ACTIVE=docker
      - SPRING_APPLICATION_NAME=analysis-service
      - SERVER_PORT=8085
      
      # Config Server
      - SPRING_CONFIG_IMPORT=optional:configserver:http://config-server:8888
      - SPRING_CLOUD_CONFIG_USERNAME=admin
      - SPRING_CLOUD_CONFIG_PASSWORD=admin
      
      # Eureka Discovery
      - EUREKA_CLIENT_SERVICEURL_DEFAULTZONE=http://admin:admin123@discovery-service:8761/eureka/
      - EUREKA_CLIENT_REGISTER_WITH_EUREKA=true
      - EUREKA_CLIENT_FETCH_REGISTRY=true
      - EUREKA_CLIENT_ENABLED=true
      - EUREKA_INSTANCE_HOSTNAME=analysis-service
      - EUREKA_INSTANCE_INSTANCE_ID=analysis-service:8085
      
      # Database Configuration
      - SPRING_DATASOURCE_URL=jdbc:postgresql://postgres_db:5432/analysis_db
      - SPRING_DATASOURCE_USERNAME=analysis_user
      - SPRING_DATASOURCE_PASSWORD=analysis_password
      - SPRING_JPA_HIBERNATE_DDL_AUTO=update
      
      # Security Configuration
      - SPRING_SECURITY_OAUTH2_RESOURCESERVER_JWT_ISSUER_URI=http://keycloak:8080/realms/auth-service-realm
      - SPRING_SECURITY_OAUTH2_RESOURCESERVER_JWT_JWK_SET_URI=http://keycloak:8080/realms/auth-service-realm/protocol/openid_connect/certs
      
      # Management Endpoints
      - MANAGEMENT_SERVER_PORT=9004
      - MANAGEMENT_ENDPOINTS_WEB_EXPOSURE_INCLUDE=health,info,metrics,prometheus,eureka
      - MANAGEMENT_ENDPOINT_HEALTH_SHOW_DETAILS=always
      
      # Analysis Service Specific
      - ANALYSIS_SERVICE_BATCH_SIZE=100
      - ANALYSIS_SERVICE_CACHE_TTL=3600
      - ANALYSIS_SERVICE_PREDICTION_ENABLED=true
      - ANALYSIS_SERVICE_REPORTS_MAX_SIZE=10MB
      
      # JVM Options
      - JAVA_OPTS=-Xmx1g -Xms512m -XX:+UseG1GC
      
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9004/actuator/health"]
      interval: 15s
      timeout: 10s
      start_period: 120s
      retries: 10
    restart: unless-stopped
    volumes:
      - analysis_logs:/app/logs
      - analysis_reports:/app/reports
```

### 1.3 Mise à jour de la configuration Gateway

Ajoutez cette route à votre configuration Gateway :

```yaml
spring:
  cloud:
    gateway:
      routes:
        # ... vos routes existantes ...
        
        - id: analysis-service
          uri: lb://analysis-service
          predicates:
            - Path=/api/recommandations/**, /api/metriques/**, /api/rapports/**, /api/modeles/**, /api/tendances/**
          filters:
            - StripPrefix=0
```

## Étape 2 : Intégration dans vos microservices existants

### 2.1 Client Feign pour Analysis Service

Dans chaque microservice qui aura besoin de communiquer avec l'Analysis Service, ajoutez :

#### Dépendance Maven (si pas déjà présente)
```xml
<dependency>
    <groupId>org.springframework.cloud</groupId>
    <artifactId>spring-cloud-starter-openfeign</artifactId>
</dependency>
```

#### Interface Feign Client
```java
package com.sdsgpi.equipmentservice.client;

import com.sdsgpi.analysisservice.dto.*;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@FeignClient(name = "analysis-service", path = "/api")
public interface AnalysisServiceClient {

    // Recommandations de maintenance
    @PostMapping("/recommandations")
    RecommandationMaintenanceDto createRecommandation(@RequestBody CreateRecommandationRequest request);
    
    @GetMapping("/recommandations/equipment/{equipmentId}")
    List<RecommandationMaintenanceDto> getRecommandationsByEquipment(@PathVariable Long equipmentId);
    
    @GetMapping("/recommandations/urgent")
    List<RecommandationMaintenanceDto> getUrgentRecommandations();
    
    @PutMapping("/recommandations/{id}/approve")
    RecommandationMaintenanceDto approveRecommandation(@PathVariable Long id, @RequestParam String approvedBy);

    // Métriques KPI
    @PostMapping("/metriques")
    MetriqueKPIDto createMetrique(@RequestBody CreateMetriqueRequest request);
    
    @PutMapping("/metriques/{id}/value")
    MetriqueKPIDto updateMetriqueValue(@PathVariable Long id, @RequestParam Double nouvelleValeur);
    
    @GetMapping("/metriques/alerts")
    List<MetriqueKPIDto> getMetricsWithAlert();
    
    @GetMapping("/metriques/category/{categorie}")
    List<MetriqueKPIDto> getMetriquesByCategory(@PathVariable String categorie);

    // Rapports d'analyse
    @PostMapping("/rapports")
    RapportAnalyseDto createRapport(@RequestBody CreateRapportRequest request);
    
    @GetMapping("/rapports/completed")
    List<RapportAnalyseDto> getCompletedReports();
}
```

### 2.2 Activation de Feign

Dans votre classe principale :

```java
@SpringBootApplication
@EnableFeignClients
@EnableDiscoveryClient
public class EquipmentServiceApplication {
    public static void main(String[] args) {
        SpringApplication.run(EquipmentServiceApplication.class, args);
    }
}
```

### 2.3 Utilisation dans vos services

#### Service Equipment avec intégration Analysis

```java
@Service
@RequiredArgsConstructor
@Slf4j
public class EquipmentAnalysisService {

    private final AnalysisServiceClient analysisClient;
    private final EquipmentRepository equipmentRepository;

    /**
     * Analyse un équipement et génère des recommandations
     */
    public void analyzeEquipment(Long equipmentId) {
        Equipment equipment = equipmentRepository.findById(equipmentId)
            .orElseThrow(() -> new EquipmentNotFoundException("Equipment not found: " + equipmentId));

        // Analyser les données de l'équipement
        EquipmentAnalysisResult analysis = performAnalysis(equipment);

        // Générer des recommandations si nécessaire
        if (analysis.requiresMaintenance()) {
            createMaintenanceRecommendation(equipment, analysis);
        }

        // Mettre à jour les métriques KPI
        updateEquipmentMetrics(equipment, analysis);
    }

    private void createMaintenanceRecommendation(Equipment equipment, EquipmentAnalysisResult analysis) {
        CreateRecommandationRequest request = CreateRecommandationRequest.builder()
            .equipmentId(equipment.getId())
            .typeRecommandation(analysis.getMaintenanceType())
            .titre("Maintenance recommandée pour " + equipment.getName())
            .description(analysis.getDescription())
            .priorite(analysis.getPriority())
            .dateSuggere(analysis.getSuggestedDate())
            .scoreConfiance(analysis.getConfidenceScore())
            .coutEstime(analysis.getEstimatedCost())
            .build();

        try {
            RecommandationMaintenanceDto recommandation = analysisClient.createRecommandation(request);
            log.info("Recommandation créée avec l'ID {} pour l'équipement {}", 
                recommandation.getId(), equipment.getId());
        } catch (Exception e) {
            log.error("Erreur lors de la création de la recommandation pour l'équipement {}", 
                equipment.getId(), e);
        }
    }

    private void updateEquipmentMetrics(Equipment equipment, EquipmentAnalysisResult analysis) {
        // Mettre à jour le taux de disponibilité
        updateMetric("DISPONIBILITE_" + equipment.getId(), 
            analysis.getAvailabilityRate(), "Taux de disponibilité");

        // Mettre à jour l'efficacité
        updateMetric("EFFICACITE_" + equipment.getId(), 
            analysis.getEfficiencyRate(), "Taux d'efficacité");

        // Mettre à jour le temps moyen entre pannes (MTBF)
        updateMetric("MTBF_" + equipment.getId(), 
            analysis.getMtbf(), "Temps moyen entre pannes");
    }

    private void updateMetric(String metricName, Double value, String description) {
        try {
            // Essayer de mettre à jour une métrique existante
            analysisClient.updateMetriqueValue(getMetricId(metricName), value);
        } catch (Exception e) {
            // Si la métrique n'existe pas, la créer
            CreateMetriqueRequest request = CreateMetriqueRequest.builder()
                .nomMetrique(metricName)
                .categorie("EQUIPMENT")
                .valeurActuelle(value)
                .unite(getMetricUnit(metricName))
                .periodeCalcul("TEMPS_REEL")
                .build();

            try {
                analysisClient.createMetrique(request);
                log.info("Métrique {} créée avec la valeur {}", metricName, value);
            } catch (Exception ex) {
                log.error("Erreur lors de la création de la métrique {}", metricName, ex);
            }
        }
    }
}
```

#### Service de notification avec alertes

```java
@Service
@RequiredArgsConstructor
@Slf4j
public class AlertNotificationService {

    private final AnalysisServiceClient analysisClient;
    private final NotificationService notificationService;

    @Scheduled(fixedRate = 300000) // Toutes les 5 minutes
    public void checkForAlerts() {
        try {
            // Récupérer les métriques avec alerte
            List<MetriqueKPIDto> alertMetrics = analysisClient.getMetricsWithAlert();
            
            for (MetriqueKPIDto metric : alertMetrics) {
                sendAlertNotification(metric);
            }

            // Récupérer les recommandations urgentes
            List<RecommandationMaintenanceDto> urgentRecommandations = 
                analysisClient.getUrgentRecommandations();
            
            for (RecommandationMaintenanceDto recommandation : urgentRecommandations) {
                sendUrgentRecommandationNotification(recommandation);
            }

        } catch (Exception e) {
            log.error("Erreur lors de la vérification des alertes", e);
        }
    }

    private void sendAlertNotification(MetriqueKPIDto metric) {
        String message = String.format(
            "🚨 ALERTE MÉTRIQUE: %s\n" +
            "Valeur actuelle: %.2f %s\n" +
            "Seuil d'alerte: %.2f %s\n" +
            "Catégorie: %s",
            metric.getNomMetrique(),
            metric.getValeurActuelle(), metric.getUnite(),
            metric.getSeuilAlerte(), metric.getUnite(),
            metric.getCategorie()
        );

        notificationService.sendAlert("METRIC_ALERT", message, "HIGH");
    }

    private void sendUrgentRecommandationNotification(RecommandationMaintenanceDto recommandation) {
        String message = String.format(
            "⚠️ RECOMMANDATION URGENTE: %s\n" +
            "Équipement ID: %d\n" +
            "Priorité: %s\n" +
            "Coût estimé: %.2f €\n" +
            "Score de confiance: %.0f%%",
            recommandation.getTitre(),
            recommandation.getEquipmentId(),
            recommandation.getPriorite(),
            recommandation.getCoutEstime(),
            recommandation.getScoreConfiance() * 100
        );

        notificationService.sendAlert("URGENT_RECOMMENDATION", message, "CRITICAL");
    }
}
```

### 2.4 Service de rapports automatisés

```java
@Service
@RequiredArgsConstructor
@Slf4j
public class AutomatedReportingService {

    private final AnalysisServiceClient analysisClient;
    private final EmailService emailService;

    @Scheduled(cron = "0 0 8 1 * ?") // Premier jour de chaque mois à 8h
    public void generateMonthlyMaintenanceReport() {
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime startOfMonth = now.withDayOfMonth(1).withHour(0).withMinute(0).withSecond(0);
        LocalDateTime endOfMonth = now.withDayOfMonth(now.toLocalDate().lengthOfMonth())
            .withHour(23).withMinute(59).withSecond(59);

        CreateRapportRequest request = CreateRapportRequest.builder()
            .nomRapport("Rapport mensuel de maintenance - " + now.getMonth() + " " + now.getYear())
            .typeRapport("MAINTENANCE_MENSUEL")
            .description("Rapport automatique des activités de maintenance du mois")
            .dateDebut(startOfMonth)
            .finPeriode(endOfMonth)
            .format("PDF")
            .build();

        try {
            RapportAnalyseDto rapport = analysisClient.createRapport(request);
            log.info("Rapport mensuel créé avec l'ID {}", rapport.getId());
            
            // Programmer l'envoi du rapport une fois terminé
            scheduleReportDelivery(rapport.getId());
            
        } catch (Exception e) {
            log.error("Erreur lors de la création du rapport mensuel", e);
        }
    }

    @Scheduled(cron = "0 0 18 * * FRI") // Tous les vendredis à 18h
    public void generateWeeklyKPIReport() {
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime startOfWeek = now.minusDays(7);

        CreateRapportRequest request = CreateRapportRequest.builder()
            .nomRapport("Rapport hebdomadaire KPI - Semaine " + now.get(ChronoField.ALIGNED_WEEK_OF_YEAR))
            .typeRapport("KPI_HEBDOMADAIRE")
            .description("Rapport automatique des KPI de la semaine")
            .dateDebut(startOfWeek)
            .finPeriode(now)
            .format("EXCEL")
            .build();

        try {
            RapportAnalyseDto rapport = analysisClient.createRapport(request);
            log.info("Rapport hebdomadaire KPI créé avec l'ID {}", rapport.getId());
            
        } catch (Exception e) {
            log.error("Erreur lors de la création du rapport hebdomadaire KPI", e);
        }
    }
}
```

## Étape 3 : Configuration des permissions et sécurité

### 3.1 Rôles et permissions dans Keycloak

Ajoutez ces rôles dans votre realm Keycloak :

```json
{
  "roles": [
    {
      "name": "ANALYST",
      "description": "Analyste - Accès complet aux analyses et métriques"
    },
    {
      "name": "MAINTENANCE_MANAGER",
      "description": "Responsable maintenance - Gestion des recommandations"
    },
    {
      "name": "REPORT_VIEWER",
      "description": "Lecteur de rapports - Accès en lecture aux rapports"
    },
    {
      "name": "KPI_MANAGER",
      "description": "Gestionnaire KPI - Gestion des métriques et indicateurs"
    }
  ]
}
```

### 3.2 Configuration des permissions dans Analysis Service

```java
@RestController
@RequestMapping("/api/recommandations")
@PreAuthorize("hasRole('USER')")
public class RecommandationMaintenanceController {

    @PostMapping
    @PreAuthorize("hasRole('ANALYST') or hasRole('MAINTENANCE_MANAGER')")
    public ResponseEntity<RecommandationMaintenanceDto> createRecommandation(...) {
        // ...
    }

    @PutMapping("/{id}/approve")
    @PreAuthorize("hasRole('MAINTENANCE_MANAGER') or hasRole('ADMIN')")
    public ResponseEntity<RecommandationMaintenanceDto> approveRecommandation(...) {
        // ...
    }

    @GetMapping
    @PreAuthorize("hasRole('ANALYST') or hasRole('MAINTENANCE_MANAGER') or hasRole('REPORT_VIEWER')")
    public ResponseEntity<List<RecommandationMaintenanceDto>> getAllRecommandations() {
        // ...
    }
}
```

## Étape 4 : Tests d'intégration

### 4.1 Test de création de recommandation

```java
@SpringBootTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class AnalysisServiceIntegrationTest {

    @Autowired
    private TestRestTemplate restTemplate;

    @Test
    void shouldCreateRecommandationFromEquipmentService() {
        // Simuler un header X-User-Info
        String userInfoJson = "{\"userId\":\"test-analyst\",\"username\":\"analyst\",\"roles\":[\"ANALYST\"]}";
        String encodedUserInfo = Base64.getEncoder().encodeToString(userInfoJson.getBytes());
        
        HttpHeaders headers = new HttpHeaders();
        headers.set("X-User-Info", encodedUserInfo);
        headers.setContentType(MediaType.APPLICATION_JSON);
        
        CreateRecommandationRequest request = CreateRecommandationRequest.builder()
            .equipmentId(1L)
            .typeRecommandation("MAINTENANCE_PREVENTIVE")
            .titre("Test de recommandation")
            .priorite(RecommandationMaintenance.PrioriteRecommandation.MOYENNE)
            .build();
        
        HttpEntity<CreateRecommandationRequest> entity = new HttpEntity<>(request, headers);
        
        ResponseEntity<RecommandationMaintenanceDto> response = restTemplate.exchange(
            "/api/recommandations",
            HttpMethod.POST,
            entity,
            RecommandationMaintenanceDto.class
        );
        
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(response.getBody().getTitre()).isEqualTo("Test de recommandation");
    }
}
```

### 4.2 Test de mise à jour de métrique

```java
@Test
void shouldUpdateMetricFromEquipmentService() {
    // Créer d'abord une métrique
    CreateMetriqueRequest createRequest = CreateMetriqueRequest.builder()
        .nomMetrique("Test Metric")
        .categorie("TEST")
        .valeurActuelle(50.0)
        .unite("%")
        .periodeCalcul("TEMPS_REEL")
        .build();
    
    ResponseEntity<MetriqueKPIDto> createResponse = restTemplate.postForEntity(
        "/api/metriques", createRequest, MetriqueKPIDto.class);
    
    Long metricId = createResponse.getBody().getId();
    
    // Mettre à jour la valeur
    ResponseEntity<MetriqueKPIDto> updateResponse = restTemplate.exchange(
        "/api/metriques/" + metricId + "/value?nouvelleValeur=75.0",
        HttpMethod.PUT,
        null,
        MetriqueKPIDto.class
    );
    
    assertThat(updateResponse.getStatusCode()).isEqualTo(HttpStatus.OK);
    assertThat(updateResponse.getBody().getValeurActuelle()).isEqualTo(75.0);
}
```

## Étape 5 : Déploiement et vérification

### 5.1 Déploiement complet

```bash
# 1. Arrêter les services existants
docker-compose down

# 2. Construire et démarrer tous les services
docker-compose up --build

# 3. Vérifier que tous les services sont en cours d'exécution
docker-compose ps
```

### 5.2 Vérifications post-déploiement

```bash
# Vérifier la santé de l'analysis-service
curl http://localhost:9004/actuator/health

# Vérifier l'enregistrement dans Eureka
curl http://localhost:8761/eureka/apps/ANALYSIS-SERVICE

# Tester l'API de l'analysis-service
curl -H "Authorization: Bearer YOUR_JWT_TOKEN" \
     http://localhost:8085/api/recommandations

# Vérifier la documentation Swagger
open http://localhost:8085/swagger-ui.html
```

### 5.3 Test de bout en bout

```bash
# 1. Obtenir un token depuis Keycloak
TOKEN=$(curl -X POST "http://localhost:8181/realms/auth-service-realm/protocol/openid_connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password" \
  -d "client_id=your-client-id" \
  -d "username=analyst" \
  -d "password=password" | jq -r '.access_token')

# 2. Créer une recommandation via la Gateway
curl -X POST "http://localhost:8080/api/recommandations" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "equipmentId": 1,
    "typeRecommandation": "MAINTENANCE_PREVENTIVE",
    "titre": "Test d'\''intégration",
    "priorite": "MOYENNE"
  }'

# 3. Créer une métrique
curl -X POST "http://localhost:8080/api/metriques" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "nomMetrique": "Test Integration Metric",
    "categorie": "TEST",
    "valeurActuelle": 85.5,
    "unite": "%",
    "periodeCalcul": "TEMPS_REEL"
  }'

# 4. Lister les recommandations
curl -H "Authorization: Bearer $TOKEN" \
     http://localhost:8080/api/recommandations
```

## Dépannage

### Problèmes courants et solutions

#### 1. Service non accessible depuis les autres microservices
**Symptôme** : `Connection refused` ou `Service unavailable`
**Solution** : Vérifiez que le service est enregistré dans Eureka et que les ports sont correctement exposés

#### 2. Erreur de permissions lors de l'accès aux APIs
**Symptôme** : `403 Forbidden` ou `Access Denied`
**Solution** : Vérifiez les rôles dans Keycloak et les annotations `@PreAuthorize`

#### 3. Erreur de sérialisation JSON avec Feign
**Symptôme** : `JsonProcessingException` ou `Could not read JSON`
**Solution** : Vérifiez la configuration Jackson et la compatibilité des DTOs

#### 4. Timeout lors des appels Feign
**Symptôme** : `Read timeout` ou `Connect timeout`
**Solution** : Configurez les timeouts Feign :

```yaml
feign:
  client:
    config:
      analysis-service:
        connectTimeout: 5000
        readTimeout: 10000
```

### Logs de débogage

```properties
# Dans application.properties de vos microservices
logging.level.com.sdsgpi.analysisservice=DEBUG
logging.level.feign=DEBUG
logging.level.org.springframework.cloud.openfeign=DEBUG
```

## Conclusion

Cette intégration vous permet de :

1. **Centraliser** toutes les analyses et métriques
2. **Automatiser** la génération de recommandations
3. **Surveiller** les performances en temps réel
4. **Générer** des rapports automatisés
5. **Prédire** les besoins de maintenance

L'Analysis Service devient le cerveau analytique de votre architecture, fournissant des insights intelligents pour optimiser la maintenance et les performances de vos équipements.

Pour toute question ou problème d'intégration, consultez les logs des services et la documentation Swagger de l'Analysis Service.

