variable "region" {}

variable "instance_type" {}

variable "aws_az" {}

variable "subnet_id" {}

variable "instance_tag" {}

variable "sec_grp_name" {}

variable "key_name" {}

variable "bucket_tag" {}

variable "vpc_id" {}

variable "ingress_rule" {
  description = "Non-SSH TCP ports to expose publicly"
  type        = list(number)
}

variable "ssh_allowed_cidrs" {
  description = "CIDR ranges allowed to connect over SSH"
  type        = list(string)
}

variable "volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
}

variable "private_key_path" {
  description = "Path to the private SSH key file"
  type        = string
}