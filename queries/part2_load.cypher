// Part 2: Load MovieLens data into Neo4j
// This script creates constraints, loads nodes, and creates relationships.

// -----------------------------------------------------------------------------
// 1. Clean database
// -----------------------------------------------------------------------------

MATCH (n)
DETACH DELETE n;


// -----------------------------------------------------------------------------
// 2. Create constraints
// -----------------------------------------------------------------------------

CREATE CONSTRAINT user_id_unique IF NOT EXISTS
FOR (u:User)
REQUIRE u.userId IS UNIQUE;

CREATE CONSTRAINT movie_id_unique IF NOT EXISTS
FOR (m:Movie)
REQUIRE m.movieId IS UNIQUE;

CREATE CONSTRAINT genre_name_unique IF NOT EXISTS
FOR (g:Genre)
REQUIRE g.name IS UNIQUE;

// -----------------------------------------------------------------------------
// 3. Load User nodes
// -----------------------------------------------------------------------------

LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
MERGE (u:User {userId: toInteger(row.userId)})
SET
    u.gender = row.gender,
    u.age = toInteger(row.age),
    u.occupation = toInteger(row.occupation),
    u.zipCode = row.zipCode;


// -----------------------------------------------------------------------------
// 4. Load Movie nodes
// -----------------------------------------------------------------------------

LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
MERGE (m:Movie {movieId: toInteger(row.movieId)})
SET
    m.title = row.title,
    m.year = CASE
        WHEN row.year IS NOT NULL AND row.year <> '' THEN toInteger(row.year)
        ELSE NULL
    END;

// -----------------------------------------------------------------------------
// 5. Load Genre nodes
// -----------------------------------------------------------------------------

LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
WITH split(row.genres, '|') AS genres
UNWIND genres AS genreName
MERGE (:Genre {name: genreName});


// -----------------------------------------------------------------------------
// 6. Create HAS_GENRE relationships
// -----------------------------------------------------------------------------

LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
MATCH (m:Movie {movieId: toInteger(row.movieId)})
WITH m, split(row.genres, '|') AS genres
UNWIND genres AS genreName
MATCH (g:Genre {name: genreName})
MERGE (m)-[:HAS_GENRE]->(g);

// -----------------------------------------------------------------------------
// 7. Create RATED relationships
// -----------------------------------------------------------------------------

CALL apoc.periodic.iterate(
    "
    LOAD CSV WITH HEADERS FROM 'file:///ratings.csv' AS row
    RETURN row
    ",
    "
    MATCH (u:User {userId: toInteger(row.userId)})
    MATCH (m:Movie {movieId: toInteger(row.movieId)})
    MERGE (u)-[r:RATED]->(m)
    SET
        r.rating = toInteger(row.rating),
        r.timestamp = toInteger(row.timestamp)
    ",
    {
        batchSize: 10000,
        parallel: false
    }
);

// -----------------------------------------------------------------------------
// 8. Data quality checks
// -----------------------------------------------------------------------------

MATCH (u:User)
WITH u.userId AS userId, count(*) AS count
WHERE count > 1
RETURN userId, count;

MATCH (m:Movie)
WITH m.movieId AS movieId, count(*) AS count
WHERE count > 1
RETURN movieId, count;

MATCH (g:Genre)
WITH g.name AS genreName, count(*) AS count
WHERE count > 1
RETURN genreName, count;

MATCH (u:User)-[r:RATED]->(m:Movie)
WITH u.userId AS userId, m.movieId AS movieId, count(r) AS count
WHERE count > 1
RETURN userId, movieId, count;