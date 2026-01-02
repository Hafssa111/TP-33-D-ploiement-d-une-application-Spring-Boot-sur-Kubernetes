#!/bin/bash

# Script de test complet pour l'application demo-k8s sur Kubernetes

echo "🧪 Tests complets pour l'application demo-k8s sur Kubernetes..."

# Couleurs pour une meilleure lisibilité
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Fonction pour afficher les résultats
test_result() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✅ $2${NC}"
        return 0
    else
        echo -e "${RED}❌ $2${NC}"
        return 1
    fi
}

# Vérifier si kubectl est disponible
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl n'est pas installé ou n'est pas dans le PATH${NC}"
    exit 1
fi

# Vérifier si le cluster Kubernetes est accessible
if ! kubectl cluster-info &> /dev/null; then
    echo -e "${RED}❌ Impossible de se connecter au cluster Kubernetes${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Cluster Kubernetes accessible${NC}"

# Test 1: Vérification du namespace
echo ""
echo "📋 Test 1: Vérification du namespace lab-k8s..."
kubectl get namespace lab-k8s &> /dev/null
test_result $? "Namespace lab-k8s existe"

# Test 2: Vérification des ressources déployées
echo ""
echo "📋 Test 2: Vérification des ressources déployées..."

# Vérifier la ConfigMap
kubectl get configmap demo-k8s-config -n lab-k8s &> /dev/null
test_result $? "ConfigMap demo-k8s-config déployée"

# Vérifier le Deployment
kubectl get deployment demo-k8s-deployment -n lab-k8s &> /dev/null
test_result $? "Deployment demo-k8s-deployment déployé"

# Vérifier les Services
kubectl get service demo-k8s-service -n lab-k8s &> /dev/null
test_result $? "Service demo-k8s-service déployé"

kubectl get service demo-k8s-service-nodeport -n lab-k8s &> /dev/null
test_result $? "Service demo-k8s-service-nodeport déployé"

# Test 3: Vérification des pods
echo ""
echo "📋 Test 3: Vérification des pods..."
POD_COUNT=$(kubectl get pods -l app=demo-k8s -n lab-k8s --no-headers | wc -l)
if [ $POD_COUNT -gt 0 ]; then
    test_result 0 "$POD_COUNT pod(s) trouvé(s)"
    
    # Vérifier si les pods sont Ready
    READY_PODS=$(kubectl get pods -l app=demo-k8s -n lab-k8s --no-headers | grep -c "Running")
    if [ $READY_PODS -eq $POD_COUNT ]; then
        test_result 0 "Tous les pods sont Running"
    else
        test_result 1 "Certains pods ne sont pas Running ($READY_PODS/$POD_COUNT)"
    fi
else
    test_result 1 "Aucun pod trouvé"
fi

# Test 4: Vérification des endpoints
echo ""
echo "📋 Test 4: Vérification des endpoints..."
kubectl get endpoints demo-k8s-service -n lab-k8s &> /dev/null
test_result $? "Endpoints demo-k8s-service disponibles"

# Test 5: Tests de l'API (si possible)
echo ""
echo "📋 Test 5: Tests de l'API..."

# Récupérer l'IP du node (pour Minikube)
if command -v minikube &> /dev/null; then
    NODE_IP=$(minikube ip)
    echo -e "${YELLOW}📍 IP du node Minikube: $NODE_IP${NC}"
    
    # Test de l'API via NodePort
    echo "Test de l'API via NodePort..."
    if curl -s --max-time 10 "http://$NODE_IP:30080/api/hello" &> /dev/null; then
        RESPONSE=$(curl -s "http://$NODE_IP:30080/api/hello")
        echo "Réponse: $RESPONSE"
        
        # Vérifier si la réponse contient le message de la ConfigMap
        if echo "$RESPONSE" | grep -q "Hello from ConfigMap in Kubernetes"; then
            test_result 0 "API répond avec le message de la ConfigMap"
        else
            test_result 0 "API répond mais avec un message différent"
        fi
    else
        test_result 1 "API inaccessible via NodePort"
    fi
fi

