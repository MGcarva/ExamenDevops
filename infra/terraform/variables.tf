variable "aws_region" {
  description = "Region de AWS donde se despliega todo."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Nombre del cluster EKS."
  type        = string
  default     = "inventario-eks"
}

variable "eks_version" {
  description = "Version de Kubernetes del cluster EKS."
  type        = string
  default     = "1.31"
}

variable "node_instance_type" {
  description = "Tipo de instancia EC2 para el node group."
  type        = string
  default     = "t3.medium"
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

# --- Roles IAM pre-existentes (AWS Academy Learner Lab) -----------------
# El laboratorio NO permite crear roles IAM nuevos por Terraform/CloudFormation.
# Ya existen roles para EKS creados de forma aleatoria por cuenta: se copian
# desde la consola AWS > IAM > Roles, y se referencian aqui por nombre.

variable "eks_cluster_role_name" {
  description = "Nombre (sin ARN) del rol IAM existente para el cluster EKS."
  type        = string
}

variable "eks_node_role_name" {
  description = "Nombre (sin ARN) del rol IAM existente para el node group de EKS."
  type        = string
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}
