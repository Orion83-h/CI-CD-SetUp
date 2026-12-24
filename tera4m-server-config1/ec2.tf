# Create Instance Profile for Jenkins EC2 Instance
resource "aws_iam_instance_profile" "jenkins_instance_profile" {
  name = "Jenkins_InstanceProfile"
  role = aws_iam_role.jenkins_s3_role.name
}

# Deploying 3 EC2 instances for different purposes
resource "aws_instance" "virtual_servers" {
  for_each          = var.instances
  ami               = data.aws_ami.ami-data.id
  instance_type     = each.value.instance_type
  security_groups   = [aws_security_group.demo.id]
  subnet_id         = var.subnet_id
  availability_zone = var.aws_az
  key_name          = var.key_name

  iam_instance_profile = each.key == "Jenkins" ? aws_iam_instance_profile.jenkins_instance_profile.name : null

  root_block_device {
    volume_size = var.volume_size
  }

  tags = {
    Name    = each.value.name_tag
    Purpose = each.key # Jenkins, Nexus, SonarQube
  }

  # Runs the per-instance script via cloud-init on first boot.
  # The wrapper executes the script as the ubuntu user, matching the old SSH provisioner.
  user_data = templatefile("${path.module}/scripts/user-data.tftpl", {
    provision_script = file("${path.module}/${each.value.script}")
  })
}