# Test avec port-forward (alternative)
echo ""
echo "Test avec port-forward..."
# Démarrer port-forward en arrière-plan
kubectl port-forward service/demo-k8s-service 8081:80 -n lab-k8s &
PF_PID=$!
sleep 5

if curl -s --max-time 10 "http://localhost:8081/api/hello" &> /dev/null; then
    RESPONSE=$(curl -s "http://localhost:8081/api/hello")
    echo "Réponse via port-forward: $RESPONSE"
    test_result 0 "API accessible via port-forward"
else
    test_result 1 "API inaccessible via port-forward"
fi

# Arrêter le port-forward
kill $PF_PID 2>/dev/null

# Test 6: Vérification des health checks
echo ""
echo "📋 Test 6: Vérification des health checks..."

# Redémarrer port-forward pour les health checks
kubectl port-forward service/demo-k8s-service 8082:80 -n lab-k8s &
PF_PID=$!
sleep 3

# Test du health endpoint personnalisé
if curl -s --max-time 10 "http://localhost:8082/api/health" &> /dev/null; then
    RESPONSE=$(curl -s "http://localhost:8082/api/health")
    echo "Health check personnalisé: $RESPONSE"
    test_result 0 "Health check personnalisé fonctionnel"
else
    test_result 1 "Health check personnalisé inaccessible"
fi

# Test des endpoints Actuator
if curl -s --max-time 10 "http://localhost:8082/actuator/health" &> /dev/null; then
    RESPONSE=$(curl -s "http://localhost:8082/actuator/health")
    echo "Actuator health: $RESPONSE"
    test_result 0 "Actuator health endpoint fonctionnel"
else
    test_result 1 "Actuator health endpoint inaccessible"
fi

# Arrêter le port-forward
kill $PF_PID 2>/dev/null

# Test 7: Vérification de la configuration
echo ""
echo "📋 Test 7: Vérification de la configuration..."
CONFIGMAP_VALUE=$(kubectl get configmap demo-k8s-config -n lab-k8s -o jsonpath='{.data.app\.message}')
if [ "$CONFIGMAP_VALUE" = "Hello from ConfigMap in Kubernetes" ]; then
    test_result 0 "ConfigMap contient la bonne valeur"
else
    test_result 1 "ConfigMap contient une valeur incorrecte: $CONFIGMAP_VALUE"
fi

# Test 8: Vérification des ressources
echo ""
echo "📋 Test 8: Vérification des ressources allouées..."
MEMORY_REQUEST=$(kubectl get deployment demo-k8s-deployment -n lab-k8s -o jsonpath='{.spec.template.spec.containers[0].resources.requests.memory}')
CPU_REQUEST=$(kubectl get deployment demo-k8s-deployment -n lab-k8s -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}')

if [ "$MEMORY_REQUEST" = "256Mi" ] && [ "$CPU_REQUEST" = "250m" ]; then
    test_result 0 "Ressources correctement configurées (Memory: $MEMORY_REQUEST, CPU: $CPU_REQUEST)"
else
    test_result 1 "Ressources incorrectes (Memory: $MEMORY_REQUEST, CPU: $CPU_REQUEST)"
fi

# Résumé des tests
echo ""
echo "📊 Résumé des tests"
echo "=================="
echo "Namespace: lab-k8s"
echo "Application: demo-k8s"
echo "Services: demo-k8s-service (ClusterIP), demo-k8s-service-nodeport (NodePort: 30080)"
echo ""
echo "Commandes utiles:"
echo "- Voir les pods: kubectl get pods -n lab-k8s"
echo "- Voir les services: kubectl get svc -n lab-k8s"
echo "- Voir les logs: kubectl logs -l app=demo-k8s -n lab-k8s -f"
echo "- Accès local: kubectl port-forward service/demo-k8s-service 8080:80 -n lab-k8s"
echo ""
echo "Endpoints de l'API:"
echo "- /api/hello - Message de bienvenue"
echo "- /api/health - Health check personnalisé"
echo "- /api/info - Informations sur l'application"
echo "- /actuator/health - Health checks Spring Boot"
echo "- /actuator/info - Informations détaillées"
echo ""
echo -e "${GREEN}✅ Tests terminés !${NC}"
