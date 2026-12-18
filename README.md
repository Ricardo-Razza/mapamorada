# Mapa Morada

Portal imobiliário de Imbé (RS) em que a busca acontece em um mapa 3D da cidade. É um projeto de aprendizado que será oferecido à venda.

## A ideia

- **Quem busca imóvel** usa de graça: encontra casas e apartamentos no mapa, vê o preço em cada pin e entra no tour virtual.
- **Imobiliárias e corretores** pagam assinatura, contratada diretamente com o dono do sistema: cadastram imóveis, acompanham visitas e respondem contatos em um painel.
- Um único portal por cidade, começando por Imbé e crescendo para as cidades vizinhas.

## Regras do projeto

1. Tudo em português: nomes de classes, tabelas e endpoints, interface, documentos e diagramas do Excalidraw.
2. Sem dados da Prefeitura de Imbé por enquanto. Fontes externas (OpenStreetMap, IBGE, Overture) são permitidas.
3. Tudo que a IA desenvolver é explicado no `PROJETO.md` e neste README: o que é, de onde veio, como funciona e como implementar.
4. Cada alteração no projeto é registrada no segundo cérebro (Obsidian), na mesma entrega.

## Decisões de produto (18/12/2026)

| Tema | Decisão |
|---|---|
| Origem dos imóveis | Cadastro manual no início. A arquitetura já nasce preparada para importação futura de sistemas de imobiliárias. |
| Contas | Qualquer pessoa pode criar conta (comprador). Contas de imobiliária, corretor e administrador são criadas só pelo administrador (o dono do sistema), no painel de administração. |
| Venda | Sem autoassinatura. Todo cliente (imobiliária) passa pelo dono do sistema. Os planos ficam em aberto, pensados para escalar. |
| Fotos | Guardadas no próprio banco de dados. |
| Contato do comprador | Três canais: WhatsApp, e-mail e mensagem pelo sistema. |
| Cidades | Começa só com Imbé. Depois, cidades vizinhas e outras, uma de cada vez. |
| Tour virtual | Fica fora do primeiro MVP. |
| Nome e domínio | Nome definitivo: **Mapa Morada** (escolhido em 18/12/2026). Domínio previsto: mapamorada.com, ainda não registrado (conferir marca no INPI antes). |
| LGPD | O sistema é modelado para a LGPD desde o primeiro dia. |

### O que isso muda na arquitetura

- **Multicidade desde o início:** todo imóvel, bairro e conta pertence a uma cidade. Imbé é só a primeira linha da tabela de cidades.
- **Importação futura:** cada imóvel guarda a sua origem (manual ou nome do sistema de origem), o código dele no sistema externo e a data da última sincronização. A importação entra por uma porta própria (um "importador" por sistema), sem mexer no resto do código.
- **Papéis:** comprador, corretor, imobiliária e administrador. Comprador se cadastra sozinho. Os outros três só nascem pelo painel do administrador.
- **Fotos no banco:** reduzir e converter cada foto para WebP no envio, guardar uma miniatura separada, limitar o tamanho e o número de fotos por imóvel, e acessar tudo por uma interface de armazenamento. Assim, se o volume crescer, dá para mover as fotos para outro lugar sem reescrever o sistema.
- **Contatos:** uma tabela única de contatos com o canal usado (WhatsApp, e-mail ou sistema). O contato só aparece para a imobiliária dona do anúncio.

### LGPD no modelo de dados

- Registro de consentimento: finalidade, versão do termo aceito, data e hora.
- Base legal anotada para cada tipo de dado pessoal tratado.
- Coletar só o necessário (minimização): por exemplo, nome e um canal de contato.
- Direitos do titular: exportar os dados da pessoa e excluir ou anonimizar a conta.
- Registro de acessos (auditoria) a dados de contato.
- Prazo de retenção para contatos e contas inativas.
- Termos de uso e política de privacidade versionados, com um encarregado (DPO) definido.

## Paleta fixa

O projeto sempre segue esta paleta, em qualquer tela, imagem ou documento.

