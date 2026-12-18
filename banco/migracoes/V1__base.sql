-- V1: estrutura inicial do banco (Flyway aplica este arquivo uma única vez).
-- Tudo em português. Explicação de cada tabela no PROJETO.md.

CREATE EXTENSION IF NOT EXISTS postgis;

-- Enums do Java ficam como VARCHAR com CHECK (padrão dos meus projetos): evita o tipo ENUM
-- nativo do Postgres, que dá trabalho no Hibernate. No Java: @Enumerated(STRING) + @JdbcTypeCode(SqlTypes.VARCHAR).
-- Papéis: comprador se cadastra sozinho; os outros três só o administrador cria.

-- Multicidade: tudo pertence a uma cidade. Imbé é a primeira linha.
CREATE TABLE cidades (
    id          BIGSERIAL PRIMARY KEY,
    nome        TEXT NOT NULL,
    uf          CHAR(2) NOT NULL,
    codigo_ibge INTEGER UNIQUE,
    centro      GEOGRAPHY(Point, 4326),
    ativa       BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (nome, uf)
);

CREATE TABLE bairros (
    id        BIGSERIAL PRIMARY KEY,
    cidade_id BIGINT NOT NULL REFERENCES cidades(id),
    nome      TEXT NOT NULL,
    limite    GEOGRAPHY(MultiPolygon, 4326),
    UNIQUE (cidade_id, nome)
);

