FROM node:20-alpine as build
WORKDIR /app
COPY ./web .
RUN apk add python3 make g++ && rm -rf /var/cache/apk/*
RUN CI=false yarn install --frozen-lockfile

ARG PORT
ENV PORT $PORT

ARG VITE_APP_BACKEND
ENV VITE_APP_BACKEND $VITE_APP_BACKEND

ARG VITE_APP_STAT_URL
ENV VITE_APP_STAT_URL $VITE_APP_STAT_URL

ARG VITE_APP_COUNTRY_NAME
ENV VITE_APP_COUNTRY_NAME $VITE_APP_COUNTRY_NAME

ARG VITE_APP_REGISTRY_NAME
ENV VITE_APP_REGISTRY_NAME $VITE_APP_REGISTRY_NAME

ARG VITE_APP_MAXIMUM_FILE_SIZE
ENV VITE_APP_MAXIMUM_FILE_SIZE $VITE_APP_MAXIMUM_FILE_SIZE

ARG VITE_APP_COUNTRY_FLAG_URL
ENV VITE_APP_COUNTRY_FLAG_URL $VITE_APP_COUNTRY_FLAG_URL

ARG VITE_APP_COUNTRY_CODE
ENV VITE_APP_COUNTRY_CODE $VITE_APP_COUNTRY_CODE

ARG VITE_APP_MAPBOXGL_ACCESS_TOKEN
ENV VITE_APP_MAPBOXGL_ACCESS_TOKEN $VITE_APP_MAPBOXGL_ACCESS_TOKEN

ARG VITE_APP_MAP_TYPE
ENV VITE_APP_MAP_TYPE $VITE_APP_MAP_TYPE

ARG VITE_APP_ENABLE_REGISTRATION
ENV VITE_APP_ENABLE_REGISTRATION $VITE_APP_ENABLE_REGISTRATION

# Set to "false" to hide the "Custom Build" pills that mark the Mongolia
# feasibility surfaces (web/src/Components/MockupBadge). Vite inlines this
# at build time, so changing it needs a `docker compose build web`, not
# just a restart.
ARG VITE_APP_ENABLE_MOCKUP_BADGES
ENV VITE_APP_ENABLE_MOCKUP_BADGES $VITE_APP_ENABLE_MOCKUP_BADGES

# Set to "true" to let the demo display overrides (web/src/Components/DemoOverride)
# be read from localStorage. Off by default; also inlined at build time.
ARG VITE_APP_ENABLE_DEMO_OVERRIDES
ENV VITE_APP_ENABLE_DEMO_OVERRIDES $VITE_APP_ENABLE_DEMO_OVERRIDES

# Build the app
RUN CI=false yarn build

# production environment
FROM nginx:stable-alpine
COPY --from=build /app/dist /usr/share/nginx/html
COPY ./web/docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh
COPY ./web/nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE $PORT
CMD ["nginx", "-g", "daemon off;"]
