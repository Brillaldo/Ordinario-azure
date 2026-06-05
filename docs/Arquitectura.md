# Documentación de Arquitectura Cloud - Proyecto Ordinario

## 1. Introducción
Este documento detalla la infraestructura y arquitectura desplegada en Microsoft Azure utilizando Terraform, cumpliendo con los requerimientos del examen ordinario de Nuevas Tecnologías.

## 2. Diagrama de Arquitectura

```mermaid
graph TD
    subgraph "Azure Cloud"
        subgraph "Virtual Network (VNet: 10.0.0.0/16)"
            subgraph "Subred Pública (10.0.1.0/24)"
                FE[Azure App Service<br/>Nginx Frontend]
            end
            
            subgraph "Subred Privada Backend (10.0.4.0/23)"
                BE[Azure Container Apps<br/>Node.js API]
            end
            
            subgraph "Subred Privada Datos (10.0.2.0/24)"
                DB[(Azure MySQL<br/>Flexible Server)]
            end
            
            FE -- "VNet Integration<br/>(Llamadas API)" --> BE
            BE -- "Consultas SQL" --> DB
        end
        
        Internet((Internet)) -- "Puerto 80/443" --> FE
        
        classDef private fill:#f9f,stroke:#333,stroke-width:2px,stroke-dasharray: 5 5;
        class BE,DB private;
    end
```

## 3. Servicios Utilizados y Configuraciones

### 3.1. Capa de Red (Networking)
- **Virtual Network (VNet):** Actúa como el contenedor lógico de la red. Espacio de direcciones `10.0.0.0/16`.
- **Subredes Separadas:**
  - `snet-frontend` (`10.0.1.0/24`): Subred pública. Contiene la integración VNet del App Service para permitir que el tráfico de salida alcance recursos privados.
  - `snet-backend` (`10.0.4.0/23`): Subred privada delegada a `Microsoft.App/environments`. Contiene el backend de forma que no sea accesible desde internet.
  - `snet-database` (`10.0.2.0/24`): Subred privada delegada para inyectar directamente la base de datos MySQL mediante Private DNS Zones.
- **Network Security Group (NSG):** Reglas aplicadas que permiten exclusivamente tráfico a los puertos 80 y 443 desde internet hacia el frontend.

### 3.2. Capa de Presentación (Frontend)
- **Servicio:** Azure App Service (Plan B1 en Linux).
- **Tecnología:** Contenedor Docker basado en `nginx:alpine`.
- **Seguridad:** Expuesto a internet mediante un dominio público de Azure (`.azurewebsites.net`). No contiene credenciales ni conexiones directas a la base de datos.
- **Flujo:** Sirve el archivo `index.html` estático y se comunica con el backend consumiendo un endpoint.

### 3.3. Capa de Aplicación (Backend)
- **Servicio:** Azure Container Apps.
- **Tecnología:** Node.js v18 (con Express y MySQL2).
- **Seguridad:** Desplegado con `internal_load_balancer_enabled = true` y `external_enabled = false`. Esto garantiza que **solo** sea accesible internamente desde los recursos conectados a la VNet (en este caso, el Frontend).
- **Variables de Entorno:** Las credenciales de la base de datos se inyectan a nivel de infraestructura para evitar hardcodeo en el código fuente.

### 3.4. Capa de Datos (Base de Datos)
- **Servicio:** Azure Database for MySQL Flexible Server.
- **Seguridad:** Totalmente privado, sin IP pública. La resolución de su FQDN recae en una `Private DNS Zone` enlazada a la VNet, garantizando que todo el tráfico desde el backend fluye por el backbone de Azure de manera segura.

## 4. Instrucciones de Despliegue

1. Inicializar Terraform:
   ```bash
   cd terraform
   terraform init
   ```
2. Validar plan:
   ```bash
   terraform plan -out=tfplan
   ```
3. Aplicar infraestructura:
   ```bash
   terraform apply tfplan
   ```

*Nota: Para el despliegue del código fuente en los contenedores, se asume que las imágenes de Docker (Frontend y Backend) han sido construidas localmente o mediante CI/CD y subidas a un Container Registry.*
