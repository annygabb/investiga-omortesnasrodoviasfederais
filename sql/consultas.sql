-- Projeto Final de Data Science · Grupo 4 · Acidentes nas rodovias federais
-- Banco: dados/projeto.db (SQLite >= 3.25)
-- Tabelas: fato_acidentes, fato_vitimas, dim_municipio, dim_data
--
-- Cada consulta começa com uma linha "-- [Cxx] título", seguida da pergunta que
-- ela responde e dos itens do enunciado que ela cobre. O notebook
-- 02_etl_sql.ipynb lê este arquivo e executa as consultas na ordem.


-- [C01] Qualidade 1 · valores nulos nas colunas usadas na análise
-- Pergunta: alguma coluna importante chegou vazia ao banco?
-- Cobre: consulta de qualidade de dados (nulos)
SELECT 'fato_acidentes'          AS tabela,
       COUNT(*)                  AS linhas,
       COUNT(*) - COUNT(data)    AS nulos_data,
       COUNT(*) - COUNT(hora)    AS nulos_hora,
       COUNT(*) - COUNT(km)      AS nulos_km,
       COUNT(*) - COUNT(cod_municipio) AS nulos_cod_municipio,
       COUNT(*) - COUNT(latitude) AS nulos_latitude      -- esperado: as coordenadas de 2024 (anuladas no notebook 01)
FROM fato_acidentes;


-- [C02] Qualidade 2 · duplicidades e chaves sem par
-- Pergunta: há acidente repetido? Algum acidente ou vítima ficou sem par nas dimensões?
-- Cobre: consulta de qualidade (duplicidades com GROUP BY ... HAVING e chaves sem par com LEFT JOIN ... IS NULL)
SELECT 'ids de acidente repetidos' AS checagem,
       COUNT(*)                    AS quantidade
FROM (SELECT id FROM fato_acidentes GROUP BY id HAVING COUNT(*) > 1)
UNION ALL
SELECT 'pessoas repetidas (pesid)', COUNT(*)
FROM (SELECT pesid FROM fato_vitimas GROUP BY pesid HAVING COUNT(*) > 1)
UNION ALL
SELECT 'acidentes sem município na dimensão', COUNT(*)
FROM fato_acidentes f
LEFT JOIN dim_municipio m ON m.cod_municipio = f.cod_municipio
WHERE m.cod_municipio IS NULL
UNION ALL
SELECT 'acidentes com data fora do calendário', COUNT(*)
FROM fato_acidentes f
LEFT JOIN dim_data d ON d.data = f.data
WHERE d.data IS NULL
UNION ALL
SELECT 'vítimas sem acidente (órfãs)', COUNT(*)
FROM fato_vitimas v
LEFT JOIN fato_acidentes f ON f.id = v.id
WHERE f.id IS NULL;


-- [C03] Panorama anual: o problema mudou de 2024 para 2025?
-- Pergunta: quantos acidentes e mortes por ano, e quanto variou?
-- Cobre: CTE (WITH) e função de janela (LAG)
WITH por_ano AS (
    SELECT ano,
           COUNT(*)                                    AS acidentes,
           SUM(mortos)                                 AS mortos,
           SUM(CASE WHEN mortos > 0 THEN 1 ELSE 0 END) AS acidentes_fatais
    FROM fato_acidentes
    GROUP BY ano
)
SELECT ano, acidentes, mortos, acidentes_fatais,
       ROUND(100.0 * mortos / acidentes, 2) AS mortos_por_100_acidentes,
       ROUND(100.0 * (mortos - LAG(mortos) OVER (ORDER BY ano)) / LAG(mortos) OVER (ORDER BY ano), 1) AS var_mortos_pct
FROM por_ano
ORDER BY ano;


-- [C04] Mortes por mês
-- Pergunta: há meses mais letais? O padrão de 2024 se repete em 2025?
-- Cobre: função de data (strftime) e função de janela (soma acumulada)
SELECT strftime('%Y-%m', data)                                   AS mes,
       COUNT(*)                                                  AS acidentes,
       SUM(mortos)                                               AS mortos,
       SUM(SUM(mortos)) OVER (PARTITION BY strftime('%Y', data)
                              ORDER BY strftime('%Y-%m', data))  AS mortos_acumulados_no_ano
