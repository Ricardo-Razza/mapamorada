-- Dados de TESTE, so para desenvolvimento (perfil dev). Nunca vao para producao.
-- "R__" = migracao repetivel do Flyway: roda de novo sempre que este arquivo muda, e fica depois de todas as V__.
-- Por nao ter numero, o Ricardo e o Eduardo podem editar sem brigar por V2, V3... Por isso tudo aqui e idempotente
-- (ON CONFLICT DO NOTHING): rodar duas vezes nao duplica nada. Os dois PCs ficam com os mesmos dados.

-- Imobiliaria de teste com id fixo 1: e o "ImobiliariaAtual" que a API usa ate o login existir.
INSERT INTO imobiliarias (id, cidade_id, nome, creci)
SELECT 1, id, 'Imobiliária de Teste', 'TESTE-0000' FROM cidades WHERE nome = 'Imbé' AND uf = 'RS'
ON CONFLICT (id) DO NOTHING;
-- Como o id 1 foi digitado na mao, avisa a sequencia para a proxima imobiliaria nao tentar usar o 1 de novo.
SELECT setval(pg_get_serial_sequence('imobiliarias', 'id'), (SELECT max(id) FROM imobiliarias));

-- Termos vigentes de teste: o contato do comprador precisa de uma versao de termo para registrar o aceite (LGPD).
INSERT INTO versoes_termos (tipo, versao, texto, vigente_em) VALUES
    ('TERMOS_DE_USO', 'teste-1', 'Texto de teste dos termos de uso. Substituir antes de publicar.', '2026-12-18'),
    ('POLITICA_PRIVACIDADE', 'teste-1', 'Texto de teste da política de privacidade. Substituir antes de publicar.', '2026-12-18')
ON CONFLICT (tipo, versao) DO NOTHING;

-- Bairros de Imbé, sem contorno por enquanto (o contorno vem do OSM/IBGE depois).
INSERT INTO bairros (cidade_id, nome)
SELECT id, b FROM cidades, unnest(ARRAY['Mariluz', 'Imara', 'Albatroz']) AS b
WHERE nome = 'Imbé' AND uf = 'RS'
ON CONFLICT (cidade_id, nome) DO NOTHING;

-- Imóveis de exemplo em Imbé (coordenadas aproximadas, so para ver pins no mapa). origem = 'TESTE'.
-- ST_MakePoint recebe (longitude, latitude), nessa ordem.
INSERT INTO imoveis (cidade_id, bairro_id, imobiliaria_id, titulo, descricao, finalidade, tipo, preco,
                     quartos, banheiros, vagas, area_m2, situacao, localizacao, origem, codigo_externo)
SELECT c.id,
       (SELECT id FROM bairros WHERE cidade_id = c.id AND nome = v.bairro),
       1, v.titulo, v.descricao, v.finalidade, v.tipo, v.preco,
       v.quartos, v.banheiros, v.vagas, v.area_m2, v.situacao,
       ST_SetSRID(ST_MakePoint(v.lon, v.lat), 4326)::geography, 'TESTE', v.codigo
FROM cidades c,
     (VALUES
        ('T1', 'Casa de 3 quartos perto da praia', 'Imóvel de teste.', 'VENDA',   'CASA',        780000.00, 3, 2, 2, 140.00, 'PUBLICADO', 'Mariluz',  -29.9760, -50.1290),
        ('T2', 'Apartamento de 2 quartos',          'Imóvel de teste.', 'ALUGUEL', 'APARTAMENTO',   2400.00, 2, 1, 1,  68.00, 'PUBLICADO', 'Imara',    -29.9810, -50.1250),
        ('T3', 'Terreno 12x30 a duas quadras do mar','Imóvel de teste.', 'VENDA',   'TERRENO',    210000.00, NULL, NULL, NULL, 360.00, 'PUBLICADO', 'Albatroz', -29.9690, -50.1340),
        ('T4', 'Casa em rascunho (não aparece na busca)', 'Imóvel de teste.', 'VENDA', 'CASA',    450000.00, 2, 1, 1,  90.00, 'RASCUNHO',  'Mariluz',  -29.9775, -50.1305)
     ) AS v(codigo, titulo, descricao, finalidade, tipo, preco, quartos, banheiros, vagas, area_m2, situacao, bairro, lat, lon)
WHERE c.nome = 'Imbé' AND c.uf = 'RS'
ON CONFLICT (origem, codigo_externo) DO NOTHING;
