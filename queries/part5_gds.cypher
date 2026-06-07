// ============================================================================
// Part 5: Graph Data Science algorithms
// ============================================================================


// -----------------------------------------------------------------------------
// 5.1 PageRank on a movie co-rating graph
// -----------------------------------------------------------------------------

// Clean up previous temporary movie-to-movie relationships if the script is rerun
MATCH ()-[coRated:CO_RATED]-()
DELETE coRated;


// Step 1. Materialize movie-to-movie relationships through shared high ratings
MATCH
    (movie1:Movie)<-[rating1:RATED]-(user:User)-[rating2:RATED]->(movie2:Movie)
WHERE
    rating1.rating >= 4
    AND rating2.rating >= 4
    AND id(movie1) < id(movie2)
WITH
    movie1,
    movie2,
    count(user) AS weight
WHERE
    weight >= 20
WITH
    movie1,
    movie2,
    weight
ORDER BY
    weight DESC
LIMIT 50000
MERGE (movie1)-[coRated:CO_RATED]->(movie2)
SET
    coRated.weight = weight;

// Step 2. Drop the previous movie projection if it already exists
CALL gds.graph.drop('movieGraph', false)
YIELD graphName;


// Step 3. Create an in-memory movie graph projection
CALL gds.graph.project(
    'movieGraph',
    'Movie',
    {
        CO_RATED: {
            orientation: 'UNDIRECTED',
            properties: 'weight'
        }
    }
)
YIELD
    graphName,
    nodeCount,
    relationshipCount;

// Step 4. Run PageRank on the movie graph
CALL gds.pageRank.stream(
    'movieGraph',
    {
        relationshipWeightProperty: 'weight'
    }
)
YIELD
    nodeId,
    score
RETURN
    gds.util.asNode(nodeId).movieId AS movieId,
    gds.util.asNode(nodeId).title AS movieTitle,
    gds.util.asNode(nodeId).year AS movieYear,
    round(score, 4) AS pageRankScore
ORDER BY
    pageRankScore DESC
LIMIT 20;

// -----------------------------------------------------------------------------
// 5.2 Louvain community detection on a user similarity graph
// -----------------------------------------------------------------------------

// Clean up previous temporary user-to-user relationships if the script is rerun
MATCH ()-[similar:SIMILAR]-()
DELETE similar;


// Step 1. Materialize user-to-user similarity relationships through shared high-rated movies
CALL apoc.periodic.iterate(
    "
    MATCH (movie:Movie)<-[rating:RATED]-(user:User)
    WHERE rating.rating >= 4
    WITH movie, collect(user) AS users
    WHERE size(users) >= 2 AND size(users) <= 200
    RETURN users
    ",
    "
    UNWIND users AS user1
    UNWIND users AS user2
    WITH user1, user2
    WHERE id(user1) < id(user2)
    MERGE (user1)-[similar:SIMILAR]->(user2)
    ON CREATE SET similar.weight = 1
    ON MATCH SET similar.weight = similar.weight + 1
    ",
    {
        batchSize: 10,
        parallel: false
    }
);

// Step 2. Remove weak user similarity relationships
CALL apoc.periodic.iterate(
    "
    MATCH ()-[similar:SIMILAR]->()
    WHERE similar.weight < 10
    RETURN similar
    ",
    "
    DELETE similar
    ",
    {
        batchSize: 10000,
        parallel: false
    }
);


// Step 3. Add cost property for Dijkstra
CALL apoc.periodic.iterate(
    "
    MATCH ()-[similar:SIMILAR]->()
    RETURN similar
    ",
    "
    SET similar.cost = 1.0 / toFloat(similar.weight)
    ",
    {
        batchSize: 10000,
        parallel: false
    }
);

// Step 4. Drop the previous user similarity projection if it already exists
CALL gds.graph.drop('userSimilarity', false)
YIELD graphName;


// Step 5. Create an in-memory user similarity graph projection
CALL gds.graph.project(
    'userSimilarity',
    'User',
    {
        SIMILAR: {
            orientation: 'UNDIRECTED',
            properties: ['weight', 'cost']
        }
    }
)
YIELD
    graphName,
    nodeCount,
    relationshipCount;

// Step 6. Run Louvain community detection
CALL gds.louvain.stream(
    'userSimilarity',
    {
        relationshipWeightProperty: 'weight'
    }
)
YIELD
    nodeId,
    communityId
WITH
    communityId,
    collect(gds.util.asNode(nodeId).userId) AS users,
    count(*) AS communitySize
RETURN
    communityId,
    communitySize,
    users[0..10] AS sampleUsers
ORDER BY
    communitySize DESC
LIMIT 10;

// Step 7. Analyze top genres for the largest Louvain communities
CALL gds.louvain.stream(
    'userSimilarity',
    {
        relationshipWeightProperty: 'weight'
    }
)
YIELD
    nodeId,
    communityId
WITH
    communityId,
    collect(gds.util.asNode(nodeId)) AS communityUsers,
    count(*) AS communitySize
ORDER BY
    communitySize DESC
LIMIT 4

UNWIND communityUsers AS user
MATCH
    (user)-[rating:RATED]->(movie:Movie)-[:HAS_GENRE]->(genre:Genre)
WHERE
    rating.rating >= 4
WITH
    communityId,
    communitySize,
    genre,
    count(rating) AS highRatingCount
ORDER BY
    communityId,
    highRatingCount DESC
WITH
    communityId,
    communitySize,
    collect({
        genre: genre.name,
        highRatingCount: highRatingCount
    })[..3] AS topGenres
RETURN
    communityId,
    communitySize,
    topGenres
ORDER BY
    communitySize DESC;

// -----------------------------------------------------------------------------
// 5.3 Dijkstra shortest path between users on the similarity graph
// -----------------------------------------------------------------------------

MATCH
    (source:User {userId: 4169}),
    (target:User {userId: 4277})
CALL gds.shortestPath.dijkstra.stream(
    'userSimilarity',
    {
        sourceNode: source,
        targetNode: target,
        relationshipWeightProperty: 'cost'
    }
)
YIELD
    index,
    sourceNode,
    targetNode,
    totalCost,
    nodeIds,
    costs
RETURN
    index,
    gds.util.asNode(sourceNode).userId AS sourceUserId,
    gds.util.asNode(targetNode).userId AS targetUserId,
    round(totalCost, 4) AS totalCost,
    [nodeId IN nodeIds | gds.util.asNode(nodeId).userId] AS userPath,
    [cost IN costs | round(cost, 4)] AS stepCosts;