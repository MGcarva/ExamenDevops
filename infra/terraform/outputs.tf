output "vpc_id" {
  value = aws_vpc.this.id
}

output "private_subnet_ids" {
  value = [
    aws_subnet.private_a1.id,
    aws_subnet.private_a2.id,
    aws_subnet.private_b1.id,
    aws_subnet.private_b2.id,
  ]
}

output "public_subnet_ids" {
  value = [aws_subnet.public_a.id, aws_subnet.public_b.id]
}

output "cluster_name" {
  value = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  value = aws_eks_cluster.this.endpoint
}

output "ecr_repository_urls" {
  value = { for k, v in aws_ecr_repository.this : k => v.repository_url }
}

output "configure_kubectl" {
  description = "Comando para configurar kubectl contra este cluster"
  value       = "aws eks update-kubeconfig --name ${aws_eks_cluster.this.name} --region ${var.aws_region}"
}
