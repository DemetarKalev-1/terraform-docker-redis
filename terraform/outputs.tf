output "app_url" {
  value = "http://127.0.0.1:${var.external_port}"
}

output "network_name" {
  value = docker_network.app.name
}

output "volume_name" {
  value = docker_volume.redis_data.name
}
