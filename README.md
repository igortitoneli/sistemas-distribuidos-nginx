# Casos de uso de NGINX em Sistemas Distribuidos

Projeto demonstrativo para apresentar o NGINX como componente de infraestrutura em um sistema distribuido.

## Arquitetura

```text
Cliente
  |
  v
NGINX :8080
  |
  +-- /balance/ -> app1, app2, app3
  +-- /api/     -> api-service
  +-- /auth/    -> auth-service
  +-- /cached/  -> app1, app2, app3 com cache no NGINX
  +-- /limited/ -> app1, app2, app3 com rate limiting
```

## Casos de uso implementados

1. Proxy reverso

O NGINX recebe as requisicoes do cliente e encaminha para servicos internos.

Rotas:

```bash
curl http://localhost:8080/api/info
curl http://localhost:8080/auth/info
```

Conceitos demonstrados:

- Ponto unico de entrada
- Gateway de aplicacao
- Separacao entre servicos internos e acesso externo

2. Balanceamento de carga

O NGINX distribui as requisicoes entre tres instancias do mesmo backend.

Teste:

```bash
curl http://localhost:8080/balance/
curl http://localhost:8080/balance/
curl http://localhost:8080/balance/
```

Resultado esperado: as respostas alternam entre `app1`, `app2` e `app3`.

Conceitos demonstrados:

- Escalabilidade horizontal
- Distribuicao de carga
- Multiplicas replicas de um servico

3. Tolerancia a falhas

O NGINX para de encaminhar requisicoes temporariamente para uma instancia indisponivel.

Teste:

```bash
docker stop sd-app2
curl http://localhost:8080/balance/
curl http://localhost:8080/balance/
curl http://localhost:8080/balance/
```

Resultado esperado: o sistema continua respondendo usando `app1` e `app3`.

Para restaurar:

```bash
docker start sd-app2
```

Conceitos demonstrados:

- Disponibilidade
- Resiliencia
- Falha parcial

4. Cache

A rota `/cached/` encaminha para um endpoint lento, mas o NGINX guarda a resposta por 30 segundos.

Teste:

```bash
curl -i http://localhost:8080/cached/
curl -i http://localhost:8080/cached/
```

Resultado esperado:

- Primeira resposta: `X-Cache-Status: MISS`, demora cerca de 2 segundos
- Segunda resposta: `X-Cache-Status: HIT`, responde rapidamente

Conceitos demonstrados:

- Reducao de latencia
- Menos carga no backend
- Cache em camada intermediaria

5. Rate limiting

A rota `/limited/` limita a quantidade de requisicoes por cliente.

Teste:

```bash
for i in $(seq 1 20); do curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8080/limited/; done
```

Resultado esperado: algumas respostas `200` e algumas `429`, indicando bloqueio por excesso de requisicoes.

Conceitos demonstrados:

- Controle de trafego
- Protecao contra sobrecarga
- Isolamento de recursos

## Como executar

Suba o ambiente:

```bash
docker compose up --build
```

Acesse no navegador:

```text
http://localhost:8080
```

Parar tudo:

```bash
docker compose down
```

Limpar tambem o volume de cache:

```bash
docker compose down -v
```

## Testes de demonstracao

O projeto inclui um script que executa testes automatizados para cada caso de uso.

Executar todos os testes:

```bash
bash tests/demo.sh
```

O script valida:

- Proxy reverso para `/api/` e `/auth/`
- Balanceamento de carga em `/balance/`
- Tolerancia a falhas parando temporariamente `sd-app2`
- Cache em `/cached/` verificando `MISS` e `HIT`
- Rate limiting em `/limited/` verificando respostas `429`

Tambem e possivel testar contra outra URL usando `BASE_URL`:

```bash
BASE_URL=http://localhost:8080 bash tests/demo.sh
```

## Ver logs

Logs do NGINX:

```bash
docker logs sd-nginx
```

Logs de uma instancia:

```bash
docker logs sd-app1
```

## Arquivos principais

- `docker-compose.yml`: define NGINX e servicos backend
- `nginx/nginx.conf`: configuracao de proxy, upstreams, cache e rate limit
- `app/app.py`: servico Flask usado pelas replicas
- `nginx/html/index.html`: pagina inicial com resumo dos endpoints
