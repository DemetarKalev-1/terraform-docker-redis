variable "project_name" {
  description = "Prefix for the network and volume names"
  type        = string
  default     = "tfdemo"
}

variable "external_port" {
  description = "Host port for the Flask app (bound to 127.0.0.1 only)"
  type        = number
  default     = 8080
}
