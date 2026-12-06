# User-defined network: containers reach each other by container name
resource "docker_network" "app" {
  name   = "${var.project_name}-net"
  driver = "bridge"
}

# Named volume that keeps the Redis data when the container is removed
resource "docker_volume" "redis_data" {
  name = "${var.project_name}-redis-data"
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

# The Flask image is built by Terraform from ../app and rebuilt when the source changes
resource "docker_image" "app" {
  name = "${var.project_name}-flask:latest"

  build {
    context = "${path.module}/../app"
    tag     = ["${var.project_name}-flask:latest"]
  }

  triggers = {
    source_hash = sha1(join("", [for f in sort(fileset("${path.module}/../app", "*")) : filesha1("${path.module}/../app/${f}")]))
  }
}

# Container 1: Redis with append-only persistence. Not published to the host.
resource "docker_container" "redis" {
  name    = "redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"
  command = ["redis-server", "--appendonly", "yes"]

  networks_advanced {
    name = docker_network.app.name
  }

  volumes {
    volume_name    = docker_volume.redis_data.name
    container_path = "/data"
  }

  healthcheck {
    test     = ["CMD", "redis-cli", "ping"]
    interval = "5s"
    timeout  = "3s"
    retries  = 5
  }
}

# Container 2: Flask app. Finds Redis by the hostname "redis".
# Published on 127.0.0.1 only, so it is not reachable from other machines.
resource "docker_container" "app" {
  name    = "flask-app"
  image   = docker_image.app.image_id
  restart = "unless-stopped"

  env = [
    "REDIS_HOST=${docker_container.redis.name}",
    "REDIS_PORT=6379",
  ]

  ports {
    internal = 5000
    external = var.external_port
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name = docker_network.app.name
  }

  depends_on = [docker_container.redis]
}
