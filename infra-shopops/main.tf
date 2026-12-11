data "aws_caller_identity" "current" {}

data "aws_iam_role" "lab" {
  name = "LabRole"
}

data "aws_availability_zones" "available" {
  state = "available"
}

# ==================================================
# VPC
# ==================================================

resource "aws_vpc" "shopops" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "shopops-vpc"
  }
}

# ==================================================
# Internet Gateway
# ==================================================

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.shopops.id

  tags = {
    Name = "shopops-igw"
  }
}

# ==================================================
# Public Subnets
# ==================================================

resource "aws_subnet" "public" {
  count = 2

  vpc_id = aws_vpc.shopops.id

  cidr_block = cidrsubnet(
    aws_vpc.shopops.cidr_block,
    8,
    count.index + 1
  )

  availability_zone = (
    data.aws_availability_zones.available.names[count.index]
  )

  map_public_ip_on_launch = true

  tags = {
    Name                     = "shopops-public-${count.index + 1}"
    "kubernetes.io/role/elb" = "1"
  }
}

# ==================================================
# Route Table
# ==================================================

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.shopops.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "shopops-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count = 2

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# ==================================================
# Amazon ECR Repositories
# ==================================================

resource "aws_ecr_repository" "retail" {
  for_each = toset([
    "ui",
    "catalog",
    "cart",
    "orders",
    "checkout"
  ])

  name         = "retail-${each.key}"
  force_delete = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

# ==================================================
# DynamoDB - Shopping Carts
# ==================================================

resource "aws_dynamodb_table" "carts" {
  name         = "shopops-carts"
  billing_mode = "PAY_PER_REQUEST"

  hash_key  = var.cart_hash_key
  range_key = var.cart_range_key

  attribute {
    name = var.cart_hash_key
    type = "S"
  }

  dynamic "attribute" {
    for_each = var.cart_range_key == null ? [] : [var.cart_range_key]

    content {
      name = attribute.value
      type = "S"
    }
  }

  attribute {
    name = "customerId"
    type = "S"
  }

  global_secondary_index {
    name            = "idx_global_customerId"
    hash_key        = "customerId"
    projection_type = "ALL"
  }
}

# ==================================================
# DynamoDB - Incidents
# ==================================================

resource "aws_dynamodb_table" "incidents" {
  name         = "shopops-incidents"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

# ==================================================
# Amazon EKS Cluster
# ==================================================

resource "aws_eks_cluster" "shopops" {
  name     = var.cluster_name
  role_arn = data.aws_iam_role.lab.arn
  version  = var.eks_version

  access_config {
    authentication_mode = "API_AND_CONFIG_MAP"

    bootstrap_cluster_creator_admin_permissions = true
  }

  vpc_config {
    subnet_ids = aws_subnet.public[*].id

    endpoint_public_access  = true
    endpoint_private_access = true

    public_access_cidrs = [var.admin_cidr]
  }

  tags = {
    Name = "eks-shopops"
  }
}

# ==================================================
# EC2 Launch Template
# ==================================================

resource "aws_launch_template" "workers" {
  name_prefix = "shopops-workers-"
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name    = "shopops-worker"
      Project = "ShopOps"
    }
  }
}

# ==================================================
# EKS Managed Node Group
# ==================================================

resource "aws_eks_node_group" "workers" {
  cluster_name    = aws_eks_cluster.shopops.name
  node_group_name = "shopops-workers"
  node_role_arn   = data.aws_iam_role.lab.arn

  subnet_ids     = aws_subnet.public[*].id
  instance_types = ["t3.medium"]

  launch_template {
    id      = aws_launch_template.workers.id
    version = aws_launch_template.workers.latest_version
  }

  scaling_config {
    desired_size = 2
    min_size     = 1
    max_size     = 3
  }

  depends_on = [
    aws_route_table_association.public
  ]
}

# ==================================================
# Amazon EBS CSI Driver
# ==================================================

resource "aws_eks_addon" "ebs" {
  cluster_name = aws_eks_cluster.shopops.name
  addon_name   = "aws-ebs-csi-driver"

  depends_on = [
    aws_eks_node_group.workers
  ]
}