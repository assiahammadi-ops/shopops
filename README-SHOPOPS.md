<CodeBlock language="markdown" editable>
# ShopOps - DevOps and AWS
University Constantine 2
Faculty NTIC
DevOps and Cloud AWS
Project objective
Automated deployment of the AWS Retail Store
Sample Application on Amazon EKS.
Architecture
GitHub source repository
Terraform Infrastructure as Code
Amazon VPC and EKS
Two t3.medium worker nodes
Amazon ECR
Jenkins CI/CD
Docker and Trivy
Amazon DynamoDB
Prometheus and Grafana
CloudWatch, SNS and Lambda
Amazon S3
Kubernetes HPA
Deployment
Configure temporary AWS Academy credentials.
Run scripts/bootstrap.ps1.
Initialize Terraform.
Configure terraform.tfvars.
Run terraform plan and apply.
Run scripts/deploy.ps1.
Enable Jenkins and serverless resources.
Install monitoring with Helm.
Test CI/CD, monitoring and HPA.
Run scripts/cleanup.ps1.
Security and FinOps
The project uses the existing AWS Academy LabRole.
No static AWS credentials are stored in GitHub.
The VPC uses public subnets without NAT Gateway.
Results
Add actual deployment results and screenshots
after completing the practical work.
</CodeBlock>