output "cluster_name" {
  value = aws_eks_cluster.shopops.name
}

output "vpc_id" {
  value = aws_vpc.shopops.id
}

output "public_subnets" {
  value = aws_subnet.public[*].id
}

output "ecr_ui_url" {
  value = aws_ecr_repository.retail["ui"].repository_url
}

output "jenkins_ip" {
  value = var.enable_jenkins ? aws_instance.jenkins[0].public_ip : null
}

output "report_bucket" {
  value = var.enable_serverless ? aws_s3_bucket.reports[0].bucket : null
}

output "sns_topic_arn" {
  value = var.enable_serverless ? aws_sns_topic.alerts[0].arn : null
}