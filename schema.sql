-- Votes table, created by PostgreSQL on first start
-- (mounted into /docker-entrypoint-initdb.d by docker-compose.yml).
CREATE TABLE IF NOT EXISTS votes (
    id   VARCHAR(255) PRIMARY KEY,   -- one row per voter
    vote VARCHAR(255) NOT NULL
);
