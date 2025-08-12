#!/bin/bash
set -e # Arrête le script si une commande échoue

echo "🚀 Démarrage de l'initialisation multi-bases PostgreSQL..."

# Exécute le SQL en tant qu'utilisateur postgres superuser
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- ==================================
    -- CRÉATION DES UTILISATEURS
    -- ==================================
    CREATE USER equipment_user WITH PASSWORD 'equipment_password';
    CREATE USER notification_user WITH PASSWORD 'notification_password';
    CREATE USER user_user WITH ENCRYPTED PASSWORD 'user_password';
    CREATE USER analysis_user WITH ENCRYPTED PASSWORD 'analysis_password';

    -- ==================================
    -- CRÉATION DES BASES DE DONNÉES
    -- ==================================
    -- La base 'keycloak_db' est déjà créée par les variables d'environnement
    -- Il suffit de changer son propriétaire si nécessaire (ici, c'est déjà le bon)

    -- Création des autres bases de données
    CREATE DATABASE equipment_db;
    CREATE DATABASE notification_db;
    CREATE DATABASE user_db;
    CREATE DATABASE analysis_db;

    -- ==================================
    -- ATTRIBUTION DES PRIVILÈGES SUR LES BASES
    -- ==================================
    GRANT ALL PRIVILEGES ON DATABASE equipment_db TO equipment_user;
    GRANT ALL PRIVILEGES ON DATABASE notification_db TO notification_user;
    GRANT ALL PRIVILEGES ON DATABASE user_db TO user_user;
    GRANT ALL PRIVILEGES ON DATABASE analysis_db TO analysis_user;
EOSQL

echo "✅ Bases de données et utilisateurs créés avec succès."

# ==================================
# CONFIGURATION DE LA BASE EQUIPMENT_DB
# ==================================
echo "🔧 Configuration de equipment_db..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "equipment_db" <<-EOSQL
    GRANT ALL ON SCHEMA public TO equipment_user;
    GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO equipment_user;
    GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO equipment_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO equipment_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO equipment_user;
EOSQL

# ==================================
# CONFIGURATION DE LA BASE NOTIFICATION_DB
# ==================================
echo "📧 Configuration de notification_db..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "notification_db" <<-EOSQL
    GRANT ALL ON SCHEMA public TO notification_user;
    GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO notification_user;
    GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO notification_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO notification_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO notification_user;
EOSQL

# ==================================
# CONFIGURATION DE LA BASE USER_DB
# ==================================
echo "👥 Configuration de user_db..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "user_db" <<-EOSQL
    GRANT ALL ON SCHEMA public TO user_user;
    GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO user_user;
    GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO user_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO user_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO user_user;
EOSQL

# ==================================
# CONFIGURATION DE LA BASE ANALYSIS_DB
# ==================================
echo "📊 Configuration de analysis_db..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "analysis_db" <<-EOSQL
    -- Attribution des privilèges sur le schéma public
    GRANT ALL ON SCHEMA public TO analysis_user;
    GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO analysis_user;
    GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO analysis_user;

    -- Attribution des privilèges par défaut pour les futures tables et séquences
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO analysis_user;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO analysis_user;

    -- ==================================
    -- CRÉATION D'INDEX POUR OPTIMISER LES PERFORMANCES
    -- ==================================
    -- Ces index seront créés automatiquement par Hibernate, mais on peut les pré-créer
    -- Ils sont commentés car les tables n'existent pas encore

    -- Index pour les recommandations de maintenance
    -- CREATE INDEX IF NOT EXISTS idx_recommandations_equipment_id ON recommandations_maintenance(equipment_id);
    -- CREATE INDEX IF NOT EXISTS idx_recommandations_status ON recommandations_maintenance(status);
    -- CREATE INDEX IF NOT EXISTS idx_recommandations_priorite ON recommandations_maintenance(priorite);
    -- CREATE INDEX IF NOT EXISTS idx_recommandations_date_creation ON recommandations_maintenance(date_creation);

    -- Index pour les rapports d'analyse
    -- CREATE INDEX IF NOT EXISTS idx_rapports_type_rapport ON rapports_analyse(type_rapport);
    -- CREATE INDEX IF NOT EXISTS idx_rapports_status ON rapports_analyse(status);
    -- CREATE INDEX IF NOT EXISTS idx_rapports_date_generation ON rapports_analyse(date_generation);
    -- CREATE INDEX IF NOT EXISTS idx_rapports_genere_par ON rapports_analyse(genere_par);

    -- Index pour les métriques KPI
    -- CREATE INDEX IF NOT EXISTS idx_metriques_nom_metrique ON metriques_kpi(nom_metrique);
    -- CREATE INDEX IF NOT EXISTS idx_metriques_categorie ON metriques_kpi(categorie);
    -- CREATE INDEX IF NOT EXISTS idx_metriques_status ON metriques_kpi(status);
    -- CREATE INDEX IF NOT EXISTS idx_metriques_date_calcul ON metriques_kpi(date_calcul);

    -- Index pour les modèles prédictifs
    -- CREATE INDEX IF NOT EXISTS idx_modeles_nom_modele ON modeles_predictifs(nom_modele);
    -- CREATE INDEX IF NOT EXISTS idx_modeles_type_modele ON modeles_predictifs(type_modele);
    -- CREATE INDEX IF NOT EXISTS idx_modeles_status ON modeles_predictifs(status);
    -- CREATE INDEX IF NOT EXISTS idx_modeles_algorithme ON modeles_predictifs(algorithme);

    -- Index pour les analyses de tendance
    -- CREATE INDEX IF NOT EXISTS idx_analyses_type_analyse ON analyses_tendance(type_analyse);
    -- CREATE INDEX IF NOT EXISTS idx_analyses_metrique ON analyses_tendance(metrique);
    -- CREATE INDEX IF NOT EXISTS idx_analyses_tendance ON analyses_tendance(tendance);
    -- CREATE INDEX IF NOT EXISTS idx_analyses_type_equipement ON analyses_tendance(type_equipement);

    -- ==================================
    -- MESSAGE DE CONFIRMATION
    -- ==================================
    SELECT 'Base de données analysis_db initialisée avec succès pour l''utilisateur analysis_user' AS message;
EOSQL

# ==================================
# VÉRIFICATION DE L'INITIALISATION
# ==================================
echo "🔍 Vérification des bases de données créées..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- Liste des bases de données créées
    SELECT datname as "Base de données",
           pg_get_userbyid(datdba) as "Propriétaire"
    FROM pg_database
    WHERE datname IN ('equipment_db', 'notification_db', 'user_db', 'analysis_db', 'keycloak_db')
    ORDER BY datname;

    -- Liste des utilisateurs créés
    SELECT usename as "Utilisateur",
           CASE
               WHEN usesuper THEN 'Superuser'
               ELSE 'Utilisateur normal'
           END as "Type"
    FROM pg_user
    WHERE usename IN ('equipment_user', 'notification_user', 'user_user', 'analysis_user')
    ORDER BY usename;
EOSQL

echo ""
echo "🎉 ===== RÉSUMÉ DE L'INITIALISATION ====="
echo "✅ Bases de données créées :"
echo "   - equipment_db (utilisateur: equipment_user)"
echo "   - notification_db (utilisateur: notification_user)"
echo "   - user_db (utilisateur: user_user)"
echo "   - analysis_db (utilisateur: analysis_user)"
echo "   - keycloak_db (utilisateur existant)"
echo ""
echo "✅ Privilèges configurés pour tous les utilisateurs"
echo "✅ Index préparés pour analysis_db (seront créés par Hibernate)"
echo ""
echo "🚀 Initialisation multi-bases terminée avec succès!"
echo "=============================================="