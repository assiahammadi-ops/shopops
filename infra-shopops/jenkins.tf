data "aws_ssm_parameter" "ubuntu" {
  count = var.enable_jenkins ? 1 : 0

  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_security_group" "jenkins" {
  count = var.enable_jenkins ? 1 : 0

  name   = "shopops-jenkins-sg"
  vpc_id = aws_vpc.shopops.id

  ingress {
    description = "SSH administrator"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "jenkins" {
  count = var.enable_jenkins ? 1 : 0

  ami           = data.aws_ssm_parameter.ubuntu[0].value
  instance_type = "t3.small"

  subnet_id = aws_subnet.public[0].id

  associate_public_ip_address = true

  iam_instance_profile = "LabInstanceProfile"

  key_name = var.key_name

  vpc_security_group_ids = [
    aws_security_group.jenkins[0].id
  ]

  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    delete_on_termination = true
  }

  metadata_options {
    http_tokens = "required"
  }

  user_data = replace(
    file("${path.module}/jenkins-install.sh"),
    "\r\n",
    "\n"
  )

  tags = {
    Name = "shopops-jenkins"
  }
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_eks" {
  count = var.enable_jenkins ? 1 : 0

  security_group_id = (
    aws_eks_cluster.shopops.vpc_config[0].cluster_security_group_id
  )

  referenced_security_group_id = (
    aws_security_group.jenkins[0].id
  )

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
}