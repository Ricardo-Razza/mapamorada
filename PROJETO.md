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

### Ajuste do V1 antes da primeira execução (18/12/2026)

O V1 ainda não tinha rodado em nenhum banco (Docker nem estava aberto), então foi corrigido em vez de criar um V2. **Depois que o V1 rodar pela primeira vez, ele não se edita mais: qualquer mudança vira V2.** O que mudou e por quê:

- **Enums viraram `VARCHAR` com `CHECK`** (papel, canal, situação do imóvel). O Postgres tem um tipo `ENUM` próprio, mas o Hibernate sofre para ler. Com `VARCHAR` + `CHECK` o banco continua recusando valores inválidos, e no Java basta `@Enumerated(EnumType.STRING)` com `@JdbcTypeCode(SqlTypes.VARCHAR)`.
- **`imoveis`:** novas colunas `tipo` (casa, apartamento, terreno, comercial, outro), `banheiros`, `vagas` (a busca filtra por elas) e `removido_em` (exclusão lógica: o imóvel "apagado" só ganha uma data e some das consultas, o que preserva contatos e histórico). Novo índice por `imobiliaria_id`, porque a regra de dono filtra por ele.
- **`fotos_imovel`:** coluna `capa`, com índice único parcial que garante no máximo uma capa por imóvel.
- **`contatos`:** coluna `situacao` (NOVO, EM_ATENDIMENTO, RESPONDIDO), usada na fila do painel.
- **`ddl-auto: validate`** no `application.yaml`: o Hibernate não cria nem altera nada; só confere, ao subir, se as entidades batem com as tabelas. Se Eduardo errar o nome de uma coluna, a API nem sobe e a mensagem diz qual.
- **Limite de imóveis por plano** fica de fora: depende de "Definir os planos" e entra em migração própria.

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

## Um banco por PC, igual nos dois (18/12/2026)

A API roda no PC do Ricardo e no do Eduardo, cada um com o **seu** Postgres no Docker. Para os dois ficarem idênticos sem esforço:

- **Zero configuração:** o `docker-compose.yml` e o `application.yaml` têm os mesmos valores padrão (banco `mapa_morada`, usuário `morada`, senha de desenvolvimento `morada_dev`, porta 5432). O `.env` é opcional e só serve para mudar algo, como a porta. Isso é seguro porque o banco só escuta no próprio PC; em produção a senha vem do ambiente e é outra.
- **Um comando:** `.\scripts\iniciar-banco.ps1` confere se o Docker está aberto, sobe o banco e espera ficar saudável. Com `-Zerar` apaga o volume e recomeça.
- **Mesmas tabelas:** o Flyway aplica `banco/migracoes/V*.sql` ao subir a API. Quem puxar uma migração nova da `main` só precisa rodar a API de novo. Se um arquivo antigo foi editado (só acontece até o V1 ser publicado), o Flyway reclama de checksum: rode com `-Zerar`.
- **Mesmos dados de teste:** `banco/dados-dev/R__dados_de_teste.sql` é uma migração *repetível* (`R__`, sem número). Só roda no perfil `dev`, que é o padrão local (`application-dev.yaml`), e nunca em produção. Cria a imobiliária de teste de id 1 (o `ImobiliariaAtual` da API usa esse id até o login existir), os termos de teste da LGPD, três bairros e quatro imóveis de exemplo em Imbé. Por não ter número, os dois podem editar esse arquivo sem disputar `V2`, `V3`. Tudo nele usa `ON CONFLICT DO NOTHING`, então rodar duas vezes não duplica nada.
- **Regra de migração:** uma migração versionada (`V2__...`) nunca é editada depois de ir para a `main`; antes de criar uma, olhar o último número na `main` e avisar o outro.

## Estrutura de pastas

```
house-map/
├─ README.md   PROJETO.md   docker-compose.yml   .env.example   .gitignore
├─ banco/migracoes/   (V1__base.sql ...)   banco/dados-dev/ (dados de teste, só no perfil dev)
├─ scripts/           (iniciar-banco.ps1)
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

## Divisão de trabalho (18/12/2026)

Duas pessoas no mesmo Trello (https://trello.com/b/rJi78Sj8/mapa-morada). A etiqueta no cartão diz o dono: **Ricardo** ou **Eduardo**. A coluna **Backlog Eduardo** guarda as tarefas dele.

**Ricardo** (base e o que os outros usam): repositório Git e regras, ambiente rodando, login e permissões (usuários, imobiliárias), painel do administrador (só ele cria contas de cliente), banco restante e LGPD (retenção, exportação, exclusão), componente de mapa MapLibre e mapa OSM/PMTiles, todas as telas (públicas e do painel), layout e tokens, planos, deploy, domínio.
Pastas: `api/.../usuario`, `imobiliaria`, `configuracao`; TODO o front (`compartilhado/`, `nucleo/`, `publico/`, `painel/`), incluindo as telas de lista, cadastro/edição de imóvel, contatos recebidos e página do imóvel.

**Eduardo** (só a API, nenhuma tela): entidades JPA (imóvel, foto, contato), API de CRUD com DTOs, validação e situação (RASCUNHO, PUBLICADO, PAUSADO, VENDIDO, ALUGADO), regra de que a imobiliária só mexe nos próprios imóveis, upload de fotos (WebP, miniatura, limites), API de busca por área do mapa com filtros, API de contatos (WhatsApp, e-mail, sistema) com auditoria, e testes dessas partes.
Pastas: `mapamorada-api/.../imovel`, `foto`, `contato`. Não mexe no front; o Ricardo consome a API dele.

**Regras para trabalhar em dupla**
1. Uma branch por cartão; pull request revisado pelo outro; nunca commitar direto na `main`.
2. Migrações do banco: antes de criar `V2__`, `V3__`..., ver o último número na `main` e avisar o outro, para não haver dois arquivos com o mesmo número.
3. Primeiro combinar o contrato da API (rotas e DTOs) e escrever aqui embaixo; depois codar.
4. Enquanto o login do Ricardo não existe, o Eduardo usa um id de imobiliária fixo de teste, isolado em um único lugar para trocar depois.
5. Tudo que for feito é explicado neste arquivo (o que é, por que existe, como funciona) e registrado no segundo cérebro.

### Contrato da API de imóveis
(a preencher pelos dois no cartão "Combinar o contrato da API de imóveis")
