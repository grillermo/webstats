# WebStats Application Design

## Overview

WebStats is a centralized analytics platform built on Ruby on Rails that uses the Blazer gem for SQL dashboards and business intelligence across multiple client applications.

## Technical Stack

- **Ruby:** 3.4.7 (rbenv, `.ruby-version` file, hardcoded in Gemfile)
- **Rails:** 8.x
- **Database:** PostgreSQL (single schema)
- **Cache:** Solid Cache (PostgreSQL-backed)
- **Jobs:** Solid Queue (PostgreSQL-backed)
- **Analytics:** Blazer gem
- **Auth:** Devise (database_authenticatable, rememberable, validatable only)
- **Testing:** RSpec

## Database Architecture

Single PostgreSQL database per environment:
- `webstats_development`
- `webstats_test`
- `webstats_production`

All tables in one schema:
- Application tables (users)
- Solid Queue tables (jobs, processes, semaphores, etc.)
- Solid Cache tables
- Blazer tables (queries, dashboards, checks, audits)

## Authentication

Devise `User` model with minimal modules:
- `database_authenticatable`
- `rememberable`
- `validatable`

No registration, no password recovery, no confirmation. Users created via seed or Rails console.

Blazer routes gated by `authenticate :user` block.

## Blazer Configuration

Mounted at `/blazer` behind Devise auth.

`config/blazer.yml` with static data sources:
- Primary: local webstats database
- Client apps: hardcoded connection strings per environment in YAML

Audit logging enabled (`Blazer.audit = true`).

## Health Endpoint

`GET /health` — public, no authentication.

Checks:
1. **Database:** `ActiveRecord::Base.connection.execute("SELECT 1")`
2. **Outbound connectivity:** HTTP HEAD request to `https://google.com` (timeout: 5s)

Response:
- `200 OK` with JSON `{ "status": "ok", "checks": { "database": "ok", "outbound": "ok" } }`
- `503 Service Unavailable` with JSON indicating which check failed

## Background Jobs

Solid Queue with PostgreSQL backend:
- Configured in `config/solid_queue.yml`
- Migrations in primary `db/migrate/`
- `config.active_job.queue_adapter = :solid_queue`

## Caching

Solid Cache with PostgreSQL backend:
- `config.cache_store = :solid_cache_store`
- Migrations in primary `db/migrate/`

## Testing

RSpec replaces Minitest:
- `rspec-rails`, `factory_bot_rails`, `shoulda-matchers`
- Request specs for `/health`
- Model spec for `User`
- Database cleaner strategy in `rails_helper.rb`

## Git Configuration

`.gitignore` includes:
- `.DS_Store`
- `tmp/`
- `log/*.log`
- `.env*`
- `/coverage`
- `node_modules/`
- `/storage`
- `*.pid`

`.ruby-version` file: `3.4.7`

## File Structure (key files)

```
webstats/
├── .ruby-version
├── .gitignore
├── Gemfile
├── config/
│   ├── database.yml
│   ├── blazer.yml
│   ├── solid_queue.yml
│   └── routes.rb
├── app/
│   ├── controllers/
│   │   └── health_controller.rb
│   └── models/
│       └── user.rb
├── db/
│   └── migrate/
│       ├── *_create_users.rb
│       ├── *_create_solid_queue_tables.rb
│       ├── *_create_solid_cache_tables.rb
│       └── *_create_blazer_tables.rb
└── spec/
    ├── rails_helper.rb
    ├── requests/
    │   └── health_spec.rb
    └── models/
        └── user_spec.rb
```
