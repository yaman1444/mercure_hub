# Mercure Hub - Configuration Production AWS

Serveur Mercure configuré pour un déploiement production sur AWS avec sécurité renforcée.

## 🚀 Démarrage Rapide

### 1. Générer les clés JWT

**Windows (PowerShell):**
```powershell
.\generate-jwt-keys.ps1
```

**Linux/Mac:**
```bash
chmod +x generate-jwt-keys.sh
./generate-jwt-keys.sh
```

### 2. Configurer les variables d'environnement

Copie `.env.example` vers `.env` et modifie les valeurs (ou utilise le script ci-dessus).

### 3. Lancer le serveur

```bash
docker-compose up -d
```

### 4. Vérifier le statut

```bash
curl http://localhost:8080/healthz
```

## 📦 Déploiement AWS

### Option 1: EC2 avec Docker

**Instance recommandée:** t3.small ou t3.medium

1. **Créer une instance EC2:**
   - AMI: Amazon Linux 2023 ou Ubuntu 22.04
   - Type: t3.small (2 vCPU, 2 GB RAM)
   - Security Group: Ouvrir ports 80, 443, 22

2. **Installer Docker:**
   ```bash
   # Amazon Linux 2023
   sudo yum update -y
   sudo yum install -y docker
   sudo systemctl start docker
   sudo systemctl enable docker
   sudo usermod -a -G docker ec2-user
   
   # Installer Docker Compose
   sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
   sudo chmod +x /usr/local/bin/docker-compose
   ```

3. **Déployer l'application:**
   ```bash
   git clone <ton-repo>
   cd mercure-hub
   ./generate-jwt-keys.sh
   docker-compose up -d
   ```

4. **Configurer HTTPS avec Let's Encrypt:**
   - Pointer un domaine vers ton IP EC2
   - Modifier `SERVER_NAME` dans `.env`: `SERVER_NAME=mercure.tondomaine.com`
   - Caddy gérera automatiquement le certificat SSL

### Option 2: ECS (Elastic Container Service)

1. **Créer un ECR repository:**
   ```bash
   aws ecr create-repository --repository-name mercure-hub
   ```

2. **Build et push l'image:**
   ```bash
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
   docker build -t mercure-hub .
   docker tag mercure-hub:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/mercure-hub:latest
   docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/mercure-hub:latest
   ```

3. **Créer une Task Definition ECS** avec les variables d'environnement du `.env`

4. **Utiliser Application Load Balancer** pour HTTPS et health checks

### Option 3: ECS Fargate (Serverless)

Configuration similaire à ECS mais sans gérer les serveurs.

**Avantages:**
- Pas de gestion de serveurs
- Scaling automatique
- Paiement à l'usage

## 🔒 Sécurité

### Secrets Manager (Recommandé pour Production)

Stocke tes clés JWT dans AWS Secrets Manager:

```bash
aws secretsmanager create-secret \
    --name mercure/publisher-jwt-key \
    --secret-string "ta-cle-publisher"

aws secretsmanager create-secret \
    --name mercure/subscriber-jwt-key \
    --secret-string "ta-cle-subscriber"
```

Puis récupère-les dans ton script de démarrage:

```bash
export MERCURE_PUBLISHER_JWT_KEY=$(aws secretsmanager get-secret-value --secret-id mercure/publisher-jwt-key --query SecretString --output text)
export MERCURE_SUBSCRIBER_JWT_KEY=$(aws secretsmanager get-secret-value --secret-id mercure/subscriber-jwt-key --query SecretString --output text)
```

### Security Group AWS

```
Inbound Rules:
- Port 80 (HTTP): 0.0.0.0/0
- Port 443 (HTTPS): 0.0.0.0/0
- Port 22 (SSH): Ton IP uniquement

Outbound Rules:
- All traffic: 0.0.0.0/0
```

## 📊 Monitoring

### CloudWatch Logs

Configure le driver de logs Docker pour envoyer vers CloudWatch:

```yaml
logging:
  driver: awslogs
  options:
    awslogs-region: us-east-1
    awslogs-group: /ecs/mercure-hub
    awslogs-stream-prefix: mercure
```

### Métriques importantes à surveiller:

- CPU et mémoire
- Nombre de connexions actives
- Latence des requêtes
- Taux d'erreur

## 🔧 Configuration Avancée

### Rate Limiting

Modifie `RATE_LIMIT` dans `.env` (requêtes par seconde par IP):

```env
RATE_LIMIT=100
```

### CORS

En production, limite les origines autorisées:

```env
CORS_ORIGINS=https://tonapp.com https://app.tondomaine.com
PUBLISH_ORIGINS=https://api.tondomaine.com
```

### Persistance

Les données sont stockées dans des volumes Docker. Pour backup:

```bash
docker run --rm -v mercure-hub_mercure_data:/data -v $(pwd):/backup alpine tar czf /backup/mercure-backup.tar.gz /data
```

## 🧪 Tests

### Test de connexion:

```bash
curl http://localhost:8080/.well-known/mercure
```

### Test de publication (nécessite un JWT):

```bash
# Génère un JWT sur https://jwt.io avec ta PUBLISHER_KEY
curl -X POST http://localhost:8080/.well-known/mercure \
  -H "Authorization: Bearer <ton-jwt>" \
  -d "topic=test" \
  -d "data=Hello World"
```

## 💰 Estimation des coûts AWS

**EC2 t3.small (us-east-1):**
- Instance: ~$15/mois
- EBS 20GB: ~$2/mois
- Data transfer: Variable
- **Total: ~$20-30/mois**

**ECS Fargate:**
- 0.5 vCPU, 1GB RAM: ~$15-25/mois
- Load Balancer: ~$16/mois
- **Total: ~$30-40/mois**

## 📚 Ressources

- [Documentation Mercure](https://mercure.rocks)
- [Caddy Documentation](https://caddyserver.com/docs/)
- [AWS ECS Guide](https://docs.aws.amazon.com/ecs/)

## 🆘 Support

Pour les problèmes:
1. Vérifie les logs: `docker-compose logs -f`
2. Vérifie le health check: `curl http://localhost:8080/healthz`
3. Vérifie les variables d'environnement: `docker-compose config`
