output "frontend_url" {
  value = "http://frontend-ord-${random_integer.ri.result}.${var.location}.cloudapp.azure.com"
}

output "mysql_fqdn" {
  value = azurerm_mysql_flexible_server.mysql.fqdn
}

output "aks_cluster_name" {
  value = azurerm_kubernetes_cluster.aks.name
}

output "acr_login_server" {
  value = azurerm_container_registry.acr.login_server
}

output "backend_url" {
  value = "http://backend-ord-${random_integer.ri.result}.${var.location}.cloudapp.azure.com:3000/api/data"
}
