# ---------- Builder ----------
FROM node:18-alpine AS builder

WORKDIR /app

# 仅复制依赖清单，加速缓存命中
COPY package.json package-lock.json* ./
RUN npm install

# 复制源码并构建
COPY tsconfig.json ./
COPY src ./src
RUN npm run build

# ---------- Runtime ----------
FROM node:18-alpine AS runtime

# 健康检查需要 curl
RUN apk add --no-cache curl

WORKDIR /app

# 仅安装生产依赖
COPY package.json package-lock.json* ./
RUN npm install --omit=dev

# 拷贝构建产物
COPY --from=builder /app/dist ./dist

ENV NODE_ENV=production
ENV PORT=8000
ENV WS_PORT=8001

EXPOSE 8000 8001

# 使用 Node 运行已编译的入口
CMD ["node", "dist/server.js"]