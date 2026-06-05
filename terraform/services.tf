# ---- REGISTRO DE CONTENEDORES (ACR) ----
resource "azurerm_container_registry" "acr" {
  name                = "acrordinario${random_integer.ri.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Basic"
  admin_enabled       = true
}

# Permiso para que AKS pueda descargar imágenes del ACR
resource "azurerm_role_assignment" "aks_acr_pull" {
  principal_id                     = azurerm_kubernetes_cluster.aks.identity[0].principal_id
  role_definition_name             = "AcrPull"
  scope                            = azurerm_container_registry.acr.id
  skip_service_principal_aad_check = true
}

# ---- CLUSTER AKS ----
resource "azurerm_kubernetes_cluster" "aks" {
  name                = "aks-ordinario-${random_integer.ri.result}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_prefix          = "aks-ordinario"
  sku_tier            = "Free"

  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  default_node_pool {
    name           = "system"
    node_count     = 1
    vm_size        = "Standard_D2s_v3"
    vnet_subnet_id = azurerm_subnet.aks_subnet.id
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "azure"
    service_cidr   = "172.16.0.0/16"
    dns_service_ip = "172.16.0.10"
  }
}

# ---- PROVIDER KUBERNETES ----
provider "kubernetes" {
  host                   = azurerm_kubernetes_cluster.aks.kube_config.0.host
  client_certificate     = base64decode(azurerm_kubernetes_cluster.aks.kube_config.0.client_certificate)
  client_key             = base64decode(azurerm_kubernetes_cluster.aks.kube_config.0.client_key)
  cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.aks.kube_config.0.cluster_ca_certificate)
}

# ---- BASE DE DATOS (MySQL Managed) ----
resource "azurerm_private_dns_zone" "dns_mysql" {
  name                = "privatelink.mysql.database.azure.com"
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_link" {
  name                  = "mysql-vnet-link"
  private_dns_zone_name = azurerm_private_dns_zone.dns_mysql.name
  virtual_network_id    = azurerm_virtual_network.vnet.id
  resource_group_name   = azurerm_resource_group.rg.name
}

resource "azurerm_mysql_flexible_server" "mysql" {
  name                   = "mysql-aks-${random_integer.ri.result}"
  resource_group_name    = azurerm_resource_group.rg.name
  location               = azurerm_resource_group.rg.location
  administrator_login    = var.mysql_admin_user
  administrator_password = var.mysql_admin_password
  sku_name               = "B_Standard_B1s"
  delegated_subnet_id    = azurerm_subnet.db_subnet.id
  private_dns_zone_id    = azurerm_private_dns_zone.dns_mysql.id
  depends_on             = [azurerm_private_dns_zone_virtual_network_link.dns_link]

  lifecycle {
    ignore_changes = [zone]
  }
}

resource "azurerm_mysql_flexible_database" "db" {
  name                = "ordinariodb"
  resource_group_name = azurerm_resource_group.rg.name
  server_name         = azurerm_mysql_flexible_server.mysql.name
  charset             = "utf8"
  collation           = "utf8_general_ci"
}

# ---- DEPLOYMENT FRONTEND ----
resource "kubernetes_deployment_v1" "frontend" {
  wait_for_rollout = false
  metadata {
    name = "nginx-frontend"
    labels = { app = "frontend" }
  }
  spec {
    replicas = 1
    selector { match_labels = { app = "frontend" } }
    template {
      metadata { labels = { app = "frontend" } }
      spec {
        container {
          image = "${azurerm_container_registry.acr.login_server}/frontend:v2"
          name  = "frontend"
          image_pull_policy = "Always"
          port { container_port = 80 }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "frontend_service" {
  metadata {
    name = "nginx-service"
    annotations = {
      "service.beta.kubernetes.io/azure-dns-label-name" = "frontend-ord-${random_integer.ri.result}"
    }
  }
  spec {
    selector = { app = "frontend" }
    port {
      port        = 80
      target_port = 80
    }
    type = "LoadBalancer"
  }
}

# ---- DEPLOYMENT BACKEND ----
resource "kubernetes_deployment_v1" "backend" {
  wait_for_rollout = false
  metadata {
    name = "node-backend"
    labels = { app = "backend" }
  }
  spec {
    replicas = 1
    selector { match_labels = { app = "backend" } }
    template {
      metadata { labels = { app = "backend" } }
      spec {
        container {
          image = "${azurerm_container_registry.acr.login_server}/backend:latest"
          name  = "backend"
          port { container_port = 3000 }
          env {
            name  = "DB_HOST"
            value = azurerm_mysql_flexible_server.mysql.fqdn
          }
          env {
            name  = "DB_USER"
            value = var.mysql_admin_user
          }
          env {
            name  = "DB_PASSWORD"
            value = var.mysql_admin_password
          }
          env {
            name  = "DB_NAME"
            value = azurerm_mysql_flexible_database.db.name
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "backend_service" {
  metadata { 
    name = "backend-service"
    annotations = {
      "service.beta.kubernetes.io/azure-dns-label-name" = "backend-ord-${random_integer.ri.result}"
    }
  }
  spec {
    selector = { app = "backend" }
    port {
      port        = 3000
      target_port = 3000
    }
    type = "LoadBalancer"
  }
}
