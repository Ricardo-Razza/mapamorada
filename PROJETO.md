# PROJETO.md — Mapa Morada

Este arquivo explica o projeto para quem não conhece Postgres/PostGIS: o que cada parte é, por que existe, de onde veio e como usar. Toda coisa nova feita pela IA entra aqui. Visão geral e decisões: ver `README.md`.

## Regras fixas

1. Tudo em português: código (tabelas, classes, endpoints), interface, documentos e diagramas do Excalidraw.
2. Sem dados da Prefeitura de Imbé por enquanto. Fontes externas (OpenStreetMap, IBGE, Overture) podem.
3. Toda parte feita pela IA é explicada aqui: o que é, de onde veio, como funciona, como implementar.
4. Toda alteração no projeto é registrada também no segundo cérebro (Obsidian), no Trello e, quando couber, no README.
5. **Paleta fixa, sempre:** azul principal `#1B74C0`, azul de destaque `#3B93E0`, verde `#2F7A3A`, verde ilustrativo `#6DBE4B`, fundo `#F2F7FB`, superfícies `#FDFEFF`, texto `#12202C`, modo escuro `#0D1722`. Azul age (ação, seleção); verde confirma (status, sucesso). Sem roxo, sem degradê neon, sem brilho em botão.

## O que é cada coisa do banco (explicado do zero)

- **PostgreSQL** é o banco de dados: um programa que guarda tabelas (como planilhas) e responde perguntas sobre elas. Roda dentro do Docker, então não precisa instalar nada no Windows além do Docker Desktop.
- **PostGIS** é uma extensão do Postgres que ensina o banco a entender mapas: pontos (um imóvel), áreas (um bairro), distâncias ("imóveis a 500 m da praia"). Sem ele, a latitude e longitude seriam só dois números soltos.
- **Coluna `GEOGRAPHY(Point, 4326)`** guarda um ponto no mapa. 4326 é o código do sistema de coordenadas usado pelo GPS (latitude/longitude).
- **Índice `GIST`** é um "índice remissivo" para mapas. Faz a busca "o que está dentro do pedaço de mapa que o usuário vê" ser rápida mesmo com milhares de imóveis.
- **Flyway** aplica os arquivos de `banco/migracoes/` em ordem (`V1__`, `V2__`...), uma vez cada. Assim o banco do seu PC, o da VPS e o de qualquer pessoa ficam idênticos. Para mudar o banco, nunca edite um arquivo antigo: crie um novo número.
- **DBeaver** é o painel para ver e mexer no banco (como o phpMyAdmin do MySQL). Veja "Como conectar" abaixo.

## Tabelas da primeira versão (`V1__base.sql`)

| Tabela | Para que serve |
|---|---|
| `cidades` | Multicidade desde o início. Imbé é a primeira linha. Tudo pertence a uma cidade. |
| `bairros` | Bairros de cada cidade, com o contorno no mapa (vem do OpenStreetMap/IBGE depois). |
| `imobiliarias` | Os clientes que pagam. Só o administrador cria. |
| `usuarios` | Todas as contas. Campo `papel`: comprador, corretor, imobiliária ou administrador. Só o comprador se cadastra sozinho. |
| `imoveis` | Os anúncios. Têm `localizacao` (ponto no mapa) e a origem: `origem` (MANUAL ou nome do sistema externo), `codigo_externo` e `sincronizado_em`, que preparam a importação futura. |
| `fotos_imovel` | Fotos dentro do próprio banco (WebP + miniatura separada). Limites de tamanho e quantidade ficam no backend. |
| `contatos` | Contato do comprador com a imobiliária, com o canal: WhatsApp, e-mail ou sistema. |
| `versoes_termos` | Termos de uso e política de privacidade, cada versão guardada. |
| `consentimentos` | LGPD: quem aceitou o quê, em qual versão, com qual base legal e quando. |
| `auditoria_acesso_contatos` | LGPD: registro de quem abriu dados de contato. |

Ainda falta (próximos passos): prazo de retenção e rotina de exclusão/anonimização, exportação dos dados do titular, favoritos, buscas salvas, visitas, planos das imobiliárias.

**Fotos no banco:** funciona, mas o banco e os backups crescem rápido. Por isso: converter para WebP, limitar tamanho e número, guardar miniatura e acessar sempre por uma interface de armazenamento no backend, para poder mover as fotos depois sem reescrever o sistema.

## Como rodar o banco no seu PC

