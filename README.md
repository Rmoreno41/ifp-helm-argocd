# International Fast Pay: Helm, ArgoCD y GitOps

Despliegue del microservicio International Fast Pay en Kubernetes con un chart de Helm, ArgoCD y un pipeline de CI/CD que despliega al detectar un commit.

> **Origen del microservicio:** este trabajo parte de la API desarrollada en la materia Fundamentos de DevOps ([international-fast-pay](https://github.com/Rmoreno41/international-fast-pay)). Aquí se agregan el chart de Helm con valores por entorno, ArgoCD y el flujo GitOps.

## Ejecutar la app en local

El repositorio incluye Maven Wrapper, así que no hace falta tener Maven instalado:

```powershell
.\mvnw.cmd quarkus:dev
```

Luego abrir http://localhost:8080/estado. La respuesta es `International Fast Pay activo - entorno: local - version: desarrollo`.

*Documentación en construcción: se completa con el chart, ArgoCD y el pipeline.*
