// ============================================================================
// Part 4: Super-node analysis
// ============================================================================


// -----------------------------------------------------------------------------
// 1. Movies with the highest number of ratings
// -----------------------------------------------------------------------------

MATCH (movie:Movie)<-[rating:RATED]-(:User)
RETURN
    movie.movieId AS movieId,
    movie.title AS movieTitle,
    movie.year AS movieYear,
    count(rating) AS ratingCount,
    round(avg(rating.rating), 2) AS averageRating
ORDER BY
    ratingCount DESC
LIMIT 20;


// -----------------------------------------------------------------------------
// 2. Genres connected to the largest number of movies
// -----------------------------------------------------------------------------

MATCH (genre:Genre)<-[hasGenre:HAS_GENRE]-(movie:Movie)
RETURN
    genre.name AS genreName,
    count(movie) AS movieCount
ORDER BY
    movieCount DESC;


// -----------------------------------------------------------------------------
// 3. Users with the highest number of ratings
// -----------------------------------------------------------------------------

MATCH (user:User)-[rating:RATED]->(:Movie)
RETURN
    user.userId AS userId,
    user.gender AS gender,
    user.age AS age,
    user.occupation AS occupation,
    user.zipCode AS zipCode,
    count(rating) AS ratingCount,
    round(avg(rating.rating), 2) AS averageRating
ORDER BY
    ratingCount DESC
LIMIT 20;


// -----------------------------------------------------------------------------
// 4. Unified high-degree node overview
// -----------------------------------------------------------------------------

MATCH (node)
RETURN
    labels(node) AS labels,
    CASE
        WHEN node:User THEN 'User ' + toString(node.userId)
        WHEN node:Movie THEN 'Movie: ' + node.title
        WHEN node:Genre THEN 'Genre: ' + node.name
        ELSE 'Unknown node'
    END AS nodeName,
    count { (node)--() } AS degree
ORDER BY
    degree DESC
LIMIT 30;