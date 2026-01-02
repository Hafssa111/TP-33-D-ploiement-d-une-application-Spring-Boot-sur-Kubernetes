#!/bin/bash

# Script de nettoyage pour l'application demo-k8s sur Kubernetes

echo "🧹 Nettoyage de l'application demo-k8s de Kubernetes..."

# Vérifier si kubectl est disponible
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl n'est pas installé ou n'est pas dans le PATH"
    exit 1
fi

# Supprimer les ressources dans l'ordre inverse
echo "🗑️  Suppression des Services..."
kubectl delete -f k8s/service.yaml --ignore-not-found=true

echo "🗑️  Suppression du Deployment..."
kubectl delete -f k8s/deployment.yaml --ignore-not-found=true

echo "🗑️  Suppression de la ConfigMap..."
kubectl delete -f k8s/configmap.yaml --ignore-not-found=true

# Supprimer le namespace si on utilise un namespace dédié
echo "🗑️  Suppression du namespace lab-k8s..."
kubectl delete namespace lab-k8s --ignore-not-found=true

# Vérifier si tout est bien supprimé
echo "🔍 Vérification des ressources restantes..."
kubectl get pods -l app=demo-k8s --all-namespaces 2>/dev/null || echo "✅ Aucun pod trouvé"
kubectl get services -l app=demo-k8s --all-namespaces 2>/dev/null || echo "✅ Aucun service trouvé"
kubectl get configmaps -l app=demo-k8s --all-namespaces 2>/dev/null || echo "✅ Aucune ConfigMap trouvée"

echo ""
echo "✅ Nettoyage terminé !"
echo ""
echo "Pour arrêter Minikube (si vous l'utilisez):"
echo "minikube stop"
echo ""
echo "Pour supprimer complètement Minikube:"
echo "minikube delete"
