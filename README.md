# Inventario - EFT ISY1101 (Introducción a Herramientas DevOps)

Sistema CRUD de gestión de inventario (frontend + backend + MySQL) con
CI/CD 100% automatizado en GitHub Actions: build, test, empaquetado en
contenedores, publicación en Amazon ECR y despliegue en Amazon EKS.

## Arquitectura

```mermaid
flowchart LR
    Dev[Desarrollador] -->|git push main| GH[Repositorio GitHub]
    GH --> GA[GitHub Actions]

    subgraph CICD [Pipeline CI/CD]
        direction TB
        T[Job: test] --> B[Job: build-and-push]
        B --> D[Job: deploy]
    end

    GA --> CICD
    B -->|docker push| ECR[(Amazon ECR<br/>inventario-backend / inventario-frontend)]
    D -->|kubectl apply -k| EKS

    subgraph AWS [AWS - VPC 10.0.0.0/16]
        subgraph Public [Subredes públicas]
            NAT[NAT Gateway]
            LB[Load Balancer]
        end
        subgraph Private [Subredes privadas - Nodos EKS]
            subgraph EKS [Cluster EKS - namespace inventario]
                FE[Deployment frontend<br/>nginx :80]
                BE[Deployment backend<br/>node :3000]
                DB[(Deployment MySQL<br/>+ PVC)]
                FE -->|proxy /api| BE
                BE --> DB
            end
        end
        Usuario((Usuario final)) --> LB --> FE
    end

    ECR -.->|pull image| EKS
    EKS -.->|logs y métricas| CW[Amazon CloudWatch<br/>Container Insights]
```

Descripción del flujo:

1. El desarrollador hace `git push` a `main`.
2. GitHub Actions ejecuta el pipeline (`.github/workflows/ci-cd.yml`):
   `test` → `build-and-push` → `deploy`.
3. Las imágenes de frontend y backend se construyen (multi-stage, minimalistas)
   y se publican en **Amazon ECR** etiquetadas con el SHA del commit y `latest`.
4. El job `deploy` actualiza el kubeconfig del clúster **EKS**, fija el tag de
   imagen con Kustomize y aplica los manifiestos (`kubectl apply -k k8s/`).
5. El **frontend** (2 réplicas) queda expuesto vía un Load Balancer en subred
   pública; **backend** (2 réplicas) y **MySQL** permanecen en subredes
   privadas, sin acceso directo desde Internet.
6. Logs (stdout de cada pod) y métricas de CPU/memoria llegan a **CloudWatch
   Container Insights** mediante el addon `amazon-cloudwatch-observability`.

## Estructura del repositorio

```
.
├── backend/            API REST (Node.js + Express + MySQL)
├── frontend/           SPA estatica (HTML/JS + Nginx como reverse proxy)
├── db/                 Script de inicializacion de la base de datos
├── k8s/                Manifiestos de Kubernetes (Kustomize) para EKS
├── infra/terraform/    Infraestructura como codigo (VPC + ECR + EKS)
├── docker-compose.yml  Orquestacion local para desarrollo
└── .github/workflows/  Pipelines de CI/CD e infraestructura
```

## Desarrollo local

Requisitos: Docker y Docker Compose.

```bash
cp .env.example .env
docker compose up --build
```

- Frontend: http://localhost:8080
- API: http://localhost:8080/api/productos (proxied por nginx hacia el backend)

`docker compose down -v` elimina también el volumen de datos de MySQL.

## Pipeline de CI/CD (`.github/workflows/ci-cd.yml`)

| Job | Disparador | Qué hace |
|---|---|---|
| `test` | push y pull request a `main` | Instala dependencias del backend y corre `npm test` |
| `build-and-push` | push a `main` (tras `test`) | Construye imágenes Docker de frontend y backend, las publica en Amazon ECR (`sha-corto` y `latest`) |
| `deploy` | push a `main` (tras `build-and-push`) | Crea/actualiza el Secret de MySQL, fija el tag de imagen con Kustomize y aplica los manifiestos en EKS |

