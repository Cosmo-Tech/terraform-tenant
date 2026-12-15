variable "namespace" {
  type = string
}

variable "chart_repository" {
  type = string
}

variable "chart_name" {
  type = string
}

variable "chart_tag" {
  type = string
}

variable "chart_release" {
  type = string
}

variable "registry" {
  type = string
}

variable "registry_auth_secret" {
  type = string
}

variable "cosmotech_babylon_api_image_name" {
  type = string
}

variable "cosmotech_babylon_api_image_tag" {
  type = string
}

variable "allowed_git_hosts" {
  type = string
}

variable "worker_secret_name" {
  type = string
}
