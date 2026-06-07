// ============================================================================
// Part 3: Cypher queries of increasing complexity
// ============================================================================

// -----------------------------------------------------------------------------
// Query 1. Find all Thriller movies with an average rating above 4.0
// -----------------------------------------------------------------------------

MATCH
    (genre:Genre)<-[:HAS_GENRE]-(movie:Movie)<-[rating:RATED]-(:User)
WHERE
    genre.name = 'Thriller'
WITH
    movie,
    avg(rating.rating) AS averageRating,
    count(rating) AS ratingCount
WHERE
    averageRating > 4.0
RETURN
    movie.title AS movieTitle,
    movie.year AS movieYear,
    round(averageRating, 1) AS averageRating,
    ratingCount
ORDER BY
    averageRating DESC,
    ratingCount DESC;

// -----------------------------------------------------------------------------
// Query 2. Find users who gave a rating of 5 to more than 50 movies
// -----------------------------------------------------------------------------

MATCH
    (user:User)-[rating:RATED]->(movie:Movie)
WHERE
    rating.rating = 5
WITH
    user,
    count(movie) AS fiveStarMovieCount
WHERE
    fiveStarMovieCount > 50
RETURN
    user.userId AS userId,
    user.gender AS gender,
    user.age AS age,
    user.occupation AS occupation,
    user.zipCode AS zipCode,
    fiveStarMovieCount
ORDER BY
    fiveStarMovieCount DESC;

// -----------------------------------------------------------------------------
// Query 3. Find movies that both selected users rated highly
// -----------------------------------------------------------------------------

MATCH
    (user1:User {userId: 1})-[rating1:RATED]->(movie:Movie)<-[rating2:RATED]-(user2:User {userId: 2})
WHERE
    rating1.rating >= 4
    AND rating2.rating >= 4
RETURN
    user1.userId AS user1Id,
    user2.userId AS user2Id,
    movie.title AS movieTitle,
    movie.year AS movieYear,
    rating1.rating AS user1Rating,
    rating2.rating AS user2Rating
ORDER BY
    user1Rating + user2Rating DESC,
    movieTitle ASC;

// -----------------------------------------------------------------------------
// Query 4. Find genres whose movies receive consistently high ratings
// -----------------------------------------------------------------------------

MATCH
    (genre:Genre)<-[:HAS_GENRE]-(movie:Movie)<-[rating:RATED]-(:User)
WITH
    genre,
    count(DISTINCT movie) AS movieCount,
    count(rating) AS ratingCount,
    avg(rating.rating) AS averageRating
RETURN
    genre.name AS genreName,
    movieCount,
    ratingCount,
    round(averageRating, 2) AS averageRating
ORDER BY
    averageRating DESC,
    ratingCount DESC,
    genreName ASC;

// -----------------------------------------------------------------------------
// Query 5. Recommend movies based on users with similar tastes
// -----------------------------------------------------------------------------

// Step 1. Find movies highly rated by the target user
MATCH
    (targetUser:User {userId: 1})-[targetRating:RATED]->(likedMovie:Movie)
WHERE
    targetRating.rating >= 4

// Step 2. Find users who also highly rated the same movies
MATCH
    (similarUser:User)-[similarRating:RATED]->(likedMovie)
WHERE
    similarRating.rating >= 4
    AND similarUser <> targetUser
WITH
    targetUser,
    similarUser,
    count(DISTINCT likedMovie) AS sharedLikedMovies
WHERE
    sharedLikedMovies >= 3

// Step 3. Recommend highly rated movies from similar users
// that the target user has not rated yet
MATCH
    (similarUser)-[recommendationRating:RATED]->(recommendedMovie:Movie)-[:HAS_GENRE]->(recommendedGenre:Genre)
WHERE
    recommendationRating.rating >= 4
    AND NOT (targetUser)-[:RATED]->(recommendedMovie)
WITH
    recommendedMovie,
    count(DISTINCT similarUser) AS supportUsers,
    round(avg(sharedLikedMovies), 1) AS averageSharedLikedMovies,
    round(avg(recommendationRating.rating), 1) AS averageSimilarUserRating,
    collect(DISTINCT recommendedGenre.name) AS genres
RETURN
    recommendedMovie.title AS recommendedMovieTitle,
    recommendedMovie.year AS recommendedMovieYear,
    genres,
    supportUsers,
    averageSharedLikedMovies,
    averageSimilarUserRating
ORDER BY
    supportUsers DESC,
    averageSharedLikedMovies DESC,
    averageSimilarUserRating DESC,
    recommendedMovieTitle ASC
LIMIT 20;

// -----------------------------------------------------------------------------
// Query 6. Find the shortest connection path between two users through shared movies
// -----------------------------------------------------------------------------

MATCH path = shortestPath(
    (user1:User {userId: 1})-[:RATED*..6]-(user2:User {userId: 2})
)
RETURN
    length(path) AS pathLength,
    [node IN nodes(path) |
        CASE
            WHEN node:User THEN 'User ' + toString(node.userId)
            WHEN node:Movie THEN 'Movie: ' + node.title
            ELSE 'Unknown node'
        END
    ] AS pathDescription,
    [relationship IN relationships(path) | relationship.rating] AS pathRatings;