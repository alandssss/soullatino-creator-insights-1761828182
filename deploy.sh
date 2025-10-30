#!/bin/bash
set -e

echo "🚀 Iniciando despliegue de SoulLatino Creator Insights..."

# Verificar GitHub CLI
if ! command -v gh &> /dev/null; then
    echo "📦 Instalando GitHub CLI..."
    brew install gh
fi

# Autenticar con GitHub
echo "🔐 Autenticando con GitHub..."
gh auth status >/dev/null 2>&1 || gh auth login --web

# Configurar .gitignore
echo "📝 Configurando .gitignore..."
echo -e "\n# Environment variables\n.env" >> .gitignore

# Configurar Vite para GitHub Pages
echo "⚙️  Configurando Vite..."
cat > vite.config.ts << 'EOF'
import { defineConfig } from "vite"
import react from "@vitejs/plugin-react"
import path from "path"

export default defineConfig({
  plugins: [react()],
  base: process.env.BASE_PATH ?? "/",
  resolve: {
    alias: {
      "@": path.resolve(__dirname, "./src"),
    },
  },
})
EOF

# Crear workflow de GitHub Pages
echo "🎯 Creando workflow de despliegue..."
mkdir -p .github/workflows
cat > .github/workflows/deploy.yml << 'EOF'
name: Deploy to GitHub Pages

on:
  push:
    branches: [ main ]
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: "18"
          cache: "npm"
      - name: Install dependencies
        run: npm ci
      - name: Build with Vite
        env:
          VITE_SUPABASE_URL: ${{ secrets.VITE_SUPABASE_URL }}
          VITE_SUPABASE_PUBLISHABLE_KEY: ${{ secrets.VITE_SUPABASE_PUBLISHABLE_KEY }}
          VITE_SUPABASE_PROJECT_ID: ${{ secrets.VITE_SUPABASE_PROJECT_ID }}
          BASE_PATH: "/${{ github.event.repository.name }}"
        run: npm run build
      - name: Setup Pages
        uses: actions/configure-pages@v4
      - name: Upload artifact
        uses: actions/upload-pages-artifact@v3
        with:
          path: "./dist"
  deploy:
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    runs-on: ubuntu-latest
    needs: build
    steps:
      - name: Deploy to GitHub Pages
        id: deployment
        uses: actions/deploy-pages@v4
EOF

# Inicializar git
echo "📦 Inicializando git..."
git init
git add .
git commit -m "Initial commit - SoulLatino Creator Insights" || true

# Crear repositorio
echo "📤 Creando repositorio en GitHub..."
REPO_NAME="soullatino-creator-insights"
if gh repo create "$REPO_NAME" --public --description "SoulLatino Creator Insights Dashboard" 2>/dev/null; then
  echo "✅ Repositorio creado: $REPO_NAME"
else
  TIMESTAMP=$(date +%s)
  REPO_NAME="soullatino-creator-insights-$TIMESTAMP"
  gh repo create "$REPO_NAME" --public --description "SoulLatino Creator Insights Dashboard"
  echo "✅ Repositorio creado: $REPO_NAME"
fi

# Configurar remote y push
echo "🔗 Configurando remote..."
git remote add origin "https://github.com/$(gh api user --jq .login)/$REPO_NAME.git"
git branch -M main
git push -u origin main

# Configurar secrets
echo "🔑 Configurando secrets..."
if [ -f .env ]; then
  while IFS="=" read -r key value; do
    [[ "$key" =~ ^VITE_ ]] && [[ -n "$value" ]] && gh secret set "$key" --body "$value"
  done < .env
  echo "✅ Secrets configurados"
fi

# Abrir Lovable
echo "📱 Abriendo Lovable..."
open "https://lovable.dev/projects/3769febe-6529-4338-8133-5931f6c57901"

echo ""
echo "🎉 ¡DESPLIEGUE COMPLETADO!"
echo "📍 Tu sitio estará en: https://$(gh api user --jq .login).github.io/$REPO_NAME"
echo "⏱️  El despliegue tomará 2-3 minutos"
echo "🔍 Puedes ver el progreso en: https://github.com/$(gh api user --jq .login)/$REPO_NAME/actions"
echo ""
echo "¡Listo! Tu proyecto está siendo desplegado 🚀"