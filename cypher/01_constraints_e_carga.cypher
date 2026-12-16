// 1. Constraints
CREATE CONSTRAINT user_id IF NOT EXISTS FOR (u:User) REQUIRE u.id IS UNIQUE;
CREATE CONSTRAINT music_mbid IF NOT EXISTS FOR (m:Music) REQUIRE m.recording_mbid IS UNIQUE;
CREATE CONSTRAINT artist_mbid IF NOT EXISTS FOR (a:Artist) REQUIRE a.artista_mbid IS UNIQUE;
CREATE CONSTRAINT genre_name IF NOT EXISTS FOR (g:Genre) REQUIRE g.genre IS UNIQUE;
CREATE CONSTRAINT tag_name IF NOT EXISTS FOR (t:Tag) REQUIRE t.tag IS UNIQUE;

// 2. Carregar Music
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Ana5Rosa/Algoritmo-de-Recomendacao-de-Musicas-com-Base-em-Grafos/main/dataset/musics.csv' AS row
MERGE (m:Music {recording_mbid: row.recording_mbid})
SET m.release_mbid = row.release_mbid,
    m.title = row.title,
    m.disambiguation = row.disambiguation,
    m.first_release_date = row.first_release_date,
    m.rating = CASE WHEN row.rating <> '' AND row.rating IS NOT NULL THEN toFloat(row.rating) ELSE null END;

// 3. Carregar Artist e (:Type)-[:CATEGORIZES]->(:Artist)
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Ana5Rosa/Algoritmo-de-Recomendacao-de-Musicas-com-Base-em-Grafos/main/dataset/artists.csv' AS row
MERGE (a:Artist {artista_mbid: row.artista_mbid})
SET a.name = row.name,
    a.country = row.country,
    a.area = row.area,
    a.life_span = row.life_span,
    a.ended = toBoolean(row.ended),
    a.rating = CASE WHEN row.rating <> '' AND row.rating IS NOT NULL THEN toFloat(row.rating) ELSE null END
MERGE (tp:Type {type: row.type, gender: coalesce(row.gender, '')})
MERGE (tp)-[:CATEGORIZES]->(a);

// 4. Conectar (:Artist)-[:PLAY]->(:Music)
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Ana5Rosa/Algoritmo-de-Recomendacao-de-Musicas-com-Base-em-Grafos/main/dataset/artist_play_music.csv' AS row
MATCH (a:Artist {artista_mbid: row.artista_mbid})
MATCH (m:Music {recording_mbid: row.recording_mbid})
MERGE (a)-[:PLAY]->(m);

// 5. Carregar Genre e (:Genre)-[:CATEGORIZES]->(:Music)
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Ana5Rosa/Algoritmo-de-Recomendacao-de-Musicas-com-Base-em-Grafos/main/dataset/genre_categorizes_music.csv' AS row
MERGE (g:Genre {genre: row.genre})
WITH g, row
MATCH (m:Music {recording_mbid: row.recording_mbid})
MERGE (g)-[:CATEGORIZES]->(m);

// 6. Carregar Tag e (:Tag)-[:TAGS]->(:Artist)
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Ana5Rosa/Algoritmo-de-Recomendacao-de-Musicas-com-Base-em-Grafos/main/dataset/tag_tags_artist.csv' AS row
MERGE (t:Tag {tag: row.tag})
WITH t, row
MATCH (a:Artist {artista_mbid: row.artista_mbid})
MERGE (t)-[:TAGS]->(a);

// 7. Carregar User e (:User)-[:LISTEN]->(:Music)
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Ana5Rosa/Algoritmo-de-Recomendacao-de-Musicas-com-Base-em-Grafos/main/dataset/user_listen_music.csv' AS row
MERGE (u:User {id: row.userId})
WITH u, row
MATCH (m:Music {recording_mbid: row.recording_mbid})
CREATE (u)-[:LISTEN {timestamp: toInteger(row.timestamp)}]->(m);