FROM fato_acidentes
GROUP BY mes
ORDER BY mes;


-- [C05] Auditoria da chave de texto: nome da PRF x nome do IBGE
-- Pergunta: em quantos acidentes o nome do município da PRF é escrito diferente do IBGE,
--           mesmo depois de padronizar maiúsculas, espaços, apóstrofos e hífens?
--           (a PRF já escreve sem acento; nome_chave é o nome do IBGE sem acento, gerado no notebook 01)
-- Cobre: funções de texto (UPPER, TRIM, REPLACE) e JOIN
SELECT f.uf,
       f.municipio                                   AS nome_prf,
       m.nome_municipio                              AS nome_ibge,
       COUNT(*)                                      AS acidentes
FROM fato_acidentes f
JOIN dim_municipio m ON m.cod_municipio = f.cod_municipio
WHERE REPLACE(REPLACE(UPPER(TRIM(f.municipio)), '''', ''), '-', ' ') <> m.nome_chave
GROUP BY f.uf, f.municipio, m.nome_municipio
ORDER BY acidentes DESC;


-- [C06] Onde estão os acidentes e onde estão as mortes
-- Pergunta: a fatia de mortes de cada tipo de via é igual à fatia de acidentes?
-- Cobre: CASE WHEN para criar uma categoria (cenário = pista × zona) e função de janela (total com OVER ())
SELECT tipo_pista || ' · ' || CASE area_urbana WHEN 1 THEN 'urbana' ELSE 'rural' END AS cenario,
       COUNT(*)                                                       AS acidentes,
       SUM(mortos)                                                    AS mortos,
       ROUND(100.0 * COUNT(*)    / SUM(COUNT(*))    OVER (), 1)       AS pct_acidentes,
       ROUND(100.0 * SUM(mortos) / SUM(SUM(mortos)) OVER (), 1)       AS pct_mortes,
       ROUND(100.0 * SUM(mortos) / COUNT(*), 1)                       AS mortos_por_100_acidentes
FROM fato_acidentes
WHERE ano = 2025
GROUP BY cenario
ORDER BY mortos DESC;


-- [C07] Que tipo de acidente mata
-- Pergunta: qual tipo de acidente tem fatia de mortes muito maior que a fatia de acidentes?
-- Cobre: GROUP BY com HAVING (só tipos com ao menos 1% dos acidentes) e janela
SELECT tipo_acidente,
       COUNT(*)                                                     AS acidentes,
       SUM(mortos)                                                  AS mortos,
       ROUND(100.0 * SUM(mortos) / COUNT(*), 1)                     AS mortos_por_100_acidentes,
       ROUND((1.0 * SUM(mortos) / (SELECT SUM(mortos) FROM fato_acidentes WHERE ano = 2025))
           / (1.0 * COUNT(*)    / (SELECT COUNT(*)    FROM fato_acidentes WHERE ano = 2025)), 2) AS fator_letalidade
FROM fato_acidentes
WHERE ano = 2025
GROUP BY tipo_acidente
HAVING COUNT(*) >= 0.01 * (SELECT COUNT(*) FROM fato_acidentes WHERE ano = 2025)
ORDER BY fator_letalidade DESC;


-- [C08] Região × tipo de dia
-- Pergunta: a gravidade muda entre dia útil, fim de semana e feriado? E entre as regiões?
-- Cobre: JOIN entre 3 tabelas (fato_acidentes, dim_municipio, dim_data) e CASE WHEN
SELECT m.regiao,
       CASE WHEN d.janela_feriado = 1 THEN 'Janela de feriado'
            WHEN d.fim_de_semana = 1  THEN 'Fim de semana'
            ELSE 'Dia útil' END                       AS tipo_de_dia,
       COUNT(*)                                       AS acidentes,
       SUM(f.mortos)                                  AS mortos,
       ROUND(100.0 * SUM(f.mortos) / COUNT(*), 1)     AS mortos_por_100_acidentes
FROM fato_acidentes f
JOIN dim_municipio m ON m.cod_municipio = f.cod_municipio
JOIN dim_data      d ON d.data          = f.data
WHERE f.ano = 2025
GROUP BY m.regiao, tipo_de_dia
ORDER BY m.regiao, mortos_por_100_acidentes DESC;


-- [C09] UFs: mortes por habitante e por veículo (2025)
-- Pergunta: considerando população e frota, onde se morre mais nas BRs?
-- Cobre: CTE, JOIN e funções de janela (RANK)
WITH uf_base AS (                          -- denominadores: TODOS os municípios da UF, não só os com acidente
    SELECT uf,
           SUM(populacao_2025)  AS populacao,
           SUM(frota_total_2025) AS frota
    FROM dim_municipio
    GROUP BY uf
),
uf_mortes AS (
    SELECT uf, COUNT(*) AS acidentes, SUM(mortos) AS mortos
    FROM fato_acidentes
    WHERE ano = 2025
    GROUP BY uf
)
SELECT b.uf,
       a.acidentes,
       a.mortos,
       b.populacao,
       b.frota,
       ROUND(100000.0 * a.mortos / b.populacao, 2) AS mortos_por_100mil_hab,
       ROUND(10000.0  * a.mortos / b.frota, 2)     AS mortos_por_10mil_veiculos,
       RANK() OVER (ORDER BY a.mortos DESC)                       AS rank_mortes_absolutas,
       RANK() OVER (ORDER BY 1.0 * a.mortos / b.populacao DESC)   AS rank_por_habitante,
       RANK() OVER (ORDER BY 1.0 * a.mortos / b.frota DESC)       AS rank_por_veiculo
FROM uf_base b
JOIN uf_mortes a ON a.uf = b.uf
ORDER BY rank_por_veiculo;


-- [C10] Municípios com mais mortes nas BRs (2024 + 2025)
-- Pergunta: quais municípios concentram mortes, e como ficam por habitante?
-- Cobre: GROUP BY com HAVING (mínimo de 15 mortes, para a taxa não explodir em municípios pequenos) e JOIN
SELECT m.nome_municipio,
       m.uf,
       m.populacao_2025,
       COUNT(*)                                                       AS acidentes,
       SUM(f.mortos)                                                  AS mortos,
       ROUND(100000.0 * SUM(f.mortos) / 2 / m.populacao_2025, 1)      AS mortos_ano_por_100mil_hab
FROM fato_acidentes f
JOIN dim_municipio m ON m.cod_municipio = f.cod_municipio
GROUP BY m.cod_municipio
HAVING SUM(f.mortos) >= 15
ORDER BY mortos DESC
LIMIT 20;


-- [C11] Quem morre
-- Pergunta: algum tipo de usuário morre muito mais do que o seu volume de envolvidos?
-- Cobre: JOIN entre 3 tabelas (fato_vitimas, fato_acidentes, dim_municipio) e janela
SELECT v.grupo_usuario,
       COUNT(*)                                                       AS envolvidos,
       SUM(v.morreu)                                                  AS obitos,
       ROUND(100.0 * COUNT(*)      / SUM(COUNT(*))      OVER (), 1)   AS pct_envolvidos,
       ROUND(100.0 * SUM(v.morreu) / SUM(SUM(v.morreu)) OVER (), 1)   AS pct_obitos,
       ROUND(100.0 * SUM(v.morreu) / COUNT(*), 2)                     AS obitos_por_100_envolvidos,
       ROUND(100.0 * SUM(CASE WHEN m.regiao IN ('Norte', 'Nordeste') THEN v.morreu ELSE 0 END)
             / NULLIF(SUM(v.morreu), 0), 1)                           AS pct_obitos_norte_nordeste
FROM fato_vitimas v
JOIN fato_acidentes f ON f.id = v.id
JOIN dim_municipio  m ON m.cod_municipio = f.cod_municipio
WHERE v.grupo_usuario <> 'Testemunha'
GROUP BY v.grupo_usuario
ORDER BY obitos DESC;


-- [C12] O clima pesa?
-- Pergunta: acidentes com chuva são mais letais que com céu claro?
-- Cobre: CASE WHEN para agrupar as condições do tempo e janela
SELECT CASE WHEN condicao_metereologica IN ('Céu Claro', 'Sol')             THEN 'Céu claro/sol'
            WHEN condicao_metereologica IN ('Chuva', 'Garoa/Chuvisco')      THEN 'Chuva/garoa'
            WHEN condicao_metereologica = 'Nublado'                         THEN 'Nublado'
            WHEN condicao_metereologica = 'Nevoeiro/Neblina'                THEN 'Neblina'
            ELSE 'Outros/não informado' END                                 AS clima,
       COUNT(*)                                                             AS acidentes,
       SUM(mortos)                                                          AS mortos,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)                   AS pct_acidentes,
       ROUND(100.0 * SUM(mortos) / COUNT(*), 2)                             AS mortos_por_100_acidentes
FROM fato_acidentes
WHERE ano = 2025
GROUP BY clima
ORDER BY acidentes DESC;


-- [C13] Trechos críticos de 10 km em pista simples rural (2024 + 2025)
-- Pergunta: onde exatamente agir primeiro?
-- Cobre: CTE e função de janela (RANK). O km recomeça em cada UF, então o trecho é UF + BR + faixa de 10 km.
--        Ordenamos por acidentes COM MORTE (e não por total de mortos) para que um único acidente de ônibus
--        não jogue um trecho para o topo.
WITH trecho AS (
    SELECT uf, br,
           CAST(km / 10 AS INTEGER) * 10                                        AS km_inicio,
           COUNT(*)                                                             AS acidentes,
           SUM(CASE WHEN mortos > 0 THEN 1 ELSE 0 END)                          AS acidentes_fatais,
           SUM(mortos)                                                          AS mortos,
           SUM(CASE WHEN tipo_acidente = 'Colisão frontal' THEN mortos ELSE 0 END) AS mortos_colisao_frontal,
           SUM(CASE WHEN hora >= 18 OR hora <= 5 THEN mortos ELSE 0 END)        AS mortos_noite
    FROM fato_acidentes
    WHERE km IS NOT NULL AND tipo_pista = 'Simples' AND area_urbana = 0
    GROUP BY uf, br, km_inicio
)
SELECT RANK() OVER (ORDER BY acidentes_fatais DESC, mortos DESC)              AS ranking,
       'BR-' || printf('%03d', br) || '/' || uf || ' km ' || km_inicio || '-' || (km_inicio + 10) AS trecho,
       acidentes, acidentes_fatais, mortos, mortos_colisao_frontal, mortos_noite
FROM trecho
ORDER BY ranking
LIMIT 15;


-- [C14] As mortes da pista simples rural estão concentradas em poucos trechos?
-- Pergunta: que fatia das mortes cabe nos 10% de trechos mais críticos?
-- Cobre: CTE em etapas e funções de janela (ROW_NUMBER, COUNT OVER, soma acumulada)
WITH trecho AS (
    SELECT uf, br, CAST(km / 10 AS INTEGER) AS seg,
           SUM(CASE WHEN mortos > 0 THEN 1 ELSE 0 END) AS acidentes_fatais,
           SUM(mortos) AS mortos
    FROM fato_acidentes
    WHERE km IS NOT NULL AND tipo_pista = 'Simples' AND area_urbana = 0
    GROUP BY uf, br, seg
),
ordenado AS (
    SELECT mortos,
           ROW_NUMBER() OVER (ORDER BY acidentes_fatais DESC, mortos DESC)        AS posicao,
           COUNT(*)     OVER ()                                                   AS total_trechos,
           SUM(mortos)  OVER (ORDER BY acidentes_fatais DESC, mortos DESC
                              ROWS UNBOUNDED PRECEDING)                           AS mortos_acum,
           SUM(mortos)  OVER ()                                                   AS mortos_total
    FROM trecho
)
SELECT CASE WHEN posicao <= 0.01 * total_trechos THEN 'top 1%'
            WHEN posicao <= 0.05 * total_trechos THEN 'top 5%'
            WHEN posicao <= 0.10 * total_trechos THEN 'top 10%'
            WHEN posicao <= 0.20 * total_trechos THEN 'top 20%'
            ELSE 'demais' END                                    AS faixa,
       MAX(total_trechos)                                        AS trechos_com_acidente,
       MAX(posicao)                                              AS trechos_acumulados,
       ROUND(100.0 * MAX(mortos_acum) / MAX(mortos_total), 1)    AS pct_mortes_acumulado
FROM ordenado
GROUP BY faixa
ORDER BY MAX(posicao);


-- [C15] VIEW final que alimenta a EDA e os gráficos (03_eda_visualizacao.ipynb)
-- Uma linha por acidente, com população e frota do município no ano do acidente (dim_municipio),
-- feriado (dim_data), perfil das vítimas (fato_vitimas) e as categorias de negócio usadas na análise.
-- Cobre: VIEW final, JOIN entre 4 tabelas, CTE e CASE WHEN
DROP VIEW IF EXISTS vw_acidentes_analitica;
CREATE VIEW vw_acidentes_analitica AS
WITH vitimas AS (
    SELECT id,
           SUM(CASE WHEN grupo_usuario = 'Motociclista' THEN morreu ELSE 0 END) AS obitos_motociclistas,
           SUM(CASE WHEN grupo_usuario = 'Pedestre'     THEN morreu ELSE 0 END) AS obitos_pedestres
    FROM fato_vitimas
    GROUP BY id
)
SELECT f.id, f.ano, f.data, f.mes, f.hora, f.dia_semana_num,
       CASE WHEN f.hora BETWEEN 6 AND 17 THEN 'Dia (6h-17h)' ELSE 'Noite (18h-5h)' END        AS turno,
       f.periodo_dia, f.uf, m.regiao, f.cod_municipio, f.municipio, f.br, f.km,
       f.uf || '-BR' || printf('%03d', f.br) || '-km' || printf('%04d', CAST(f.km / 10 AS INTEGER) * 10) AS trecho_id,
       f.causa_acidente, f.tipo_acidente, f.condicao_metereologica,
       CASE WHEN f.condicao_metereologica IN ('Céu Claro', 'Sol')        THEN 'Céu claro/sol'
            WHEN f.condicao_metereologica IN ('Chuva', 'Garoa/Chuvisco') THEN 'Chuva/garoa'
            WHEN f.condicao_metereologica = 'Nublado'                    THEN 'Nublado'
            WHEN f.condicao_metereologica = 'Nevoeiro/Neblina'           THEN 'Neblina'
            ELSE 'Outros/não informado' END                                                   AS clima,
       f.tipo_pista,
       CASE f.area_urbana WHEN 1 THEN 'Urbana' ELSE 'Rural' END                               AS zona,
       f.tipo_pista || ' · ' || CASE f.area_urbana WHEN 1 THEN 'urbana' ELSE 'rural' END     AS cenario,
       CASE WHEN f.tipo_pista = 'Simples' AND f.area_urbana = 0 THEN 1 ELSE 0 END             AS pista_simples_rural,
       f.pessoas, f.mortos, f.feridos_graves, f.veiculos,
       CASE WHEN f.mortos > 0 THEN 1 ELSE 0 END                                               AS teve_morte,
       CASE f.ano WHEN 2024 THEN m.populacao_2024   ELSE m.populacao_2025   END               AS populacao_mun,
       CASE f.ano WHEN 2024 THEN m.frota_total_2024 ELSE m.frota_total_2025 END               AS frota_mun,
       CASE f.ano WHEN 2024 THEN m.frota_motos_2024 ELSE m.frota_motos_2025 END               AS frota_motos_mun,
       d.feriado, d.janela_feriado,
       v.obitos_motociclistas, v.obitos_pedestres
FROM fato_acidentes f
JOIN dim_municipio m ON m.cod_municipio = f.cod_municipio
JOIN dim_data      d ON d.data          = f.data
LEFT JOIN vitimas  v ON v.id            = f.id;