Infraestructura base (VPC/ECR/EKS) se gestiona aparte con **Terraform**
(`infra/terraform/`), normalmente ejecutado una vez desde tu máquina con
`infra/terraform/run-terraform.ps1` (también existe `.github/workflows/infra.yml`
como alternativa manual) — ver [infra/README.md](infra/README.md).

### Secrets requeridos en GitHub (Settings → Secrets and variables → Actions)

| Secret | Descripción |
|---|---|
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` | Credenciales temporales de AWS Academy Learner Lab (el session token vence cada pocas horas y debe renovarse) |
| `AWS_REGION` | Región del clúster (ej. `us-east-1`) |
| `EKS_CLUSTER_NAME` | Nombre del clúster EKS creado por Terraform |
| `EKS_CLUSTER_ROLE_NAME`, `EKS_NODE_ROLE_NAME` | Nombres de los roles IAM pre-existentes del laboratorio (usados solo por `infra.yml`) |
| `MYSQL_ROOT_PASSWORD`, `MYSQL_PASSWORD` | Credenciales de la base de datos, inyectadas como Secret de Kubernetes en el deploy |

Ningún secreto ni contraseña se versiona en el repositorio: se gestionan en
GitHub Secrets y se materializan como `Secret` de Kubernetes en tiempo de
despliegue (`k8s/01-mysql-secret.example.yaml` es solo una plantilla de
referencia).

## Contenedores

- **backend/Dockerfile**: multi-stage (`deps` → `production`), `node:20-alpine`,
  `npm ci --omit=dev`, usuario no-root (`node`), healthcheck HTTP.
- **frontend/Dockerfile**: multi-stage (`build` con `node:20-alpine` +
  `esbuild` para minificar JS/CSS → `production` con `nginx:1.27-alpine`
  sirviendo solo estáticos).
- `.dockerignore` en ambos servicios excluye `node_modules`, tests, `.git` y
  archivos de configuración para mantener el contexto de build pequeño y las
  imágenes libres de código innecesario.

## Kubernetes / EKS

Ver [k8s/README.md](k8s/README.md) para el detalle de cada manifiesto y el
orden de aplicación. Resumen de buenas prácticas aplicadas:

- `db` y `backend` son `Service` tipo `ClusterIP` (sin exposición pública);
  solo `frontend` usa `LoadBalancer`.
- Probes de `readiness`/`liveness` en los tres componentes.
- `HorizontalPodAutoscaler` en frontend y backend (2-6 réplicas, 70% CPU).
- `resources.requests/limits` definidos para evitar que un pod agote el nodo.
- Credenciales de MySQL inyectadas vía `Secret`, nunca como variables planas
  en los manifiestos versionados.

## Observabilidad

- El backend emite logs estructurados en JSON a stdout (método, ruta, status,
  duración), capturados automáticamente por el addon
  `amazon-cloudwatch-observability` (CloudWatch Container Insights).
- Endpoints `/health` (liveness) y `/ready` (readiness, valida conexión a la
  base de datos) permiten verificar el estado del backend.
- El clúster EKS tiene habilitado logging de control plane (`api`, `audit`,
  `authenticator`, `controllerManager`, `scheduler`).
- El pipeline de GitHub Actions deja como evidencia, en cada ejecución, el
  resultado de los tests, el push a ECR y el `kubectl rollout status` /
  endpoint público final.

## Seguridad básica

- Imágenes base `alpine` (mínima superficie de ataque) y escaneo automático
  de vulnerabilidades al hacer push a ECR (`ScanOnPush: true`).
- Contenedor del backend corre como usuario no-root.
- Solo el puerto 80 (frontend) queda expuesto a Internet; backend (3000) y
  MySQL (3306) son solo accesibles dentro del clúster.
- Secretos gestionados con GitHub Secrets + Kubernetes Secrets, nunca
  commiteados.
- Subredes privadas + NAT Gateway para los nodos de EKS y la base de datos.

## Informe técnico

El informe en Word que fundamenta cada decisión técnica (integración,
contenedores, CI/CD, infraestructura, secretos, observabilidad, seguridad y
orquestación) se entrega por separado a través del AVA, según lo pedido en
la pauta de la EFT.
