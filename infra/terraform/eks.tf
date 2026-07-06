# Roles IAM pre-existentes del laboratorio (no se crean por Terraform).
data "aws_iam_role" "eks_cluster" {
  name = var.eks_cluster_role_name
}

data "aws_iam_role" "eks_node" {
  name = var.eks_node_role_name
}

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = data.aws_iam_role.eks_cluster.arn
  version  = var.eks_version

  vpc_config {
    endpoint_private_access = true
    endpoint_public_access  = true
    subnet_ids = [
      aws_subnet.public_a.id,
      aws_subnet.public_b.id,
      aws_subnet.private_a1.id,
      aws_subnet.private_a2.id,
      aws_subnet.private_b1.id,
      aws_subnet.private_b2.id,
    ]
  }

  enabled_cluster_log_types = [
    "api", "audit", "authenticator", "controllerManager", "scheduler"
  ]
}

resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "inventario-nodegroup"
  node_role_arn   = data.aws_iam_role.eks_node.arn

  subnet_ids = [
    aws_subnet.private_a1.id,
    aws_subnet.private_a2.id,
    aws_subnet.private_b1.id,
    aws_subnet.private_b2.id,
  ]

  capacity_type  = "ON_DEMAND"
  instance_types = [var.node_instance_type]
  ami_type       = "AL2023_x86_64_STANDARD"
  disk_size      = 20

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    environment = "production"
  }

  # Los roles/permisos IAM ya existen; evita que Terraform intente recrear
  # policy attachments que el laboratorio no permite modificar.
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}

locals {
  eks_addons = [
    "vpc-cni",
    "coredns",
    "kube-proxy",
    "eks-pod-identity-agent",
    "amazon-cloudwatch-observability",
  ]
}

resource "aws_eks_addon" "this" {
  for_each     = toset(local.eks_addons)
  cluster_name = aws_eks_cluster.this.name
  addon_name   = each.value
  depends_on   = [aws_eks_node_group.this]
}
