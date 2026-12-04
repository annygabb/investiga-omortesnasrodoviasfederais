# Dicionário de dados

Projeto Final de Data Science · Grupo 4 · Acidentes nas rodovias federais (PRF)

## Tabela final: `vw_acidentes_analitica`

View do banco `dados/projeto.db` (criada em `sql/consultas.sql`, consulta C14) que alimenta a EDA e os gráficos. Grão: 1 linha = 1 acidente em rodovia federal, 2024 e 2025 (145.685 linhas).

| coluna | tipo | origem | descrição |
|---|---|---|---|
| `id` | INTEGER | PRF | identificador único do acidente |
| `ano` | INTEGER | PRF | ano do acidente (2024 ou 2025) |
| `data` | TEXT | PRF | data do acidente (AAAA-MM-DD) |
| `mes` | INTEGER | derivada | mês do acidente (1 a 12) |
| `hora` | INTEGER | derivada | hora do acidente (0 a 23) |
| `dia_semana_num` | INTEGER | derivada | dia da semana (0 = segunda ... 6 = domingo) |
| `turno` | TEXT | derivada | Dia (6h-17h) ou Noite (18h-5h) |
| `periodo_dia` | TEXT | derivada | madrugada, manhã, tarde ou noite |
| `uf` | TEXT | PRF | sigla da UF do acidente |
| `regiao` | TEXT | IBGE | região do município (pelo 1º dígito do código IBGE) |
| `cod_municipio` | INTEGER | IBGE | código IBGE de 7 dígitos do município do acidente |
| `municipio` | TEXT | PRF | nome do município como a PRF registra (maiúsculas) |
| `br` | INTEGER | PRF | número da rodovia federal |
| `km` | REAL | PRF | quilômetro do acidente na BR (recomeça em cada UF) |
| `trecho_id` | TEXT | derivada | UF + BR + faixa de 10 km (ex.: MG-BR381-km0430) |
| `causa_acidente` | TEXT | PRF | causa principal registrada pelo agente |
| `tipo_acidente` | TEXT | PRF | tipo do acidente (colisão frontal, saída de leito ...) |
| `condicao_metereologica` | TEXT | PRF | condição do tempo (céu claro, chuva ...) |
| `clima` | TEXT | derivada | condição do tempo agrupada: Céu claro, Nublado, Chuva/garoa, Neblina, Outros |
| `tipo_pista` | TEXT | PRF | Simples, Dupla ou Múltipla |
| `zona` | TEXT | PRF | Urbana ou Rural (de uso_solo) |
| `cenario` | TEXT | derivada | tipo de pista + zona (ex.: Simples · rural) |
| `pista_simples_rural` | INTEGER | derivada | 1 se pista simples em zona rural |
| `pessoas` | INTEGER | PRF | pessoas envolvidas |
| `mortos` | INTEGER | PRF | mortos no acidente |
| `feridos_graves` | INTEGER | PRF | feridos graves |
| `veiculos` | INTEGER | PRF | veículos envolvidos |
| `teve_morte` | INTEGER | derivada | 1 se houve ao menos um morto |
| `populacao_mun` | INTEGER | IBGE | população estimada do município no ano do acidente |
| `frota_mun` | INTEGER | Senatran | frota total do município em dezembro do ano do acidente |
| `frota_motos_mun` | INTEGER | Senatran | motos, motonetas e ciclomotores do município em dezembro |
| `feriado` | INTEGER | calendário | 1 se o dia é feriado nacional |
| `janela_feriado` | INTEGER | calendário | 1 se é feriado, véspera ou dia seguinte |
| `obitos_motociclistas` | INTEGER | PRF pessoas | mortos que eram motociclistas (só 2025) |
| `obitos_pedestres` | INTEGER | PRF pessoas | mortos que eram pedestres (só 2025) |

## Tabelas do banco

| tabela | tipo | grão | chave | linhas |
|---|---|---|---|---|
| `fato_acidentes` | fato | 1 acidente | `id` | 145.685 |
| `fato_vitimas` | fato | 1 pessoa envolvida (2025) | `pesid` (FK `id`) | 177.479 |
| `dim_municipio` | dimensão | 1 município | `cod_municipio` | 5.571 |
| `dim_data` | dimensão | 1 dia | `data` | 731 |

## Fontes

- A · PRF · acidentes por ocorrência 2025 (Parquet, coletado em 2026-11-29): oficial <https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos/dados-abertos-da-prf> · arquivo usado <https://github.com/bonijoao/tidyprf-dados/releases/download/dados-v1/datatran_2025.parquet>
- B · PRF · acidentes por ocorrência 2024 (Parquet, coletado em 2026-11-29): oficial <https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos/dados-abertos-da-prf> · arquivo usado <https://github.com/bonijoao/tidyprf-dados/releases/download/dados-v1/datatran_2024.parquet>
- C · PRF · acidentes por pessoa 2025 (Parquet, coletado em 2026-11-29): oficial <https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos/dados-abertos-da-prf> · arquivo usado <https://github.com/bonijoao/tidyprf-dados/releases/download/dados-v1/acidentes_2025.parquet>
- D · IBGE · população estimada por município 2025 (revisão 13/01/2026) (Excel, coletado em 2026-12-01): oficial <https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2025/> · arquivo usado <https://github.com/rfsaldanha/brpop/raw/main/data-raw/ibge/POP2025_20260113.xls>
- D · IBGE · população estimada por município 2024 (DOU) (Excel, coletado em 2026-12-01): oficial <https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2024/> · arquivo usado <https://github.com/rfsaldanha/brpop/raw/main/data-raw/ibge/estimativa_dou_2024.xls>
- E · Senatran · frota por município e tipo, mensal (recorte 2024-2025) (Parquet, coletado em 2026-12-01): oficial <https://www.gov.br/transportes/pt-br/assuntos/transito/conteudo-Senatran/frota-de-veiculos-2025> · arquivo usado <https://github.com/pedreirajr/av_imp_tz/releases/download/data/frota_mensal_municipio.parquet>
- F · Feriados nacionais (Lei 662/1949 e alterações) (Python, coletado em 2026-12-01): oficial <https://pypi.org/project/holidays/> · arquivo usado <https://pypi.org/project/holidays/>

## Diagrama do pipeline

![Fluxo do pipeline](diagrama_pipeline.png)
