variable "instances" {
  description = "List of configurations for each instance with specific instance type, tags, and provisioning script"
  type = map(object({
    instance_type = string
    name_tag      = string
    script        = string
  }))

  default = {
    "Jenkins" = {
      instance_type = "t3.large"
      name_tag      = "Jenkins Server"
      script        = "scripts/jenkins.sh"
    },
    "Nexus" = {
      instance_type = "t3.large"
      name_tag      = "Nexus Server"
      script        = "scripts/nexus.sh"
    },
    "Minikube" = {
      instance_type = "t3.large"
      name_tag      = "Minikube Server"
      script        = "scripts/minikube.sh"
    }
  }
}

variable "key_name" {
  description = "Name of the SSH key pair"
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet"
  type        = string
}

variable "aws_az" {
  description = "AWS availability zone"
  type        = string
}

variable "ingress_rule" {
  description = "Ingress rules for the security group"
  type        = list(number)
}

variable "sec_grp_name" {
  description = "Name of the security group"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "volume_size" {
  description = "Size of the root volume"
  type        = string
}

variable "bucket_tag" {
  description = "Name of the S3 bucket tag"
  type        = string
}
