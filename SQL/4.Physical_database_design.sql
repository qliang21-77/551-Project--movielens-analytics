-- DSCI 551 Final Project
-- MovieLens Analytics
-- Physical Database Design

USE project_551_stephanie;

-- ========================================
-- E.1 Indexes Considered
-- Check existing indexes on the ratings table
-- ========================================

SHOW INDEX FROM ratings;


-- ========================================
-- E.2 Indexes Implemented
-- ========================================

-- Create the composite index retained
-- in the final database design

CREATE INDEX idx_ratings_movie_rating
ON ratings (movieId, rating);


-- ========================================
-- E.3 Alternative Physical Design
-- ========================================

-- Create the temporary composite index
-- for rating-based filtering and sorting

CREATE INDEX idx_ratings_rating_movie
ON ratings (rating, movieId);


-- Remove the temporary experimental index
-- after performance testing

DROP INDEX idx_ratings_rating_movie
ON ratings;


-- ========================================
-- E.4 Final Index Configuration
-- Verify the indexes retained in the database
-- ========================================

SHOW INDEX FROM ratings;