CREATE TABLE imobiliarias (
    id        BIGSERIAL PRIMARY KEY,
    cidade_id BIGINT NOT NULL REFERENCES cidades(id),
    nome      TEXT NOT NULL,
    creci     TEXT,
    ativa     BOOLEAN NOT NULL DEFAULT TRUE,
    criada_em TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE usuarios (
    id             BIGSERIAL PRIMARY KEY,
    papel          VARCHAR(20) NOT NULL DEFAULT 'COMPRADOR'
                   CHECK (papel IN ('COMPRADOR', 'CORRETOR', 'IMOBILIARIA', 'ADMINISTRADOR')),
    imobiliaria_id BIGINT REFERENCES imobiliarias(id),
    nome           TEXT NOT NULL,
    email          TEXT NOT NULL UNIQUE,
    telefone       TEXT,
    senha_hash     TEXT NOT NULL,
    criado_por     BIGINT REFERENCES usuarios(id),  -- quem criou (administrador, nas contas de cliente)
    ativo          BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
    anonimizado_em TIMESTAMPTZ                      -- LGPD: conta excluída/anonimizada
);

CREATE TABLE imoveis (
    id                  BIGSERIAL PRIMARY KEY,
    cidade_id           BIGINT NOT NULL REFERENCES cidades(id),
    bairro_id           BIGINT REFERENCES bairros(id),
    imobiliaria_id      BIGINT NOT NULL REFERENCES imobiliarias(id),
    titulo              TEXT NOT NULL,
    descricao           TEXT,
    finalidade          VARCHAR(10) NOT NULL CHECK (finalidade IN ('VENDA', 'ALUGUEL')),
    tipo                VARCHAR(20) NOT NULL DEFAULT 'CASA'
                        CHECK (tipo IN ('CASA', 'APARTAMENTO', 'TERRENO', 'COMERCIAL', 'OUTRO')),
    preco               NUMERIC(14,2),
    quartos             SMALLINT,
    banheiros           SMALLINT,
    vagas               SMALLINT,
    area_m2             NUMERIC(10,2),
    situacao            VARCHAR(20) NOT NULL DEFAULT 'RASCUNHO'
                        CHECK (situacao IN ('RASCUNHO', 'PUBLICADO', 'PAUSADO', 'VENDIDO', 'ALUGADO')),
    localizacao         GEOGRAPHY(Point, 4326),
    removido_em         TIMESTAMPTZ,   -- exclusão lógica: preenchido = imóvel apagado, some de todas as consultas
    -- Origem: cadastro manual agora; importação de outros sistemas depois.
    origem              TEXT NOT NULL DEFAULT 'MANUAL',
    codigo_externo      TEXT,
    sincronizado_em     TIMESTAMPTZ,
    criado_em           TIMESTAMPTZ NOT NULL DEFAULT now(),
    atualizado_em       TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (origem, codigo_externo)
);
-- Índice espacial: faz a busca "imóveis dentro deste pedaço do mapa" ser rápida.
CREATE INDEX idx_imoveis_localizacao ON imoveis USING GIST (localizacao);
CREATE INDEX idx_imoveis_cidade_situacao ON imoveis (cidade_id, situacao);
CREATE INDEX idx_imoveis_imobiliaria ON imoveis (imobiliaria_id);

-- Fotos no próprio banco (decisão do projeto). WebP + miniatura separada.
CREATE TABLE fotos_imovel (
    id         BIGSERIAL PRIMARY KEY,
    imovel_id  BIGINT NOT NULL REFERENCES imoveis(id) ON DELETE CASCADE,
    ordem      SMALLINT NOT NULL DEFAULT 0,
    capa       BOOLEAN NOT NULL DEFAULT FALSE,
    tipo_mime  TEXT NOT NULL DEFAULT 'image/webp',
    conteudo   BYTEA NOT NULL,
    miniatura  BYTEA NOT NULL,
    tamanho    INTEGER NOT NULL,
    criada_em  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_fotos_imovel ON fotos_imovel (imovel_id, ordem);
-- No máximo uma foto de capa por imóvel.
CREATE UNIQUE INDEX uq_foto_capa_por_imovel ON fotos_imovel (imovel_id) WHERE capa;

-- Contatos do comprador com a imobiliária. Um canal por contato.
CREATE TABLE contatos (
    id           BIGSERIAL PRIMARY KEY,
    imovel_id    BIGINT NOT NULL REFERENCES imoveis(id),
    usuario_id   BIGINT REFERENCES usuarios(id),
    canal        VARCHAR(10) NOT NULL CHECK (canal IN ('WHATSAPP', 'EMAIL', 'SISTEMA')),
    situacao     VARCHAR(20) NOT NULL DEFAULT 'NOVO'
                 CHECK (situacao IN ('NOVO', 'EM_ATENDIMENTO', 'RESPONDIDO')),
    nome         TEXT,
    email        TEXT,
    telefone     TEXT,
    mensagem     TEXT,
    criado_em    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_contatos_imovel ON contatos (imovel_id, situacao);

-- LGPD ---------------------------------------------------------------
CREATE TABLE versoes_termos (
    id          BIGSERIAL PRIMARY KEY,
    tipo        TEXT NOT NULL CHECK (tipo IN ('TERMOS_DE_USO', 'POLITICA_PRIVACIDADE')),
    versao      TEXT NOT NULL,
    texto       TEXT NOT NULL,
    vigente_em  DATE NOT NULL,
    UNIQUE (tipo, versao)
);

CREATE TABLE consentimentos (
    id          BIGSERIAL PRIMARY KEY,
    usuario_id  BIGINT REFERENCES usuarios(id),
    contato_id  BIGINT REFERENCES contatos(id),
    finalidade  TEXT NOT NULL,
    termo_id    BIGINT NOT NULL REFERENCES versoes_termos(id),
    base_legal  TEXT NOT NULL,
    aceito      BOOLEAN NOT NULL,
    registrado_em TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Quem viu os dados de contato de quem, e quando.
CREATE TABLE auditoria_acesso_contatos (
    id          BIGSERIAL PRIMARY KEY,
    contato_id  BIGINT NOT NULL REFERENCES contatos(id),
    usuario_id  BIGINT NOT NULL REFERENCES usuarios(id),
    acao        TEXT NOT NULL,
    acessado_em TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Primeira cidade.
INSERT INTO cidades (nome, uf) VALUES ('Imbé', 'RS');
