#!/bin/bash

# Script d'arrêt pour l'environnement de développement SDSGPI

echo "🛑 Arrêt de l'environnement de développement SDSGPI"
echo "=================================================="

# Arrêter les services par leurs PIDs si le fichier existe
if [ -f .pids ]; then
    echo "📋 Arrêt des services via les PIDs sauvegardés..."
    while read pid; do
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid"
            echo "   ✅ Service avec PID $pid arrêté"
        else
            echo "   ⚠️  Service avec PID $pid déjà arrêté"
        fi
    done < .pids
    rm .pids
else
    echo "📋 Aucun fichier PID trouvé, arrêt par nom de processus..."
    
    # Arrêter les services Java par nom
    pkill -f "config-server"
    pkill -f "discovery"
    pkill -f "gateway"
    pkill -f "equipement-service"
    pkill -f "user-service"
    
    echo "   ✅ Tentative d'arrêt de tous les services Java SDSGPI"
fi

# Arrêter les services par port (au cas où)
echo "🔍 Vérification des ports utilisés..."

ports=(8888 8761 8080 8082 8084)
for port in "${ports[@]}"; do
    pid=$(lsof -ti:$port 2>/dev/null)
    if [ ! -z "$pid" ]; then
        kill "$pid" 2>/dev/null
        echo "   ✅ Service sur le port $port arrêté (PID: $pid)"
    fi
done

# Nettoyer les logs si demandé
read -p "🗑️  Voulez-vous supprimer les fichiers de logs ? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf logs/*.log
    echo "   ✅ Logs supprimés"
fi

echo ""
echo "✅ Environnement de développement arrêté avec succès !"
echo "=================================================="

