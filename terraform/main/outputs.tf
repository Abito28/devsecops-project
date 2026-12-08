output "ecs_cluster_name" {
  description = "ECS cluster's name"
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "ECS service's name"
  value       = module.ecs.service_name
}