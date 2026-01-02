#!/bin/bash

# Script de déploiement pour l'application Spring Boot sur Kubernetes

echo "🚀 Déploiement de l'application demo-k8s sur Kubernetes..."

# Vérifier si kubectl est disponible
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl n'est pas installé ou n'est pas dans le PATH"
    exit 1
fi

# Vérifier si le cluster Kubernetes est accessible
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Impossible de se connecter au cluster Kubernetes"
    exit 1
fi

echo "✅ Cluster Kubernetes accessible"

# Créer le namespace lab-k8s
echo "📋 Création du namespace lab-k8s..."
kubectl create namespace lab-k8s --dry-run=client -o yaml | kubectl apply -f -

# Appliquer la configuration dans l'ordre
echo "📋 Application de la ConfigMap..."
kubectl apply -f k8s/configmap.yaml

echo "📋 Application du Deployment..."
kubectl apply -f k8s/deployment.yaml

echo "📋 Application des Services..."
kubectl apply -f k8s/service.yaml

echo "⏳ Attente du déploiement..."
kubectl rollout status deployment/demo-k8s-deployment -n lab-k8s --timeout=120s

echo "📊 État des pods..."
kubectl get pods -l app=demo-k8s -n lab-k8s

echo "🌐 État des services..."
kubectl get services -l app=demo-k8s -n lab-k8s

echo "🔍 Vérification des endpoints..."
kubectl get endpoints -l app=demo-k8s -n lab-k8s

echo ""
echo "✅ Déploiement terminé !"
echo ""
echo "Pour accéder à l'application :"
echo "1. Via NodePort: curl http://<node-ip>:30080/api/hello"
echo "2. Via Port Forward: kubectl port-forward service/demo-k8s-service 8080:80"
echo "3. Via ClusterIP (depuis le cluster): http://demo-k8s-service/api/hello"
echo ""
echo "Pour vérifier les logs:"
echo "kubectl logs - deployment/demo-k8s-deployment -n lab-k8s -f"
echo ""
echo "Pour scaler l'application:"
echo "kubectl scale deployment demo-k8s-deployment --replicas=<nombre> -n lab-k8s"
