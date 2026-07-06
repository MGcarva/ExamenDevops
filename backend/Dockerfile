# Las pruebas unitarias (npm test) se ejecutan en el job "test" del pipeline de
# GitHub Actions ANTES de este build, no dentro de la imagen (mantiene la imagen
# minimalista y evita reconstruir por cada ejecucion de test).

# ---- Etapa 1: dependencias de produccion ----
FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev

# ---- Etapa 2: imagen final minimalista ----
FROM node:20-alpine AS production
ENV NODE_ENV=production
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package*.json ./
COPY src ./src

USER node
EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD node -e "require('http').get('http://127.0.0.1:3000/health',r=>process.exit(r.statusCode===200?0:1)).on('error',()=>process.exit(1))"

CMD ["node", "src/server.js"]
