# Popeye

Docker/Docker Compose project (Epitech DevOps, 2nd year): containerise and orchestrate a small multi-service voting application. Solo work, 26 February – 8 March 2024.

> Epitech students: this repository is a portfolio piece. Do not copy it for your own submission.

## Architecture

```
 browser ──> poll (Python/Flask, :5000) ──> redis <── worker (Java/Maven) ──> db (PostgreSQL) <── result (Node.js + socket.io, :5001) <── browser
```

| Service | Role | Image |
|---|---|---|
| `poll` | vote page; pushes each vote to Redis | built from `poll/Dockerfile` (python) |
| `redis` | queue of pending votes | `redis:7` |
| `worker` | moves votes from Redis to PostgreSQL | multi-stage build (Maven + Temurin 21 JRE) |
| `db` | stores votes (`schema.sql` loaded at init, healthcheck with `pg_isready`) | `postgres:16` |
| `result` | live results page | built from `result/Dockerfile` (node:20-alpine) |

My contribution is the container layer: the three Dockerfiles, `docker-compose.yml` (three isolated networks `poll-tier` / `back-tier` / `result-tier`, a named volume for the database, `depends_on` ordering, `restart: always`, a database healthcheck). The application code of the three services (Flask page, Java worker, Node results page) is, to my understanding, the base provided for the exercise (adapted from the well-known Docker example voting app); I did not write it.

## Run

```bash
docker compose up --build
# vote:    http://localhost:5000
# results: http://localhost:5001
```

## Test

```bash
tests/smoke.sh
```

Starts the stack, checks both web pages answer, posts votes and checks they reach PostgreSQL through the worker. **Status: passes** (Docker Desktop on Windows, Nov 2026, exit code 0): the poll page answers on :5000, the result page on :5001, and 4 submitted votes moved from Redis to PostgreSQL through the worker. Docker Compose warns that the top-level `version:` key is obsolete; it is harmless.

## Known limitations (kept as submitted)

- Database credentials (`USER` / `PWD`) are placeholders written in `docker-compose.yml`, not secrets handling; use env files or Docker secrets for anything real.
- `result/Dockerfile` has a `WORKDIR` pointing at my school workstation path.
- The compiled `worker/target/classes` build output is committed.
- `depends_on` only orders start-up (only `db` has a healthcheck, and the condition is not used), so services rely on `restart: always` to recover if a dependency is not ready.
- The Compose `version` key is obsolete in recent Docker Compose.
