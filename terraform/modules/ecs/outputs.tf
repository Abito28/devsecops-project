output "cluster_name" {
  description = "ECS cluster's name"
  value       = aws_ecs_cluster.devsecops_dev_ecs_cluster.name
}

output "service_name" {
  description = "ECS service's name"
  value       = aws_ecs_service.devsecops_dev_ecs_service.name
}