-- DSCI 551 Final Project
-- MovieLens Analytics
-- Research Queries

USE project_551_stephanie;
-- ========================================
-- Q1: Top Rated Movies
-- Which movies have the highest average ratings among movies that have received at least 50 ratings?
-- ========================================

-- Q1 SQL code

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
-- Q2: Average Rating by Genre
-- How do average movie ratings differ across genres?
-- ========================================

-- Q2 SQL code
SELECT
    g.genreName,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS average_rating
FROM genres g
JOIN movie_genres mg ON g.genreId = mg.genreId
JOIN ratings r ON mg.movieId = r.movieId
GROUP BY g.genreId, g.genreName
HAVING COUNT(r.rating) >= 50
ORDER BY average_rating DESC, rating_count DESC;

-- ========================================
-- Q3: Genre Popularity vs. Rating
-- Do more popular genres receive higher ratings, and how does the way ratings are averaged affect the comparison?
-- ========================================

-- Q3.1 Before Normalization
--  Comparing total ratings and average ratings by genre
SELECT
    g.genreName,
    COUNT(DISTINCT mg.movieId) AS movie_count,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS average_rating
FROM genres g
JOIN movie_genres mg ON g.genreId = mg.genreId
JOIN ratings r ON mg.movieId = r.movieId
GROUP BY g.genreId, g.genreName
ORDER BY rating_count DESC;


-- Q3.2 After Normalization
-- Comparing weighted average ratings and movie-level average ratings
WITH movie_stats AS (
    SELECT
        m.movieId,
        COUNT(r.rating) AS rating_count,
        SUM(r.rating) AS total_rating_score,
        AVG(r.rating) AS movie_avg_rating
    FROM movies m
    LEFT JOIN ratings r ON m.movieId = r.movieId
    GROUP BY m.movieId
)
SELECT
    g.genreName,
    COUNT(ms.movieId) AS movie_count,
    SUM(ms.rating_count) AS total_ratings,
    ROUND(AVG(ms.rating_count), 2)
        AS avg_ratings_received_per_movie,
    ROUND(SUM(ms.total_rating_score) /
          NULLIF(SUM(ms.rating_count), 0), 2)
        AS weighted_avg_rating,
    ROUND(AVG(ms.movie_avg_rating), 2)
        AS movie_level_avg_rating
FROM genres g
JOIN movie_genres mg ON g.genreId = mg.genreId
JOIN movie_stats ms ON mg.movieId = ms.movieId
GROUP BY g.genreId, g.genreName
ORDER BY total_ratings DESC;


-- ========================================
-- Q4: Genre and User Engagement
-- Which genres receive the most ratings, and how many users participate in rating movies within each genre?
-- ========================================

-- Q4 SQL code
SELECT
    g.genreName,
    COUNT(r.rating) AS rating_count,
    COUNT(DISTINCT r.userId) AS unique_users,
    ROUND(
        COUNT(DISTINCT r.userId) * 100.0 /
        (SELECT COUNT(*) FROM users), 2
    ) AS user_participation_pct
FROM genres g
JOIN movie_genres mg ON g.genreId = mg.genreId
JOIN ratings r ON mg.movieId = r.movieId
GROUP BY g.genreId, g.genreName
ORDER BY rating_count DESC;


-- ========================================
-- Q5: Release Period vs. Rating
-- How do movie ratings differ across release decades?
-- ========================================

-- Q5 SQL code
WITH movie_stats AS (
    SELECT
        m.movieId,
        FLOOR(
            CAST(SUBSTRING(m.title, -5, 4) AS UNSIGNED) / 10
        ) * 10 AS decade,
        COUNT(r.rating) AS rating_count,
        AVG(r.rating) AS movie_avg_rating
    FROM movies m
    JOIN ratings r ON m.movieId = r.movieId
    WHERE m.title REGEXP '[(][0-9]{4}[)]$'
    GROUP BY m.movieId, m.title
)
SELECT
    CONCAT(decade, '-', decade + 9) AS release_year_range,
    COUNT(*) AS movie_count,
    SUM(rating_count) AS total_ratings,
    ROUND(AVG(movie_avg_rating), 2) AS movie_level_avg_rating
FROM movie_stats
GROUP BY decade
ORDER BY decade;


-- ========================================
-- Q6: Favorite Genre by User
-- What is each user's most frequently rated genre among movies they rated at least 4.0?
-- ========================================

-- Q6 SQL code
WITH user_genre_ratings AS (
    SELECT
        r.userId,
        g.genreName,
        COUNT(*) AS favorite_count
    FROM ratings r
    JOIN movie_genres mg ON r.movieId = mg.movieId
    JOIN genres g ON mg.genreId = g.genreId
    WHERE r.rating >= 4.0
    GROUP BY r.userId, g.genreId, g.genreName
),
ranked_genres AS (
    SELECT
        userId,
        genreName,
        favorite_count,
        RANK() OVER (
            PARTITION BY userId
            ORDER BY favorite_count DESC
        ) AS genre_rank
    FROM user_genre_ratings
)
SELECT
    userId,
    genreName,
    favorite_count
FROM ranked_genres
WHERE genre_rank = 1
ORDER BY favorite_count DESC, userId, genreName
LIMIT 10;


