# Docker 操作模板

Dockerfile 编码模板 + 多阶段构建 + Compose 开发栈 + BuildKit 高级特性。

## Dockerfile 核心原则

1. **多阶段构建**：分离构建和运行环境，减小镜像体积
2. **层缓存优化**：变化频率低的层放前面（依赖先 COPY，源码后 COPY）
3. **最小化基础镜像**：优先使用 alpine 或 distroless
4. **非 root 用户**：降低安全风险（红线 #2）
5. **固定版本**：避免使用 latest 标签（红线 #1）

---

## Go 应用 Dockerfile

### 标准多阶段构建

```dockerfile
FROM golang:1.22-alpine AS builder

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build \
    -ldflags="-s -w -X main.Version=$(git describe --tags)" \
    -o main .

FROM alpine:3.20

RUN apk --no-cache add ca-certificates tzdata

WORKDIR /app
COPY --from=builder /app/main .

RUN adduser -D -g '' appuser
USER appuser

EXPOSE 8080
ENTRYPOINT ["./main"]
```

### Go-Zero API 服务

```dockerfile
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o api ./api/api.go

FROM alpine:3.20
RUN apk --no-cache add ca-certificates tzdata
WORKDIR /app
COPY --from=builder /app/api .
COPY --from=builder /app/api/etc /app/etc
RUN adduser -D -g '' appuser && chown -R appuser /app
USER appuser
EXPOSE 8888
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8888/health || exit 1
CMD ["./api", "-f", "etc/api.yaml"]
```

### Go-Zero RPC 服务（含 grpc_health_probe）

```dockerfile
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o rpc ./service/user/rpc/user.go

RUN GRPC_HEALTH_PROBE_VERSION=v0.4.24 && \
    wget -qO/bin/grpc_health_probe https://github.com/grpc-ecosystem/grpc-health-probe/releases/download/${GRPC_HEALTH_PROBE_VERSION}/grpc_health_probe-linux-amd64 && \
    chmod +x /bin/grpc_health_probe

FROM alpine:3.20
RUN apk --no-cache add ca-certificates tzdata
WORKDIR /app
COPY --from=builder /app/rpc .
COPY --from=builder /app/service/user/rpc/etc /app/etc
COPY --from=builder /bin/grpc_health_probe /bin/grpc_health_probe
RUN adduser -D -g '' appuser && chown -R appuser /app
USER appuser
EXPOSE 9000
CMD ["./rpc", "-f", "etc/user.yaml"]
```

### Scratch 镜像（最小化）

```dockerfile
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -installsuffix cgo -o main .

FROM scratch
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /app/main /main
EXPOSE 8080
ENTRYPOINT ["/main"]
```

---

## 前端应用 Dockerfile

### React / Ant Design Pro（静态资源 + Nginx）

```dockerfile
FROM node:20-alpine AS builder
WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN npm install -g pnpm && pnpm install --frozen-lockfile
COPY . .
RUN pnpm build

FROM nginx:alpine
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
RUN chown -R nginx:nginx /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s \
    CMD wget --no-verbose --tries=1 --spider http://localhost/ || exit 1
CMD ["nginx", "-g", "daemon off;"]
```

### Next.js（SSR / standalone 模式）

```dockerfile
FROM node:20-alpine AS base

FROM base AS deps
WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN npm install -g pnpm && pnpm install --frozen-lockfile

FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
ENV NEXT_TELEMETRY_DISABLED 1
ENV NODE_ENV production
RUN npm install -g pnpm && pnpm build

FROM base AS runner
WORKDIR /app
ENV NODE_ENV production
RUN addgroup --system --gid 1001 nodejs && adduser --system --uid 1001 nextjs
COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
USER nextjs
EXPOSE 3000
ENV PORT 3000
ENV HOSTNAME "0.0.0.0"
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
    CMD wget --no-verbose --tries=1 --spider http://localhost:3000/ || exit 1
CMD ["node", "server.js"]
```

---

## Docker Compose 开发环境

### 完整开发栈（应用 + MySQL + Redis + Etcd）

