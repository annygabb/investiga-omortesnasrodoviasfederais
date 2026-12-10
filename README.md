# Mortes nas rodovias federais têm endereço

Projeto Final de Data Science (3ª VA) · Pipeline de Dados, da limpeza à história
Engenharia de Software · UniEVANGÉLICA · Grupo 4

## Vídeo do pitch

Vídeo: https://drive.google.com/file/d/1pYpAaS3iWyE2N13txt9DrTpYalK6LeQH/view?usp=sharing

Repositório: https://github.com/annygabb/investiga-omortesnasrodoviasfederais
Slides: [`docs/pitch_slides.pdf`](docs/pitch_slides.pdf) · Resumo executivo: [`docs/resumo_executivo.pdf`](docs/resumo_executivo.pdf) · Documentação: [`docs/documentacao_projeto.pdf`](docs/documentacao_projeto.pdf)

## Integrantes

- Anny Gabrielly Gonçalves de Oliveira
- Eduardo de Oliveira Araújo
- Guilherme Miguel Pereira Oliveira
- Hugo Gabriel Cunha Alves

## Tema e pergunta-guia

Tema: acidentes nas rodovias federais registrados pela Polícia Rodoviária Federal (PRF), o mesmo dataset do trabalho de limpeza.

Pergunta-guia: Onde morrem mais pessoas por acidente nas rodovias federais, considerando população e frota? Horário e clima pesam?

Público: direção da PRF (onde e quando fiscalizar) e do DNIT (onde investir em obra).

Big Idea: para salvar vidas nas BRs, PRF e DNIT devem parar de priorizar onde há mais acidentes e concentrar obra e fiscalização nos trechos de pista simples rural onde a colisão frontal mata: é lá que estão 58% das mortes, e 4 em cada 10 delas cabem em 10% desses trechos.

![Painel final](figuras/painel_final.png)

## Principais resultados

| Hipótese | Veredito | Número |
|---|---|---|
| H1 · Considerando a frota, o risco muda de lugar | Confirmada | só 1 das 5 UFs com mais mortes absolutas está entre as 5 com mais mortes por veículo; Nordeste tem 3,4× as mortes por veículo do Sudeste |
| H2 · Pista simples rural é bem mais grave | Confirmada | 14,7 × 5,2 mortos a cada 100 acidentes (2,8× em 2025; 3,0× em 2024) |
| H3 · Colisão frontal é o tipo mais desproporcional | Confirmada | 6,5% dos acidentes e 30,8% das mortes; 84% delas na pista simples rural |
| H4 · À noite o acidente é mais grave | Confirmada | 1,86× a gravidade do dia |
| H5 · Chuva deixa o acidente mais letal | Refutada | 7,4 com chuva × 8,4 com céu claro (mortos a cada 100 acidentes) |

Recomendações: (1) DNIT: obras contra a colisão frontal nos 557 trechos de 10 km da lista [`dados/tratados/trechos_prioritarios.csv`](dados/tratados/trechos_prioritarios.csv); (2) PRF: fiscalização de ultrapassagem, velocidade e álcool à noite nesses trechos; (3) meta de 1/3 menos mortes nesses trechos em 3 anos, medida trecho a trecho.

## Fontes de dados

Todos os dados são reais e públicos. Para cada fonte registramos a página oficial e o endereço exato do arquivo baixado (cópias fiéis publicadas no GitHub, mais fáceis de baixar de forma automática); o notebook 01 confere as cópias contra os totais oficiais (ex.: a soma dos municípios do IBGE bate com o total do Brasil). O registro completo, com data da coleta e formato, está em [`dados/brutos/registro_fontes.csv`](dados/brutos/registro_fontes.csv).

