FROM nginx:alpine

# Copy production web bundle
COPY build/web /usr/share/nginx/html

# Copy Nginx configuration with SPA routing and API reverse-proxy
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
