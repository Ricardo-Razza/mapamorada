-- V1: estrutura inicial do banco (Flyway aplica este arquivo uma única vez).
-- Tudo em português. Explicação de cada tabela no PROJETO.md.

CREATE EXTENSION IF NOT EXISTS postgis;

-- Papéis: comprador se cadastra sozinho; os outros três só o administrador cria.
CREATE TYPE papel_usuario AS ENUM ('COMPRADOR', 'CORRETOR', 'IMOBILIARIA', 'ADMINISTRADOR');
CREATE TYPE canal_contato AS ENUM ('WHATSAPP', 'EMAIL', 'SISTEMA');
CREATE TYPE situacao_imovel AS ENUM ('RASCUNHO', 'PUBLICADO', 'PAUSADO', 'VENDIDO', 'ALUGADO');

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
    papel          papel_usuario NOT NULL DEFAULT 'COMPRADOR',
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
    finalidade          TEXT NOT NULL CHECK (finalidade IN ('VENDA', 'ALUGUEL')),
    preco               NUMERIC(14,2),
    quartos             SMALLINT,
    area_m2             NUMERIC(10,2),
    situacao            situacao_imovel NOT NULL DEFAULT 'RASCUNHO',
    localizacao         GEOGRAPHY(Point, 4326),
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

-- Fotos no próprio banco (decisão do projeto). WebP + miniatura separada.
CREATE TABLE fotos_imovel (
    id         BIGSERIAL PRIMARY KEY,
    imovel_id  BIGINT NOT NULL REFERENCES imoveis(id) ON DELETE CASCADE,
    ordem      SMALLINT NOT NULL DEFAULT 0,
    tipo_mime  TEXT NOT NULL DEFAULT 'image/webp',
    conteudo   BYTEA NOT NULL,
    miniatura  BYTEA NOT NULL,
    tamanho    INTEGER NOT NULL,
    criada_em  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_fotos_imovel ON fotos_imovel (imovel_id, ordem);

-- Contatos do comprador com a imobiliária. Um canal por contato.
CREATE TABLE contatos (
    id           BIGSERIAL PRIMARY KEY,
    imovel_id    BIGINT NOT NULL REFERENCES imoveis(id),
    usuario_id   BIGINT REFERENCES usuarios(id),
    canal        canal_contato NOT NULL,
    nome         TEXT,
    email        TEXT,
    telefone     TEXT,
    mensagem     TEXT,
    criado_em    TIMESTAMPTZ NOT NULL DEFAULT now()
);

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
