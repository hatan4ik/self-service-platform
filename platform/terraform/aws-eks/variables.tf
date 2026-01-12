variable "region" {
  type        = string
  description = "AWS region"
  default     = "us-east-1"
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name"
  default     = "ssp-eks"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.40.0.0/16"
}

variable "public_subnets" {
  type        = list(string)
  default     = ["10.40.0.0/20", "10.40.16.0/20"]
}

variable "private_subnets" {
  type        = list(string)
  default     = ["10.40.32.0/20", "10.40.48.0/20"]
}