| # | Fonte | Publicador | Formato | Coleta | Link oficial | Arquivo usado |
|---|---|---|---|---|---|---|
| A | Acidentes por ocorrência 2025 (`datatran2025`), fonte principal | PRF | Parquet (cópia do CSV oficial) | 29/11/2026 | [Dados abertos da PRF](https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos/dados-abertos-da-prf) | [tidyprf-dados](https://github.com/bonijoao/tidyprf-dados/releases/tag/dados-v1) |
| B | Acidentes por ocorrência 2024 (`datatran2024`) | PRF | Parquet (cópia do CSV oficial) | 29/11/2026 | [Dados abertos da PRF](https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos/dados-abertos-da-prf) | [tidyprf-dados](https://github.com/bonijoao/tidyprf-dados/releases/tag/dados-v1) |
| C | Acidentes por pessoa 2025 (`acidentes2025`) | PRF | Parquet (cópia do CSV oficial) | 29/11/2026 | [Dados abertos da PRF](https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos/dados-abertos-da-prf) | [tidyprf-dados](https://github.com/bonijoao/tidyprf-dados/releases/tag/dados-v1) |
| D | Estimativas da população por município 2024 e 2025 | IBGE | Excel (.xls original) | 01/12/2026 | [FTP do IBGE, Estimativas 2025](https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2025/) e [2024](https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2024/) | [cópia no repositório brpop](https://github.com/rfsaldanha/brpop/tree/main/data-raw/ibge) |
| E | Frota de veículos por município e tipo, mensal | Senatran (RENAVAM) | Parquet | 01/12/2026 | [Frota de veículos, Senatran](https://www.gov.br/transportes/pt-br/assuntos/transito/conteudo-Senatran/frota-de-veiculos-2025) | [painel mensal por município (via Base dos Dados)](https://github.com/pedreirajr/av_imp_tz/releases/tag/data), recorte 2024-2025 |
| F | Feriados nacionais | Lei federal | gerado em Python | 01/12/2026 | [biblioteca `holidays`](https://pypi.org/project/holidays/) | gerado em código |

Fonte principal: A (a mesma do trabalho de limpeza). Fontes novas: B, C, D, E e F, sendo D (IBGE) e E (Senatran) de publicadores diferentes da PRF.

Se o grupo tiver os CSVs oficiais da PRF, basta colocá-los em `dados/brutos/` (`datatran2025.csv` ou `.zip`, etc.): o notebook 01 usa os oficiais no lugar das cópias.

## Estrutura do repositório

```
projeto-grupo04/
├── README.md
├── requirements.txt
├── dados/
│   ├── brutos/        # arquivos originais + registro_fontes.csv
│   ├── tratados/      # fato_acidentes, fato_vitimas, dim_municipio, dim_data, trechos_prioritarios
│   └── projeto.db     # banco SQLite final (gerado pelo notebook 02)
├── notebooks/
│   ├── 01_extracao_integracao.ipynb   # extração, limpeza, chaves, merges e validação
│   ├── 02_etl_sql.ipynb               # carga no SQLite, 15 consultas, view, conferência com Pandas
│   └── 03_eda_visualizacao.ipynb      # 5 perguntas e hipóteses, 9 gráficos, antes/depois, painel
├── sql/
│   └── consultas.sql  # as 15 consultas comentadas, incluindo a view final
├── figuras/           # gráficos exportados em PNG
└── docs/
    ├── dicionario_dados.md            # colunas da tabela final, tabelas e fontes
    ├── diagrama_pipeline.png          # desenho do pipeline
    ├── documentacao_projeto.pdf
    ├── pitch_slides.pdf
    ├── pitch_video.md                 # link do vídeo
    └── resumo_executivo.pdf
```

## Como rodar

No computador

```bash
git clone https://github.com/annygabb/investiga-omortesnasrodoviasfederais.git
cd investiga-omortesnasrodoviasfederais
pip install -r requirements.txt
jupyter notebook
```

Abra e rode, nesta ordem, cada notebook com Kernel → Restart & Run All:

1. `notebooks/01_extracao_integracao.ipynb` gera `dados/tratados/`, `docs/dicionario_dados.md` e `docs/diagrama_pipeline.png`;
2. `notebooks/02_etl_sql.ipynb` gera `dados/projeto.db`;
3. `notebooks/03_eda_visualizacao.ipynb` gera `figuras/` e `dados/tratados/trechos_prioritarios.csv`.

Os dados brutos já estão no repositório, então nada é baixado da internet. Cada notebook leva menos de 1 minuto.

No Google Colab

Numa célula nova no topo de cada notebook:

```python
!git clone https://github.com/annygabb/investiga-omortesnasrodoviasfederais.git
%cd investiga-omortesnasrodoviasfederais/notebooks
!pip install -q holidays xlrd
```

e depois Ambiente de execução → Executar tudo.

## Etapas e onde estão

| Conteúdo | Onde |
|---|---|
| 2 · Integração e ETL em Python | `01_extracao_integracao.ipynb`, `docs/dicionario_dados.md`, `docs/diagrama_pipeline.png` |
| 3 · ETL com SQL | `02_etl_sql.ipynb`, `sql/consultas.sql`, `dados/projeto.db` |
| 4 · EDA | `03_eda_visualizacao.ipynb`, seções 1 a 5 e 7 |
| 1 · Visualização | `03_eda_visualizacao.ipynb`, seção 6, e `figuras/` |
| 5 · Storytelling e pitch | vídeo (link acima), `docs/pitch_slides.pdf`, `docs/resumo_executivo.pdf` |
