# TP 33 - Déploiement d'une application Spring Boot sur Kubernetes

Ce projet démontre le déploiement d'une application Spring Boot sur Kubernetes avec des health checks, des probes, configuration externalisée avec ConfigMap et monitoring complet.

## 🎯 Objectifs Pédagogiques

À la fin de ce TP, l'étudiant est capable de :
- ✅ Conteneuriser une application Spring Boot avec Docker
- ✅ Créer les manifests Kubernetes de base : Deployment et Service
- ✅ Déployer l'application sur un cluster Kubernetes local (Minikube)
- ✅ Exposer l'API Spring Boot vers l'extérieur du cluster
- ✅ Vérifier le fonctionnement et observer les pods
- ✅ Utiliser les ConfigMaps pour externaliser la configuration
- ✅ Mettre en place des probes de health checks (liveness, readiness, startup)

## 📋 Prérequis

- Java 17+
- Maven 3.6+
- Docker
- Kubernetes (minikube, k3s, ou cluster K8s)
- kubectl configuré

## 🏗️ Architecture du Projet

```
├── src/
│   └── main/
│       ├── java/com/example/demok8s/
│       │   ├── DemoK8sApplication.java    # Classe principale
│       │   └── api/
│       │       └── HelloController.java   # API REST avec ConfigMap
│       └── resources/
│           └── application.properties     # Configuration Spring Boot
├── k8s/
│   ├── deployment.yaml    # Déploiement Kubernetes avec namespace lab-k8s
│   ├── service.yaml        # Services Kubernetes (ClusterIP + NodePort)
│   └── configmap.yaml     # Configuration externalisée
├── scripts/
│   ├── deploy.sh           # Script de déploiement automatique
│   ├── test.sh             # Script de test complet
│   └── cleanup.sh          # Script de nettoyage
├── Dockerfile             # Configuration Docker multi-stage
├── pom.xml               # Configuration Maven
└── README.md            # Ce fichier
```

## 🚀 Démarrage Rapide

### Option 1: Déploiement Automatique (Recommandé)

```bash
# Déployer toute l'application
./deploy.sh

# Tester l'application
./test.sh

# Nettoyer après utilisation
./cleanup.sh
```

### Option 2: Déploiement Manuel

#### 1. Build et Test Local

```bash
# Compiler le projet
mvn clean package -DskipTests

# Lancer l'application localement
java -jar target/demo-k8s-0.0.1-SNAPSHOT.jar
```

L'application sera disponible sur `http://localhost:8080`

#### 2. Build Docker Image

```bash
# Construire l'image Docker
docker build -t demo-k8s:latest .

# Tester localement
docker run -p 8080:8080 demo-k8s:latest
```

#### 3. Préparation de Minikube

```bash
# Démarrer Minikube
minikube start

# Utiliser l'environnement Docker de Minikube
eval $(minikube docker-env)

# Construire l'image dans l'environnement Minikube
docker build -t demo-k8s:latest .
```

#### 4. Déploiement sur Kubernetes

```bash
# Créer le namespace
kubectl create namespace lab-k8s

# Appliquer la configuration dans l'ordre
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml

# Vérifier le déploiement
kubectl get pods -l app=demo-k8s -n lab-k8s
kubectl get services -l app=demo-k8s -n lab-k8s
```

## 🌐 Endpoints de l'API

### Endpoints de l'application
- `GET /api/hello` - Message de bienvenue (utilise la ConfigMap)
- `GET /api/health` - Health check personnalisé
- `GET /api/info` - Informations sur l'application

### Endpoints Spring Boot Actuator
- `GET /actuator/health` - Health checks Spring Boot Actuator
- `GET /actuator/health/liveness` - Liveness probe
- `GET /actuator/health/readiness` - Readiness probe
- `GET /actuator/info` - Informations détaillées

## 🔧 Configuration Kubernetes

### Namespace
- **Nom**: `lab-k8s`
- **Isolation**: Toutes les ressources sont déployées dans ce namespace

### Deployment
- **Replicas**: 3
- **Image**: `demo-k8s:latest`
- **Resources**: 
  - Request: 256Mi memory, 250m CPU
  - Limit: 512Mi memory, 500m CPU
- **Probes**:
  - **Liveness**: `/actuator/health/liveness` (délai 60s, période 10s)
  - **Readiness**: `/actuator/health/readiness` (délai 30s, période 5s)
  - **Startup**: `/actuator/health` (délai 10s, période 10s)
- **Variables d'environnement**:
  - `SPRING_PROFILES_ACTIVE=k8s`
  - `APP_MESSAGE` (depuis ConfigMap)

### Services
- **demo-k8s-service** (ClusterIP): Service interne (port 80 → 8080)
- **demo-k8s-service-nodeport** (NodePort): Accès externe (port 30080 → 8080)

### ConfigMap
- **Nom**: `demo-k8s-config`
- **Données**:
  - `app.message`: "Hello from ConfigMap in Kubernetes"
  - `application-k8s.properties`: Configuration spécifique pour Kubernetes