| Uso | Cor |
|---|---|
| Azul principal (ação e seleção) | `#1B74C0` |
| Azul de destaque (acento no modo escuro) | `#3B93E0` |
| Verde (status e sucesso) | `#2F7A3A` |
| Verde ilustrativo (árvores, parques, sucesso no escuro) | `#6DBE4B` |
| Fundo | `#F2F7FB` |
| Superfícies | `#FDFEFF` |
| Texto | `#12202C` |
| Modo escuro | `#0D1722` |

Azul age, verde confirma. Sem roxo, sem degradê neon, sem brilho em volta de botões.

## Identidade

- **Logo:** casinha 3D azul e branca com árvore e arbusto verdes, gerada no Tripo. Serve para marca e apresentação (logo, capa do pitch, destaque do site), não para o funcionamento do sistema.
- **Fontes:** Bricolage Grotesque (títulos), Geist (texto) e Geist Mono (preços, medidas e números).
- **Painel de referência:** painel claro com menu lateral só de ícones, gráfico de acessos, agenda do dia, funil de vendas e lista dos imóveis mais vistos, adaptado à paleta acima.
- **Direção visual:** artifact "Mapa Morada - direção visual", com 6 telas (sistema visual, busca com mapa 3D, página do imóvel, painel claro, painel escuro e painel no celular).

## Stack

| Parte | Tecnologia |
|---|---|
| Backend | Java 25 e Spring Boot |
| Frontend | Angular 22, em um único app (`mapamorada-front`, com SSR), dividido em áreas por rotas: site público e painel (`/painel`, carregado sob demanda) |
| Banco | PostgreSQL 17 com PostGIS |
| Migrações | Flyway |
| Ambiente local | Docker Compose |
| Mapa | MapLibre com OpenStreetMap e PMTiles |

## Organização do trabalho

O andamento fica no Trello: https://trello.com/b/rJi78Sj8/casa-no-mapa

As colunas são Backlog, A fazer, Fazendo agora (máximo 3) e Feito. As etiquetas marcam a fase: Design, Banco e infra, Mapa, API, Site público, Painel, Publicação e Venda.

## Estrutura de pastas prevista

```
mapa-morada/
  README.md
  PROJETO.md          explicações do que foi desenvolvido
  docker-compose.yml  Postgres com PostGIS
  banco/              schema.sql e migrações do Flyway
  mapamorada-api/     Spring Boot (Java 25)
  identidade/         favicon e imagens da marca
  mapamorada-front/   Angular 22 com SSR (site público + painel em um só app)
  docs/               diagramas do Excalidraw (em português)
```

## Como rodar (cada pessoa no seu PC)

Cada PC tem o **próprio banco local**, criado do zero pelas mesmas migrações (`banco/migracoes`) e com os mesmos dados de teste (`banco/dados-dev`). Nada é compartilhado pela rede.

1. Abra o **Docker Desktop** e espere ficar verde.
2. Na raiz do projeto: `.\scripts\iniciar-banco.ps1` (não precisa criar `.env`; os padrões já funcionam).
3. API: `cd mapamorada-api` e `.\mvnw spring-boot:run`. O Flyway cria as tabelas e carrega os dados de teste. Teste: http://localhost:8080/api/saude
4. Front (quem for mexer nele): `cd mapamorada-front` e `npm start`, em http://localhost:4200.

Recomeçar do zero neste PC (migração nova de outra pessoa, dados bagunçados): `.\scripts\iniciar-banco.ps1 -Zerar`.
Erro "release version 25 not supported" no Maven? O `JAVA_HOME` aponta para um JDK mais antigo. Na janela atual do PowerShell: `$env:JAVA_HOME="C:\Program Files\Microsoft\jdk-25.0.5.21-hotspot"` (ajuste para o caminho do seu JDK 25).
Porta 8080 ocupada por outro programa (ex.: outro contêiner Docker)? Rode a API em outra porta: `$env:SERVER_PORT=8081` antes do `.\mvnw spring-boot:run`.
Porta 5432 ocupada por um PostgreSQL do Windows? Copie `.env.example` para `.env` e troque `BANCO_PORTA` para `5433`.

## Licença e créditos

O modelo 3D do logo foi gerado no Tripo. No plano gratuito ele é público e exige crédito (CC BY 4.0). Antes de vender o produto, usar um plano pago com uso comercial e conferir se um logo gerado por IA pode ser registrado como marca.
