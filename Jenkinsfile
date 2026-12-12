pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
    }

    parameters {
        booleanParam(
            name: 'DEPLOY_EKS',
            defaultValue: false,
            description: 'Deploy the image to Amazon EKS'
        )
    }

    triggers {
        githubPush()
    }

    environment {
        AWS_REGION = 'us-east-1'
        CLUSTER = 'eks-shopops'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    env.AWS_ACCOUNT = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()

                    env.ECR_REGISTRY =
                        "${AWS_ACCOUNT}.dkr.ecr.${AWS_REGION}.amazonaws.com"

                    env.ECR_REPO =
                        "${ECR_REGISTRY}/retail-ui"
                }

                sh '''
                    docker build \
                        -t "$ECR_REPO:$BUILD_NUMBER" \
                        src/ui
                '''
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh '''
                    trivy image \
                        --severity HIGH,CRITICAL \
                        --exit-code 0 \
                        --format table \
                        --output trivy-report.txt \
                        "$ECR_REPO:$BUILD_NUMBER"

                    cat trivy-report.txt
                '''

                archiveArtifacts artifacts: 'trivy-report.txt'
            }
        }

        stage('Push to Amazon ECR') {
            steps {
                sh '''
                    aws ecr get-login-password \
                        --region "$AWS_REGION" |
                    docker login \
                        --username AWS \
                        --password-stdin "$ECR_REGISTRY"

                    docker push "$ECR_REPO:$BUILD_NUMBER"
                '''
            }
        }

        stage('Deploy to Amazon EKS') {
            when {
                expression {
                    return params.DEPLOY_EKS
                }
            }

            steps {
                withCredentials([
                    file(
                        credentialsId: 'shopops-kubeconfig',
                        variable: 'KUBECONFIG'
                    )
                ]) {
                    sh '''
                        kubectl set image deployment/ui \
                            ui="$ECR_REPO:$BUILD_NUMBER" \
                            -n retail

                        kubectl rollout status deployment/ui \
                            -n retail \
                            --timeout=300s
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'ShopOps pipeline successful'
        }

        failure {
            echo 'ShopOps pipeline failed'
        }

        always {
            sh 'docker logout "$ECR_REGISTRY" || true'
            deleteDir()
        }
    }
}