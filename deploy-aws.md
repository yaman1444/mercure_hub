# Déploiement AWS - Guide Rapide

## 🎯 Option 1: Elastic Beanstalk (Comme avant)

### Prérequis
```bash
# Installer EB CLI
pip install awsebcli
```

### Déploiement
```bash
# Initialiser EB
eb init -p docker mercure-hub --region us-east-1

# Créer l'environnement
eb create mercure-production

# Configurer les variables d'environnement
eb setenv \
  SERVER_NAME=":80" \
  MERCURE_PUBLISHER_JWT_KEY="uq7qXJd+siv2sJkoR7QbxE9W87SnANQ/rpUA5t6K6a8=" \
  MERCURE_SUBSCRIBER_JWT_KEY="iX1AV0TDAbRb0WahcIJnbi/cBLk1mrsgKZXZ/6Xd24Q=" \
  MERCURE_TRANSPORT_URL="bolt://mercure.db" \
  CORS_ORIGINS="*" \
  PUBLISH_ORIGINS="*" \
  LOG_LEVEL="INFO"

# Déployer
eb deploy

# Ouvrir dans le navigateur
eb open
```

### Mettre à jour l'URL publique
Une fois déployé, récupère l'URL et mets à jour:
```bash
eb setenv \
  MERCURE_URL="https://ton-env.us-east-1.elasticbeanstalk.com/.well-known/mercure" \
  MERCURE_PUBLIC_URL="https://ton-env.us-east-1.elasticbeanstalk.com/.well-known/mercure"
```

## 🎯 Option 2: EC2 Direct

### 1. Créer l'instance
- Type: t3.small
- AMI: Amazon Linux 2023
- Security Group: Ports 80, 443, 8091, 22

### 2. Se connecter et installer
```bash
ssh -i ta-cle.pem ec2-user@ton-ip

# Installer Docker
sudo yum update -y
sudo yum install -y docker git
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -a -G docker ec2-user

# Installer Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Se déconnecter et reconnecter pour appliquer les permissions
exit
```

### 3. Déployer
```bash
ssh -i ta-cle.pem ec2-user@ton-ip

# Cloner le repo
git clone <ton-repo>
cd mercure-hub

# Créer le .env avec tes clés
cat > .env << EOF
SERVER_NAME=":80"
PORT=8091
MERCURE_PUBLISHER_JWT_KEY="uq7qXJd+siv2sJkoR7QbxE9W87SnANQ/rpUA5t6K6a8="
MERCURE_SUBSCRIBER_JWT_KEY="iX1AV0TDAbRb0WahcIJnbi/cBLk1mrsgKZXZ/6Xd24Q="
MERCURE_TRANSPORT_URL="bolt://mercure.db"
CORS_ORIGINS="*"
PUBLISH_ORIGINS="*"
LOG_LEVEL="INFO"
EOF

# Lancer
docker-compose up -d

# Vérifier
curl http://localhost:8091/healthz
```

### 4. Configurer HTTPS (optionnel)
Si tu veux un domaine custom:
```bash
# Dans .env, change SERVER_NAME
SERVER_NAME="mercure.tondomaine.com"

# Redémarre
docker-compose down
docker-compose up -d
```

Caddy gérera automatiquement le certificat SSL.

## 🎯 Option 3: ECS Fargate

### 1. Build et push vers ECR
```bash
# Créer le repo
aws ecr create-repository --repository-name mercure-hub --region us-east-1

# Login
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com

# Build et push
docker build -t mercure-hub .
docker tag mercure-hub:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/mercure-hub:latest
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/mercure-hub:latest
```

### 2. Créer Task Definition
Fichier `task-definition.json`:
```json
{
  "family": "mercure-hub",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "512",
  "memory": "1024",
  "containerDefinitions": [
    {
      "name": "mercure",
      "image": "<account-id>.dkr.ecr.us-east-1.amazonaws.com/mercure-hub:latest",
      "portMappings": [
        {
          "containerPort": 80,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {"name": "SERVER_NAME", "value": ":80"},
        {"name": "MERCURE_PUBLISHER_JWT_KEY", "value": "uq7qXJd+siv2sJkoR7QbxE9W87SnANQ/rpUA5t6K6a8="},
        {"name": "MERCURE_SUBSCRIBER_JWT_KEY", "value": "iX1AV0TDAbRb0WahcIJnbi/cBLk1mrsgKZXZ/6Xd24Q="},
        {"name": "MERCURE_TRANSPORT_URL", "value": "bolt://mercure.db"},
        {"name": "CORS_ORIGINS", "value": "*"},
        {"name": "PUBLISH_ORIGINS", "value": "*"},
        {"name": "LOG_LEVEL", "value": "INFO"}
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/mercure-hub",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "mercure"
        }
      }
    }
  ]
}
```

### 3. Créer le service
```bash
# Créer le log group
aws logs create-log-group --log-group-name /ecs/mercure-hub

# Enregistrer la task
aws ecs register-task-definition --cli-input-json file://task-definition.json

# Créer le cluster
aws ecs create-cluster --cluster-name mercure-cluster

# Créer le service (nécessite VPC et subnets)
aws ecs create-service \
  --cluster mercure-cluster \
  --service-name mercure-service \
  --task-definition mercure-hub \
  --desired-count 1 \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=[subnet-xxx],securityGroups=[sg-xxx],assignPublicIp=ENABLED}"
```

## 🔒 Sécurité Production

### Utiliser Secrets Manager
```bash
# Stocker les clés
aws secretsmanager create-secret \
  --name mercure/publisher-key \
  --secret-string "uq7qXJd+siv2sJkoR7QbxE9W87SnANQ/rpUA5t6K6a8="

aws secretsmanager create-secret \
  --name mercure/subscriber-key \
  --secret-string "iX1AV0TDAbRb0WahcIJnbi/cBLk1mrsgKZXZ/6Xd24Q="
```

Puis dans ton script de démarrage:
```bash
export MERCURE_PUBLISHER_JWT_KEY=$(aws secretsmanager get-secret-value --secret-id mercure/publisher-key --query SecretString --output text)
export MERCURE_SUBSCRIBER_JWT_KEY=$(aws secretsmanager get-secret-value --secret-id mercure/subscriber-key --query SecretString --output text)
```

## 📊 Tests

```bash
# Health check
curl http://ton-url:8091/healthz

# Test Mercure endpoint
curl http://ton-url:8091/.well-known/mercure

# Test avec JWT (génère un token sur jwt.io)
curl -X POST http://ton-url:8091/.well-known/mercure \
  -H "Authorization: Bearer <ton-jwt>" \
  -d "topic=test" \
  -d "data=Hello"
```

## 💰 Coûts estimés

- **Elastic Beanstalk (t3.small)**: ~$20-25/mois
- **EC2 t3.small**: ~$15-20/mois
- **ECS Fargate (0.5 vCPU, 1GB)**: ~$15-25/mois + ALB $16/mois

## 🆘 Troubleshooting

```bash
# Logs Docker
docker-compose logs -f

# Logs Elastic Beanstalk
eb logs

# Logs ECS
aws logs tail /ecs/mercure-hub --follow

# Vérifier config
docker-compose config
```
