FROM nginx:alpine

COPY html/ /usr/share/nginx/html/
COPY default.conf.template /etc/nginx/templates/default.conf.template

ENV API_HOST=localhost
ENV API_PORT=8080

EXPOSE 80
