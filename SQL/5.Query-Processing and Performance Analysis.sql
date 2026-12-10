-- DSCI 551 Final Project
-- MovieLens Analytics
-- Query-Processing and Performance Analysis

USE project_551_stephanie;

-- Prerequisite: run Section E first, or ensure movieId and
-- idx_ratings_movie_rating exist and idx_ratings_rating_movie does not.
-- Run sequentially; this script changes indexes.
-- Recorded times are historical observations, not guaranteed results.
SHOW INDEX FROM ratings;
-- ========================================
-- F.1.1 Baseline using existing movieId index
-- ========================================
-- Recorded execution time: 214 ms

DROP INDEX idx_ratings_movie_rating ON ratings;

EXPLAIN ANALYZE
SELECT
    m.movieId,
    m.title,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS average_rating
FROM movies m
JOIN ratings r ON m.movieId = r.movieId
GROUP BY m.movieId, m.title
HAVING COUNT(r.rating) >= 50
ORDER BY average_rating DESC, rating_count DESC
LIMIT 10;

-- ========================================
-- F.1.2 Composite index (movieId, rating)
-- ========================================
-- Recorded execution time: 112 ms

CREATE INDEX idx_ratings_movie_rating
ON ratings (movieId, rating);

EXPLAIN ANALYZE
SELECT
    m.movieId,
    m.title,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS average_rating
FROM movies m
JOIN ratings r ON m.movieId = r.movieId
GROUP BY m.movieId, m.title
HAVING COUNT(r.rating) >= 50
ORDER BY average_rating DESC, rating_count DESC
LIMIT 10;

-- ========================================
-- F.1.3 Reversed composite index (rating, movieId)
-- ========================================
-- Recorded execution time: 195 ms

DROP INDEX idx_ratings_movie_rating ON ratings;

CREATE INDEX idx_ratings_rating_movie
ON ratings (rating, movieId);

EXPLAIN ANALYZE
SELECT
    m.movieId,
    m.title,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS average_rating
FROM movies m
JOIN ratings r ON m.movieId = r.movieId
GROUP BY m.movieId, m.title
HAVING COUNT(r.rating) >= 50
ORDER BY average_rating DESC, rating_count DESC
LIMIT 10;

-- Reset index configuration for F.2 (single-column baseline).
DROP INDEX idx_ratings_rating_movie ON ratings;
    ROUND(AVG(r.rating), 2) AS average_rating
FROM movies m
JOIN ratings r ON m.movieId = r.movieId
GROUP BY m.movieId, m.title
HAVING COUNT(r.rating) >= 50
ORDER BY average_rating DESC, rating_count DESC
LIMIT 10;

-- ========================================
-- F.2.2 Optimizer trace
-- ========================================

SET optimizer_trace = 'enabled=on';

SET optimizer_trace_max_mem_size = 1048576;
SELECT
    m.movieId,
    m.title,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS average_rating
FROM movies m
JOIN ratings r ON m.movieId = r.movieId
GROUP BY m.movieId, m.title
HAVING COUNT(r.rating) >= 50
ORDER BY average_rating DESC, rating_count DESC
LIMIT 10;
SELECT TRACE
FROM INFORMATION_SCHEMA.OPTIMIZER_TRACE;

SET optimizer_trace = 'enabled=off';

-- ========================================
-- F.2.3 Early aggregation before JOIN using a CTE
-- ========================================
-- Recorded execution time: 96.9 ms

EXPLAIN ANALYZE
WITH top_movies AS (
    SELECT
        movieId,
        COUNT(rating) AS rating_count,
        ROUND(AVG(rating), 2) AS average_rating
    FROM ratings
    GROUP BY movieId
    HAVING COUNT(rating) >= 50
    ORDER BY average_rating DESC, rating_count DESC
    LIMIT 10
)
SELECT
    tm.movieId,
    m.title,
    tm.rating_count,
    tm.average_rating
FROM top_movies tm
JOIN movies m ON tm.movieId = m.movieId
ORDER BY tm.average_rating DESC, tm.rating_count DESC;

-- ========================================
-- F.2.3 Optimizer trace
-- ========================================

SET optimizer_trace = 'enabled=on';

SET optimizer_trace_max_mem_size = 1048576;
WITH top_movies AS (
    SELECT
        movieId,
        COUNT(rating) AS rating_count,
        ROUND(AVG(rating), 2) AS average_rating
    FROM ratings
    GROUP BY movieId
    HAVING COUNT(rating) >= 50
    ORDER BY average_rating DESC, rating_count DESC
    LIMIT 10
)
SELECT
    tm.movieId,
    m.title,
    tm.rating_count,
    tm.average_rating
FROM top_movies tm
JOIN movies m ON tm.movieId = m.movieId
ORDER BY tm.average_rating DESC, tm.rating_count DESC;

SELECT TRACE
FROM INFORMATION_SCHEMA.OPTIMIZER_TRACE;

SET optimizer_trace = 'enabled=off';

-- Restore final movie-first index before F.3.
SET optimizer_trace = 'enabled=off';
CREATE INDEX idx_ratings_movie_rating ON ratings (movieId, rating);
-- ========================================
-- F.3.1 Explicit sorting without rating-first index
-- ========================================
-- Recorded execution time: 62.4 ms

SET optimizer_trace = 'enabled=on';

EXPLAIN ANALYZE
SELECT
    r.movieId,
    m.title,
    r.rating
FROM ratings r
IGNORE INDEX (idx_ratings_movie_rating)
JOIN movies m ON r.movieId = m.movieId
WHERE r.rating >= 4.5
ORDER BY r.rating DESC, r.movieId DESC
LIMIT 20;

SELECT TRACE
FROM INFORMATION_SCHEMA.OPTIMIZER_TRACE;

SET optimizer_trace = 'enabled=off';

-- ========================================
-- F.3.2 Index-provided ordering
-- ========================================
-- Recorded execution time: 2.75 ms

CREATE INDEX idx_ratings_rating_movie
ON ratings (rating, movieId);

EXPLAIN ANALYZE
SELECT
    r.movieId,
    m.title,
    r.rating
FROM ratings r
JOIN movies m ON r.movieId = m.movieId
WHERE r.rating >= 4.5
ORDER BY r.rating DESC, r.movieId DESC
LIMIT 20;

DROP INDEX idx_ratings_rating_movie ON ratings;