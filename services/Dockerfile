FROM node:24-alpine AS base
WORKDIR /app

FROM base AS dependencies
COPY package*.json ./
# Reuse completed downloads if the registry drops a connection mid-response.
RUN --mount=type=cache,id=services-npm,target=/root/.npm,sharing=locked \
    for attempt in 1 2 3; do \
      npm ci --prefer-offline --no-audit --no-fund --maxsockets=8 && exit 0; \
      [ "$attempt" -lt 3 ] || exit 1; \
      sleep "$((attempt * 5))"; \
    done

FROM dependencies AS production-dependencies
RUN npm prune --omit=dev --offline --no-audit --no-fund

FROM dependencies AS builder
COPY . .

# Generate every service-owned Prisma client without touching a database.
RUN set -eux; \
    for schema in \
      prisma/schema.prisma \
      prisma/doctor/schema.prisma \
      prisma/patient/schema.prisma \
      prisma/receptionist/schema.prisma \
      prisma/catalog/schema.prisma \
      prisma/appointment/schema.prisma \
      prisma/billing/schema.prisma \
      prisma/medical-record/schema.prisma \
      prisma/queue/schema.prisma \
      prisma/document/schema.prisma \
      prisma/prescription/schema.prisma \
      prisma/treatment-plan/schema.prisma \
      prisma/notification/schema.prisma \
      prisma/audit-log/schema.prisma \
      prisma/reporting/schema.prisma \
      prisma/consultation/schema.prisma; \
    do npx prisma generate --schema "$schema"; done

FROM builder AS migrator
ENV PRISMA_SCHEMA=prisma/schema.prisma
CMD ["sh", "-c", "exec npx prisma migrate deploy --schema $PRISMA_SCHEMA"]

FROM builder AS compiled
ARG APP_NAME=auth-service
RUN npx nest build "$APP_NAME"

FROM base AS runner
ENV NODE_ENV=production
COPY package*.json ./
COPY --from=production-dependencies /app/node_modules ./node_modules
COPY --from=compiled /app/dist ./dist
COPY --from=builder /app/generated ./generated
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=builder /app/node_modules/@prisma ./node_modules/@prisma
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/proto ./proto
COPY --from=builder /app/assets ./assets

ARG APP_NAME=auth-service
ENV APP_NAME=$APP_NAME
EXPOSE 5003 5004 5005 5006 5007 5008 5009 5011 5012 5013 5014 5015 5016 5017 5018 5019
CMD ["sh", "-c", "exec node dist/apps/$APP_NAME/main.js"]