## 📊 Accès à l'Application

### 1. Via NodePort (Minikube)
```bash
# Récupérer l'IP du node Minikube
minikube ip

# Accéder à l'API
curl http://<node-ip>:30080/api/hello
```

### 2. Via Port Forward
```bash
# Démarrer le port forwarding
kubectl port-forward service/demo-k8s-service 8080:80 -n lab-k8s

# Accéder localement
curl http://localhost:8080/api/hello
```

### 3. Via ClusterIP (depuis le cluster)
```bash
# Lancer un pod temporaire
kubectl run curl-pod -n lab-k8s --image=alpine/curl -it -- sh

# Dans le pod, tester l'API
curl http://demo-k8s-service/api/hello
```

## 🧪 Tests Automatisés

Le script `test.sh` effectue les vérifications suivantes :

1. ✅ Vérification du namespace `lab-k8s`
2. ✅ Vérification de toutes les ressources Kubernetes
3. ✅ Vérification de l'état des pods
4. ✅ Vérification des endpoints
5. ✅ Tests de l'API (NodePort et port-forward)
6. ✅ Vérification des health checks
7. ✅ Vérification de la configuration ConfigMap
8. ✅ Vérification des ressources allouées

```bash
# Lancer tous les tests
./test.sh
```

## 🛠️ Commandes Utiles

### Surveillance
```bash
# Vérifier l'état des pods
kubectl get pods -l app=demo-k8s -n lab-k8s

# Vérifier les services
kubectl get svc -l app=demo-k8s -n lab-k8s

# Voir les logs en temps réel
kubectl logs -l app=demo-k8s -n lab-k8s -f

# Décrire un pod
kubectl describe pod <pod-name> -n lab-k8s

# Vérifier les endpoints
kubectl get endpoints -l app=demo-k8s -n lab-k8s
```

### Gestion du déploiement
```bash
# Scaler l'application
kubectl scale deployment demo-k8s-deployment --replicas=5 -n lab-k8s

# Mettre à jour l'image
kubectl set image deployment/demo-k8s-deployment demo-k8s=demo-k8s:v2 -n lab-k8s

# Vérifier le statut du rollout
kubectl rollout status deployment/demo-k8s-deployment -n lab-k8s

# Revenir à la version précédente
kubectl rollout undo deployment/demo-k8s-deployment -n lab-k8s
```

### Debug
```bash
# Accéder à un pod
kubectl exec -it <pod-name> -n lab-k8s -- sh

# Port forwarding pour debug
kubectl port-forward <pod-name> 8080:8080 -n lab-k8s

# Voir les événements
kubectl get events -n lab-k8s --sort-by=.metadata.creationTimestamp
```

## 🔍 Dépannage

### Problèmes courants

1. **Pod en CrashLoopBackOff**
   ```bash
   kubectl describe pod <pod-name> -n lab-k8s
   kubectl logs <pod-name> -n lab-k8s
   ```

2. **Service inaccessible**
   ```bash
   kubectl get endpoints -n lab-k8s
   kubectl describe service demo-k8s-service -n lab-k8s
   ```

3. **Probes failing**
   ```bash
   kubectl describe pod <pod-name> -n lab-k8s | grep -A 10 "Liveness\|Readiness\|Startup"
   ```

4. **ConfigMap non trouvée**
   ```bash
   kubectl get configmap demo-k8s-config -n lab-k8s
   kubectl describe configmap demo-k8s-config -n lab-k8s
   ```

## 🧹 Nettoyage

### Nettoyage automatique
```bash
./cleanup.sh
```

### Nettoyage manuel
```bash
# Supprimer les ressources dans l'ordre inverse
kubectl delete -f k8s/service.yaml
kubectl delete -f k8s/deployment.yaml
kubectl delete -f k8s/configmap.yaml
kubectl delete namespace lab-k8s

# Arrêter Minikube (optionnel)
minikube stop
```

## 📝 Concepts Appris

### Docker
- Multi-stage builds
- Image optimisation
- Sécurité (user non-root)

### Kubernetes
- Namespaces pour l'isolation
- Deployments avec replicas
- Services (ClusterIP, NodePort)
- ConfigMaps pour la configuration
- Health probes (liveness, readiness, startup)
- Resource management (requests/limits)

### Spring Boot
- Spring Boot Actuator
- Configuration externalisée
- Health checks personnalisés
- Profiles spécifiques à l'environnement

## 🚀 Extensions Possibles

- Ajouter une base de données (PostgreSQL)
- Utiliser Secrets pour les données sensibles
- Configurer Ingress avec TLS
- Mettre en place Horizontal Pod Autoscaler (HPA)
- Ajouter monitoring (Prometheus + Grafana)
- Créer un pipeline CI/CD (GitHub Actions, GitLab CI)
- Ajouter un deuxième microservice
- Implémenter la communication inter-services

## 📚 Ressources

- [Spring Boot Documentation](https://spring.io/projects/spring-boot)
- [Spring Boot Actuator](https://spring.io/guides/gs/actuator-service/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
