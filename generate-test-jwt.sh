#!/bin/bash

# Script pour générer un JWT de test pour Mercure

echo "🔑 Génération d'un JWT Publisher pour tests..."
echo ""

# Clé depuis .env
PUBLISHER_KEY="uq7qXJd+siv2sJkoR7QbxE9W87SnANQ/rpUA5t6K6a8="

# Header
header='{"alg":"HS256","typ":"JWT"}'

# Payload avec le claim mercure.publish
payload='{"mercure":{"publish":["*"]}}'

# Encode en base64url
base64url_encode() {
    echo -n "$1" | openssl base64 -e -A | tr '+/' '-_' | tr -d '='
}

# Encode header et payload
header_b64=$(base64url_encode "$header")
payload_b64=$(base64url_encode "$payload")

# Crée la signature
signature=$(echo -n "${header_b64}.${payload_b64}" | openssl dgst -sha256 -hmac "$PUBLISHER_KEY" -binary | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')

# JWT complet
jwt="${header_b64}.${payload_b64}.${signature}"

echo "✅ JWT Publisher généré:"
echo ""
echo "$jwt"
echo ""
echo "📋 Commande de test:"
echo ""
echo "curl -X POST http://localhost:8091/.well-known/mercure \\"
echo "  -H \"Authorization: Bearer $jwt\" \\"
echo "  -d \"topic=test\" \\"
echo "  -d \"data=Hello World\""
echo ""
