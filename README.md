# 🎵 Indicador de Música com Neo4j & PySpark

Projeto prático desenvolvido para o desafio da trilha **Neo4j Certification** na [Digital Innovation One (DIO)](https://web.dio.me/track/neo4j-certification). O objetivo é construir um pipeline completo de Engenharia de Dados, desde a ingestão em streaming e processamento distribuído com **PySpark** até a modelagem e consulta em **banco de dados orientado a grafos (Neo4j AuraDB)**, para gerar recomendações musicais baseadas em comportamento de escuta e metadados de artistas e gêneros.

---

## 📌 Contexto do Problema e Por Que Usar Grafos?

Plataformas de streaming musical lidam com redes altamente conectadas entre usuários, faixas, artistas, gêneros e tags comunitárias. Em bancos relacionais tradicionais, responder a perguntas como *"quais músicas são ouvidas por usuários com gosto semelhante ao meu, compartilhando os mesmos gêneros ou artistas?"* exige múltiplos `JOINs` custosos que degradam conforme a profundidade das conexões aumenta.

Com o **Neo4j**, essas relações são armazenadas fisicamente como conexões diretas entre nós (*index-free adjacency*), permitindo:
- Navegar rapidamente por caminhos de recomendação colaborativa (`User -> Music <- User -> Music`) e baseada em conteúdo (`Music <- Genre -> Music` / `Artist -> Music`).
- Evoluir o esquema de forma flexível conforme novos metadados são integrados.
- Visualizar clusters de afinidade musical diretamente no Neo4j Browser / Explore.

---

## 🏗️ Arquitetura do Pipeline

1. **Ingestão em Streaming (Python):** Leitura direta via HTTP (`urllib` + `tarfile` em modo `r|*`) do dataset público **ListenBrainz MLHD+** (`mlhdplus-complete-0.tar`), extraindo uma amostra controlada de 50 históricos completos de usuários sem necessidade de baixar o arquivo bruto de 15 GB.
2. **Processamento e Agregação (PySpark):** Descompressão em lote (`zstd`), leitura dos logs tabulados (`TSV`), extração do `userId` via expressão regular no nome do arquivo e filtragem das **400 músicas mais ouvidas** com persistência intermediária em formato **Parquet**.
3. **Enriquecimento de Metadados (MusicBrainz API + PySpark):** Consulta aos endpoints `/ws/2/recording` e `/ws/2/artist` da API oficial do MusicBrainz respeitando o *rate limit*, normalização de arrays (`explode`) para gêneros, tags e créditos de artistas, e exportação dos CSVs finais.
4. **Carga e Análise no Grafo (Neo4j AuraDB):** Importação via `LOAD CSV` com `Constraints` de unicidade e execução de queries analíticas em **Cypher**.

---

## 🕸️ Modelo do Grafo (Schema)

O modelo é composto por **6 labels de nós** e **5 tipos de relacionamentos**:

![Modelo do Grafo](docs/schema-grafo.png)

### Nós e Propriedades
- **`:User`**
  - `{id}`: UUID único do ouvinte no dataset ListenBrainz MLHD+
- **`:Music`**
  - `{recording_mbid}`: Identificador único (MBID) da gravação no MusicBrainz
  - `{release_mbid}`: Identificador único (MBID) do lançamento/álbum associado à reprodução
  - `{title}`: Título oficial da faixa
  - `{disambiguation}`: Informação complementar usada para diferenciar gravações com o mesmo nome (ex.: *live*, *remix*, *remaster*)
  - `{first_release_date}`: Data em que a gravação foi lançada comercialmente pela primeira vez
  - `{rating}`: Nota média atribuída à faixa pela comunidade do MusicBrainz
- **`:Artist`**
  - `{artista_mbid}`: Identificador único (MBID) do artista no MusicBrainz
  - `{name}`: Nome oficial ou artístico
  - `{country}`: Código ISO do país de origem do artista (ex.: `US`, `GB`, `BR`)
  - `{area}`: Região, cidade ou localidade principal associada ao início de atividade do artista
  - `{life_span}`: Data de nascimento do artista ou de fundação do grupo
  - `{ended}`: Indicador booleano (`true`/`false`) que informa se o artista já encerrou as atividades ou faleceu
  - `{rating}`: Nota média atribuída ao artista pela comunidade do MusicBrainz
- **`:Genre`**
  - `{genre}`: Nome do gênero musical oficial associado à faixa (ex.: *rock*, *pop*, *electronic*)
- **`:Type`**
  - `{type}`: Categoria da entidade artística no MusicBrainz (ex.: *Person*, *Group*, *Orchestra*)
  - `{gender}`: Gênero declarado quando o artista é uma pessoa física (ex.: *Male*, *Female*, *Non-binary*)
- **`:Tag`**
  - `{tag}`: Principais tags descritivas atribuídas pela comunidade do MusicBrainz aos artistas

### Relacionamentos
- `(:User)-[:LISTEN {timestamp}]->(:Music)`
- `(:Artist)-[:PLAY]->(:Music)`
- `(:Genre)-[:CATEGORIZES]->(:Music)`
- `(:Type)-[:CATEGORIZES]->(:Artist)`
- `(:Tag)-[:TAGS]->(:Artist)`

---

## 📂 Estrutura do Repositório

```text
├── dataset/                         # Amostra dos CSVs processados prontos para carga
│   ├── users.csv
│   ├── musics.csv
│   ├── artists.csv
│   ├── user_listen_music.csv
│   ├── artist_play_music.csv
│   ├── genre_categorizes_music.csv
│   └── tag_tags_artist.csv
├── notebooks/
│   └── IndicadorMusica.ipynb        # Pipeline ETL completo em PySpark (Google Colab)
├── cypher/
│   ├── 01_constraints_e_carga.cypher  # Criação de constraints e scripts LOAD CSV
│   └── 02_queries_negocio.cypher      # Consultas analíticas e de recomendação
├── docs/                            # Diagramas e evidências visuais do Neo4j
└── README.md
