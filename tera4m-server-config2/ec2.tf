# Create Instance Profile for Jenkins EC2 Instance
resource "aws_iam_instance_profile" "jenkins_s3_profile" {
  name = "JenkinsS3Profile"
  role = aws_iam_role.jenkins_s3_role.name
}

# Attach IAM Role to the Jenkins EC2 Instance
resource "aws_instance" "virtual_server" {
  ami                         = data.aws_ami.ami-data.id
  instance_type               = var.instance_type
  vpc_security_group_ids      = [aws_security_group.demo.id]
  subnet_id                   = var.subnet_id
  availability_zone           = var.aws_az
  key_name                    = var.key_name
  iam_instance_profile        = aws_iam_instance_profile.jenkins_s3_profile.name
  associate_public_ip_address = true

  root_block_device {
    volume_size = var.volume_size
  }

  tags = {
    Name = var.instance_tag
  }

  # Provisioning runs via cloud-init on first boot (see user-data.sh).
  # Monitor progress on the instance at /var/log/user-data.log or via
  # `terraform console` -> aws_instance.virtual_server.id then EC2 serial console.
  user_data = file("${path.module}/user-data.sh")
}