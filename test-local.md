# 🧪 Tests en Local

## 1️⃣ Build et démarrage

```bash
# Build l'image
docker-compose build

# Lance le serveur
docker-compose up -d

# Vérifie les logs
docker-compose logs -f
```

## 2️⃣ Tests de base

### Health check
```bash
curl http://localhost:8091/healthz
```
✅ Doit retourner: `OK`

### Endpoint Mercure
```bash
curl http://localhost:8091/.well-known/mercure
```
✅ Doit retourner une erreur 400 (normal, il faut un JWT)

## 3️⃣ Test avec JWT

### Générer un JWT Publisher
Va sur https://jwt.io et crée un token avec:

**Header:**
```json
{
  "alg": "HS256",
  "typ": "JWT"
}
```

**Payload:**
```json
{
  "mercure": {
    "publish": ["*"]
  }
}
```

**Secret:** `uq7qXJd+siv2sJkoR7QbxE9W87SnANQ/rpUA5t6K6a8=`

### Publier un message
```bash
curl -X POST http://localhost:8091/.well-known/mercure \
  -H "Authorization: Bearer TON_JWT_ICI" \
  -d "topic=test" \
  -d "data=Hello World"
```
✅ Doit retourner: `id: ...` (un event stream)

## 4️⃣ Test de subscription (dans un autre terminal)

```bash
curl -N http://localhost:8091/.well-known/mercure?topic=test
```
✅ Doit rester connecté et attendre les messages

Puis publie un message (terminal 1), tu devrais le voir apparaître dans le terminal 2.

## 5️⃣ Vérifier les volumes

```bash
# Liste les volumes
docker volume ls | findstr mercure

# Inspecter les données
docker-compose exec mercure ls -la /data
```

## 6️⃣ Arrêter et nettoyer

```bash
# Arrêter
docker-compose down

# Nettoyer tout (volumes inclus)
docker-compose down -v
```

## 🐛 Troubleshooting

### Le serveur ne démarre pas
```bash
# Voir les logs détaillés
docker-compose logs mercure

# Vérifier la config
docker-compose config
```

### Port déjà utilisé
```bash
# Voir ce qui utilise le port 8091
netstat -ano | findstr :8091

# Changer le port dans .env
PORT=8092
```

### Problème de build
```bash
# Rebuild from scratch
docker-compose build --no-cache
docker-compose up -d
```