1. Instale o **Docker Desktop** (Windows) e abra-o.
2. Nesta pasta, copie `.env.example` para `.env` e troque a senha.
3. No terminal, na pasta do projeto: `docker compose up -d`.
4. Confira: `docker compose ps` deve mostrar `mapa-morada-banco` saudável.
5. O `V1__base.sql` será aplicado pelo Flyway quando o backend existir. Enquanto isso, para testar já: `docker compose exec -T banco psql -U morada -d mapa_morada < banco/migracoes/V1__base.sql`.

## Como conectar o painel (DBeaver)

1. Instale o DBeaver Community. Nova conexão → PostgreSQL.
2. Host `localhost`, porta `5432`, banco `mapa_morada`, usuário e senha do seu `.env`.
3. Em "Tabelas" você vê tudo; o PostGIS aparece como extensão.

Na VPS da Hostinger o caminho é o mesmo (Docker + este `docker-compose.yml`). Não abra a porta 5432 para a internet: acesse o DBeaver por túnel SSH. Passo a passo detalhado será escrito quando formos subir a VPS.

## Estrutura de pastas

```
house-map/
├─ README.md   PROJETO.md   docker-compose.yml   .env.example   .gitignore
├─ banco/migracoes/   (V1__base.sql ...)
├─ identidade/        (favicon, casinha 3D e o logo de teste "LUGARE", que não vale)
├─ mapamorada-api/    (Java 25 + Spring Boot 4 + Flyway)
├─ mapamorada-front/  (Angular 22 com SSR, um app só)
└─ docs/              (diagramas do Excalidraw, em português)
```

## Próximos passos

1. Instalar: Docker Desktop, JDK 25, Node (para o Angular 22), Git, DBeaver.
2. Subir o banco e testar o `V1__base.sql`.
3. Ligar a API no banco e testar `/api/saude`.
4. Construir as telas do `mapamorada-front` com a paleta fixa, uma área por vez (`publico/`, depois `painel/`).
5. Importar o mapa de Imbé (OpenStreetMap) para `bairros`.

## Decisão: um front só (18/12/2026)

Em vez de dois apps Angular, há **um só** (`mapamorada-front`). A separação é feita por pastas e rotas dentro dele:

```
mapamorada-front/src/app/
├─ compartilhado/   componentes usados nas duas áreas (botões, cartão de imóvel, mapa)
├─ nucleo/          login, serviços de API, proteção de rotas (guards)
├─ publico/         site público: busca com mapa, página do imóvel, conta do comprador
└─ painel/          painel: imobiliária/corretor e administrador (rota /painel, carregada sob demanda)
```

- O painel usa *lazy loading*: o código dele só é baixado quando alguém entra em `/painel`, então não pesa no site público.
- O SSR (página pronta no servidor, bom para o Google) vale para o site público. O painel não precisa dele.
- A segurança do painel vem do backend (papéis e permissões), nunca só de esconder telas no front.
- Se um dia o painel crescer muito, dá para separar em outro app sem reescrever os componentes, porque eles ficam em `compartilhado/`.

## Como rodar tudo (desenvolvimento)

1. **Banco:** na raiz, `docker compose up -d` (precisa do arquivo `.env`, copiado de `.env.example`).
2. **API:** em `mapamorada-api`, `.\mvnw spring-boot:run`. Ao subir, o Flyway lê `banco/migracoes/` e cria as tabelas. Teste: abrir http://localhost:8080/api/saude.
3. **Front:** em `mapamorada-front`, `npm start`. Abre em http://localhost:4200.

### O que foi ligado (18/12/2026)

- **`application.yaml`:** a API lê a senha e o nome do banco do `.env` da raiz, então não há senha no código. `ddl-auto: none` impede o Hibernate de mexer nas tabelas; só o Flyway muda o banco. O Flyway lê as migrações de `../banco/migracoes`.
- **`hibernate-spatial`:** dependência que faz o Java entender as colunas de mapa do PostGIS (`GEOGRAPHY`).
- **`ConfiguracaoSeguranca`:** libera todas as rotas **só para desenvolvimento**. Sem ela, o Spring Security bloqueia tudo. Vai ser trocada pelo login com papéis antes de publicar.
- **`SaudeController`:** rota `/api/saude`, só para ver se a API subiu.
- **Front:** `styles.scss` guarda a paleta fixa como variáveis CSS (`--azul`, `--verde`...), com modo escuro por `data-tema="escuro"`. `index.html` em português, com favicon e fontes. Pastas `compartilhado`, `nucleo`, `publico` e `painel` criadas dentro de `src/app`.
