-- DSCI 551 Final Project
-- MovieLens Analytics
-- Data Preparation and Normalization
--
-- This script documents the original data loading
-- and normalization process.
--
-- Prerequisite: All required tables must already exist
-- and be empty before running this script.
--
-- If the database has already been restored using
-- MovieLens_Database_Dump.sql, do not run this script.


-- The file paths below must be updated to match the local
-- MovieLens dataset folder on the computer running this script.
-- LOCAL INFILE must be enabled in the MySQL server and client connection.
SET FOREIGN_KEY_CHECKS = 0;

LOAD DATA LOCAL INFILE 'PATH_TO_ML_LATEST_SMALL/movies.csv'
INTO TABLE movies
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(movieId, title, genres);

LOAD DATA LOCAL INFILE 'PATH_TO_ML_LATEST_SMALL/ratings.csv'
INTO TABLE ratings
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(userId, movieId, rating, timestamp);

LOAD DATA LOCAL INFILE 'PATH_TO_ML_LATEST_SMALL/tags.csv'
INTO TABLE tags
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(userId, movieId, tag, timestamp);

LOAD DATA LOCAL INFILE 'PATH_TO_ML_LATEST_SMALL/links.csv'
INTO TABLE links
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(movieId, imdbId, tmdbId);

-- Populate User Table 
-- Users are derived from the ratings and tags datasets because
-- MovieLens does not provide a separate users.csv file.
-- UNION removes duplicate user IDs.
INSERT INTO users (userId)
SELECT userId FROM ratings
UNION
SELECT userId FROM tags;

-- The original movies.csv stores multiple genres in one pipe-separated
-- field. To normalize this information, genre names are stored separately
-- in the genres table, while movie_genres maps each movie to its genres.
--
-- The first INSERT extracts distinct genre names and populates genres.
-- The second INSERT creates the movie-to-genre relationships.
-- Movies with '(no genres listed)' are excluded from the normalized
-- genre tables, while their original genre field remains in movies.

INSERT INTO genres (genreName)
SELECT DISTINCT TRIM(REPLACE(genre, CHAR(13), ''))
FROM (
    SELECT SUBSTRING_INDEX(SUBSTRING_INDEX(genres, '|', numbers.n), '|', -1) AS genre
    FROM movies
    JOIN (
        SELECT 1 AS n UNION SELECT 2 UNION SELECT 3 UNION SELECT 4
        UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8
        UNION SELECT 9 UNION SELECT 10
    ) numbers
    ON CHAR_LENGTH(genres) - CHAR_LENGTH(REPLACE(genres, '|', '')) >= numbers.n - 1
) AS genre_list
WHERE TRIM(REPLACE(genre, CHAR(13), '')) <> '(no genres listed)';

INSERT INTO movie_genres (movieId, genreId)
SELECT m.movieId, g.genreId
FROM movies m
JOIN (
    SELECT movieId,
           TRIM(REPLACE(SUBSTRING_INDEX(SUBSTRING_INDEX(genres, '|', numbers.n), '|', -1), CHAR(13), '')) AS genreName
    FROM movies
    JOIN (
        SELECT 1 AS n UNION SELECT 2 UNION SELECT 3 UNION SELECT 4
        UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8
        UNION SELECT 9 UNION SELECT 10
    ) numbers
    ON CHAR_LENGTH(genres) - CHAR_LENGTH(REPLACE(genres, '|', '')) >= numbers.n - 1
) AS movie_genre_list ON m.movieId = movie_genre_list.movieId
JOIN genres g ON movie_genre_list.genreName = g.genreName;

SET FOREIGN_KEY_CHECKS = 1;
