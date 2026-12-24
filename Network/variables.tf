variable "region" {
  type        = string
  description = "Region to deploy resources"
}

variable "vpc_cidr" {
  type        = string
  description = "VPC cidr renge"
}

variable "aws_zones" {
  type        = list(string)
  description = "Availability Zones to host resources"
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "CIDR's for both public subnets"
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "CIDR's for both private subnets"
}

variable "vpc_tag" {
  type = string
  description = "Tag for custom vpc"
}

variable "igw_tag" {
  type = string
  description = "Tag for internet gateway"
}

variable "rt_tag-1" {
  type = string
  description = "Tag for public route table"
}

variable "rt_tag-2" {
  type = string
  description = "Tag for private route table"
}