```yaml
version: '3.8'

services:
  app:
    build:
      context: .
      dockerfile: Dockerfile.dev
    ports:
      - "8080:8080"
    volumes:
      - .:/app
      - go-mod-cache:/go/pkg/mod
    environment:
      - DB_HOST=mysql
      - REDIS_HOST=redis
      - ETCD_HOSTS=etcd:2379
    depends_on:
      mysql:
        condition: service_healthy
      redis:
        condition: service_started
    networks:
      - app-network

  mysql:
    image: mysql:8.0
    environment:
      MYSQL_ROOT_PASSWORD: root
      MYSQL_DATABASE: app
    volumes:
      - mysql_data:/var/lib/mysql
      - ./init.sql:/docker-entrypoint-initdb.d/init.sql
    ports:
      - "3306:3306"
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:
      - app-network

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    networks:
      - app-network

  etcd:
    image: bitnami/etcd:3.5
    environment:
      - ALLOW_NONE_AUTHENTICATION=yes
    ports:
      - "2379:2379"
    networks:
      - app-network

volumes:
  mysql_data:
  redis_data:
  go-mod-cache:

networks:
  app-network:
    driver: bridge
```

### 热重载开发 Dockerfile

```dockerfile
# Dockerfile.dev
FROM golang:1.22
WORKDIR /app
RUN go install github.com/air-verse/air@latest
COPY go.mod go.sum ./
RUN go mod download
CMD ["air", "-c", ".air.toml"]
```

---

## 镜像优化

### 层缓存优化

```dockerfile
# ❌ 错误：每次代码变更都重新下载依赖
COPY . .
RUN go mod download
RUN go build -o main .

# ✅ 正确：依赖单独层，充分利用缓存
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN go build -o main .
```

### 安全最佳实践

```dockerfile
# 1. 非 root 用户（红线 #2）
RUN adduser -D -g '' appuser
USER appuser

# 2. 只读文件系统
# docker run --read-only ...

# 3. 限制资源
# docker run --memory=512m --cpus=0.5 ...

# 4. 扫描漏洞
# docker scout cves myimage:latest
# trivy image myimage:latest

# 5. 使用 .dockerignore
```

### .dockerignore 推荐内容

```
.git
.gitignore
.env*
*.md
Dockerfile*
docker-compose*
node_modules
vendor
.idea
.vscode
*.log
tmp/
dist/
build/
coverage/
```

---

## Nginx 配置（SPA 应用容器）

```nginx
server {
    listen 80;
    server_name _;
    root /usr/share/nginx/html;
    index index.html;

    gzip on;
    gzip_vary on;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml;
    gzip_min_length 1000;

    # SPA 路由
    location / {
        try_files $uri $uri/ /index.html;
    }

    # API 代理
    location /api/ {
        proxy_pass http://api-gateway:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # 静态资源长期缓存
    location ~* \.(js|css|png|jpg|jpeg|ico|svg|woff|woff2|ttf|eot)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    # 安全头
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;
}
```

---

## BuildKit 高级特性

### 缓存挂载（加速依赖下载）

```dockerfile
# syntax=docker/dockerfile:1.4
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./

RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY . .
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -o main .
```

### Secret 挂载（构建期 secret 不入镜像层 — 红线 #3 合规手段）

```dockerfile
# syntax=docker/dockerfile:1.4
FROM alpine
RUN --mount=type=secret,id=aws_creds,target=/root/.aws/credentials \
    aws s3 cp s3://bucket/file /app/

# 构建命令：
# docker build --secret id=aws_creds,src=$HOME/.aws/credentials .
```

---

## 镜像构建命令模板

```bash
# 构建（带版本 tag — 红线 #1）
docker build -t myapp:v1.2.3 .
docker build -t myapp:$(git rev-parse --short HEAD) .

# 多平台（buildx）
docker buildx build --platform linux/amd64,linux/arm64 -t myapp:v1.2.3 --push .

# 加 build arg
docker build --build-arg VERSION=v1.2.3 -t myapp:v1.2.3 .

# 安全扫描（CVE 检测）
trivy image myapp:v1.2.3
docker scout cves myapp:v1.2.3
```

## 镜像大小参考

| 应用类型 | 合理大小 | 超出说明 |
|---|---|---|
| Go scratch | < 10MB | 静态编译完全可达 |
| Go alpine | < 30MB | 含 ca-certs / tzdata |
| Node Next.js standalone | < 200MB | 含 node 运行时 |
| 前端 Nginx + dist | < 50MB | 仅静态资源 |
