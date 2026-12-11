variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "eks_version" {
  type        = string
  description = "EKS version with standard support"
}

variable "cluster_name" {
  type    = string
  default = "eks-shopops"
}

variable "admin_cidr" {
  type        = string
  description = "Administrator public IPv4 CIDR"
}

variable "enable_jenkins" {
  type    = bool
  default = false
}

variable "enable_serverless" {
  type    = bool
  default = false
}

variable "key_name" {
  type    = string
  default = "shopops-key"
}

variable "cart_hash_key" {
  type    = string
  default = "id"
}

variable "cart_range_key" {
  type    = string
  default = null
}