# Manifiestos de Kubernetes (EKS)

Orquestados con Kustomize. El pipeline de CI/CD ejecuta, en orden:

```bash
# 1. Actualizar las imagenes con el tag recien publicado en ECR
cd k8s
kustomize edit set image \
  ACCOUNT_ID.dkr.ecr.REGION.amazonaws.com/inventario-backend=$BACKEND_IMAGE \
  ACCOUNT_ID.dkr.ecr.REGION.amazonaws.com/inventario-frontend=$FRONTEND_IMAGE

# 2. Crear/actualizar el Secret de MySQL sin versionarlo en el repo
kubectl create secret generic mysql-secret --namespace inventario \
  --from-literal=MYSQL_ROOT_PASSWORD="$MYSQL_ROOT_PASSWORD" \
  --from-literal=MYSQL_USER=app_user \
  --from-literal=MYSQL_PASSWORD="$MYSQL_PASSWORD" \
  --from-literal=MYSQL_DATABASE=inventario \
  --dry-run=client -o yaml | kubectl apply -f -

# 3. Aplicar el resto de los recursos
kubectl apply -k k8s/

# 4. Esperar a que el rollout termine
kubectl rollout status deployment/backend -n inventario
kubectl rollout status deployment/frontend -n inventario
```

## Recursos incluidos

| Archivo | Recurso | Proposito |
|---|---|---|
| `00-namespace.yaml` | Namespace `inventario` | Aisla el proyecto del resto del clúster |
| `01-mysql-secret.example.yaml` | Secret (plantilla) | Referencia; el real lo crea el pipeline |
| `02-mysql-configmap.yaml` | ConfigMap | Script de inicializacion de la BD |
| `03-mysql-pvc.yaml` | PVC | Persistencia de datos de MySQL |
| `04-mysql-deployment.yaml` | Deployment | Pod de MySQL |
| `05-mysql-service.yaml` | Service (ClusterIP) | DNS interno `db` |
| `06-backend-configmap.yaml` | ConfigMap | Variables de entorno no sensibles del backend |
| `07-backend-deployment.yaml` | Deployment | 2 réplicas del API |
| `08-backend-service.yaml` | Service (ClusterIP) | DNS interno `backend` |
| `09-backend-hpa.yaml` | HPA | Autoescalado 2-6 réplicas por CPU |
| `10-frontend-deployment.yaml` | Deployment | 2 réplicas del frontend |
| `11-frontend-service.yaml` | Service (LoadBalancer/NLB) | Punto de entrada público |
| `12-frontend-hpa.yaml` | HPA | Autoescalado 2-6 réplicas por CPU |

`db` no está expuesto públicamente (ClusterIP) ni `backend` (ClusterIP);
solo `frontend` recibe tráfico externo a través del Load Balancer.
