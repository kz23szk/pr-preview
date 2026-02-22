host:
  webapi: mirage.${subdomain_prefix}.${domain}
  reverse_proxy_suffix: .${subdomain_prefix}.${domain}

listen:
  http:
    - listen: 80
      target: 80
      require_auth_cookie: false

ecs:
  region: ${region}
  cluster: ${cluster}
  launch_type: FARGATE
  network_configuration:
    awsvpc_configuration:
      subnets:
%{ for subnet in subnets ~}
        - ${subnet}
%{ endfor ~}
      security_groups:
        - ${security_group}
      assign_public_ip: ENABLED

auth:
  cookie_secret: '{{ env `MIRAGE_COOKIE_SECRET` }}'
  token:
    header: x-mirage-token
    token: '{{ env `MIRAGE_TOKEN` }}'
  basic:
    username: mirage
    password: '{{ env `MIRAGE_PASSWORD` }}'
