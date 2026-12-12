# International Fast Pay: Helm, ArgoCD y GitOps

![CI/CD](https://github.com/Rmoreno41/ifp-helm-argocd/actions/workflows/cicd.yml/badge.svg)

Despliegue del microservicio **International Fast Pay** en Kubernetes con un chart de Helm, ArgoCD y un pipeline de GitHub Actions. Cada commit en `main` que cambia la aplicación termina desplegado en el entorno de desarrollo sin que nadie ejecute `kubectl` ni `helm`; producción se actualiza con un pull request.



## Flujo GitOps

```mermaid
flowchart LR
    A[Commit en main] --> B[GitHub Actions: pruebas]
    B --> C[Imagen con tag = SHA corto]
    C --> D[Docker Hub]
    C --> E[Commit del bot: tag nuevo en values-dev.yaml]
    E --> F[ArgoCD detecta el cambio en Git]
    F --> G[Sincroniza ifp-dev]
    H[Pull request: tag en values-prod.yaml] --> I[Merge a main]
    I --> F2[ArgoCD sincroniza ifp-prod]
```

La idea central: **el pipeline nunca toca el clúster**. Solo cambia Git. ArgoCD compara lo que dice el repositorio (estado deseado) con lo que corre en Kubernetes y corrige cualquier diferencia. Así, Git es la única fuente de verdad y cada despliegue queda registrado como un commit.

| Pieza | Responsabilidad |
|---|---|
| Docker | Empaqueta la API en una imagen de dos etapas, sin privilegios |
| Helm | Describe el despliegue una vez, con valores por defecto y overrides por entorno |
| GitHub Actions | Prueba, construye y publica la imagen, y escribe el tag nuevo en Git |
| ArgoCD | Mantiene cada entorno igual a lo que dice Git (sincronización y autocorrección) |
| Kubernetes | Ejecuta los pods, el Service y la configuración |

## Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `src/` | API en Quarkus (Java 21) y su prueba |
| `pom.xml`, `mvnw`, `.mvn/` | Dependencias y Maven Wrapper (versión fija de Maven) |
| `Dockerfile` | Imagen de la aplicación |
| `helm/international-fast-pay/` | Chart de Helm: plantillas, valores por defecto y overrides |
| `argocd/` | Aplicaciones de ArgoCD para dev y prod |
| `.github/workflows/cicd.yml` | Pipeline CI/CD |
| `docs/capturas/` | Evidencias |

## El microservicio

`GET /estado` responde, por ejemplo:

```
International Fast Pay activo - entorno: dev - version: 5206c94
```

El entorno y la versión vienen de las variables `APP_ENTORNO` y `APP_VERSION`, que define el chart. Así se comprueba desde afuera qué entorno y qué imagen están desplegados. El mismo endpoint lo usan las sondas de Kubernetes.

El `Dockerfile` tiene dos etapas: la primera compila con Maven y el JDK completo; la segunda solo lleva el JRE y la aplicación compilada, y corre con un usuario sin privilegios (`USER 1001`).

## Chart de Helm

| Archivo | Contenido |
|---|---|
| `Chart.yaml` | Nombre y versiones del chart y de la aplicación |
| `values.yaml` | Valores por defecto |
| `values-dev.yaml`, `values-prod.yaml` | Overrides: solo lo que cambia en cada entorno |
| `templates/_helpers.tpl` | Nombre y etiquetas reutilizables |
| `templates/configmap.yaml` | `APP_ENTORNO`, la configuración que cambia por entorno |
| `templates/deployment.yaml` | Deployment con recursos, sondas y `APP_VERSION` |
| `templates/service.yaml` | Service NodePort |
| `templates/NOTES.txt` | Mensaje con la URL de prueba al instalar |

### Valores por defecto contra overrides

| Valor | Por defecto (`values.yaml`) | dev | prod |
|---|---|---|---|
| `entorno` | `local` | `dev` | `prod` |
| `replicaCount` | 2 | **1** | 2 |
| CPU (request / limit) | 100m / 500m | **50m / 300m** | **200m / 1** |
| Memoria (request / limit) | 128Mi / 256Mi | **96Mi / 192Mi** | **192Mi / 384Mi** |
| `service.nodePort` | asignado por Kubernetes | **30180** | **30280** |
| `image.tag` | `base` | lo escribe el pipeline | se promueve por PR |

Helm combina los archivos: primero `values.yaml` y encima el archivo del entorno. Los overrides solo contienen lo que cambia.



El Deployment lleva una anotación `checksum/config` con el hash del ConfigMap. Si cambia la configuración, cambia el hash y Kubernetes recrea los pods: las variables de entorno solo se leen al arrancar el contenedor.

## ArgoCD

Hay una aplicación por entorno, definida como código en `argocd/`:

| Campo | Valor |
|---|---|
| Fuente | Este repositorio, rama `main`, ruta `helm/international-fast-pay` |
| Valores | `values-dev.yaml` o `values-prod.yaml` |
| Destino | Namespace `ifp-dev` o `ifp-prod` (se crea si no existe) |
| `automated` | Sincroniza sola cuando cambia Git |
| `prune` | Borra del clúster lo que se quite del repositorio |
| `selfHeal` | Revierte los cambios manuales |

**Prueba de autocorrección:** al ejecutar `kubectl scale deployment international-fast-pay -n ifp-prod --replicas=5`, Kubernetes empezó a crear 3 pods, y ArgoCD los terminó en menos de 2 segundos porque `values-prod.yaml` dice 2 réplicas.

## Pipeline CI/CD

Archivo: [`.github/workflows/cicd.yml`](.github/workflows/cicd.yml).

| Evento | Pasos |
|---|---|
| Pull request a `main` | Compilar y ejecutar pruebas |
| Push a `main` con cambios en `src/`, `pom.xml`, `Dockerfile` o el workflow | Pruebas → tag = SHA corto del commit → construir y publicar la imagen → actualizar `image.tag` en `values-dev.yaml` → commit del bot |

- **Tags inmutables:** cada imagen se publica con el SHA del commit, nunca con `latest`. Cualquier versión desplegada se puede rastrear hasta su commit.
- **Sin bucles:** el pipeline solo se dispara con cambios de la aplicación. El commit del bot toca `helm/`, así que no lo vuelve a disparar; además lleva `[skip ci]`.
- **Secretos:** `DOCKERHUB_USERNAME` y `DOCKERHUB_TOKEN`, guardados en GitHub Secrets. Ninguno está en el código.

## Promoción a producción

Dev se actualiza solo. Producción, con un pull request que cambia una línea:

```powershell
git checkout -b promover-prod-<tag>
# editar helm/international-fast-pay/values-prod.yaml → image.tag: "<tag>"
git commit -am "prod: promover imagen <tag>"
git push -u origin promover-prod-<tag>
```

Al fusionar el PR, ArgoCD sincroniza `ifp-prod`. La promoción queda revisada, aprobada y registrada en el historial de Git, y para volver atrás basta revertir ese commit.

## Montar el entorno

Requisitos: Docker Desktop con Kubernetes activado, `kubectl` y Helm.

```powershell
# 1. Instalar ArgoCD
kubectl create namespace argocd
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 2. Crear las aplicaciones de dev y prod
kubectl apply -f argocd/

# 3. Abrir la interfaz de ArgoCD en https://localhost:8443 (usuario admin)
kubectl port-forward svc/argocd-server -n argocd 8443:443
$p = kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}"
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($p))
```

Probar los dos entornos:

```powershell
curl.exe http://localhost:30180/estado   # dev
curl.exe http://localhost:30280/estado   # prod
```

Para validar el chart sin desplegar:

```powershell
helm lint helm/international-fast-pay -f helm/international-fast-pay/values-dev.yaml
helm template ifp-dev helm/international-fast-pay -f helm/international-fast-pay/values-dev.yaml
```

Para ejecutar la app en local: `.\mvnw.cmd quarkus:dev` y abrir http://localhost:8080/estado.

## Evidencias

**ArgoCD con los dos entornos sincronizados y sanos**

![ArgoCD con dev y prod](docs/capturas/01-argocd-aplicaciones-synced-healthy.png)

**Primer pipeline en verde**

![Pipeline en GitHub Actions](docs/capturas/02-actions-pipeline-ok.png)

**ArgoCD desplegando en dev el commit del bot**: el ReplicaSet nuevo (`rev:2`) reemplaza al de la imagen `base` (`rev:1`)

![ArgoCD sincronizando dev](docs/capturas/03-argocd-dev-desplegado-por-el-bot.png)

**Dev respondiendo con la versión del commit**

![Dev con la versión nueva](docs/capturas/04-curl-dev-version-nueva.png)

## Decisiones de diseño

| Decisión | Por qué |
|---|---|
| GitOps con ArgoCD en lugar de `kubectl apply` desde el pipeline | El pipeline no necesita credenciales del clúster, los cambios manuales se revierten solos y cada despliegue es un commit.  |
| Un namespace por entorno | Aísla dev y prod en el mismo clúster y permite usar los mismos nombres de recursos |
| Dev automático y prod por PR | Dev recibe cada cambio para probarlo; prod solo lo que alguien revisó y aprobó |
| Tag = SHA del commit | Imágenes inmutables y rastreables; `latest` no dice qué código corre |
| Overrides mínimos | Cada archivo de entorno muestra solo lo que lo hace distinto |


