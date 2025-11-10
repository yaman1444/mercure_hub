#!/bin/bash

# Script pour générer des clés JWT sécurisées pour Mercure

echo "Génération des clés JWT pour Mercure..."
echo ""

# Génère une clé aléatoire de 64 caractères
generate_key() {
    openssl rand -base64 48 | tr -d "=+/" | cut -c1-64
}

PUBLISHER_KEY=$(generate_key)
SUBSCRIBER_KEY=$(generate_key)

echo "Clés générées avec succès!"
echo ""
echo "Copie ces valeurs dans ton fichier .env:"
echo ""
echo "MERCURE_PUBLISHER_JWT_KEY=$PUBLISHER_KEY"
echo "MERCURE_SUBSCRIBER_JWT_KEY=$SUBSCRIBER_KEY"
echo ""
echo "IMPORTANT: Garde ces clés secrètes et ne les commit jamais dans Git!"
echo ""

# Optionnel: créer automatiquement le fichier .env
read -p "Voulez-vous créer/mettre à jour le fichier .env automatiquement? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]
then
    if [ -f .env ]; then
        echo "Mise à jour du fichier .env existant..."
        sed -i.bak "s/MERCURE_PUBLISHER_JWT_KEY=.*/MERCURE_PUBLISHER_JWT_KEY=$PUBLISHER_KEY/" .env
        sed -i.bak "s/MERCURE_SUBSCRIBER_JWT_KEY=.*/MERCURE_SUBSCRIBER_JWT_KEY=$SUBSCRIBER_KEY/" .env
        rm .env.bak
    else
        echo "Création du fichier .env..."
        cp .env.example .env
        sed -i "s/MERCURE_PUBLISHER_JWT_KEY=.*/MERCURE_PUBLISHER_JWT_KEY=$PUBLISHER_KEY/" .env
        sed -i "s/MERCURE_SUBSCRIBER_JWT_KEY=.*/MERCURE_SUBSCRIBER_JWT_KEY=$SUBSCRIBER_KEY/" .env
    fi
    echo "Fichier .env mis à jour!"
fi
