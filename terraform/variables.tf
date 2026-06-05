variable "resource_group_name" {
  description = "Nombre del Resource Group"
  type        = string
  default     = "rg-ordinario-aks"
}

variable "location" {
  description = "Región de Azure"
  type        = string
  default     = "Central US"
}

variable "mysql_admin_user" {
  description = "Usuario administrador de MySQL"
  type        = string
  default     = "adminuser"
}

variable "mysql_admin_password" {
  description = "Contraseña del administrador de MySQL"
  type        = string
  sensitive   = true
  default     = "P@ssw0rdOrdinario2024!" 
}
