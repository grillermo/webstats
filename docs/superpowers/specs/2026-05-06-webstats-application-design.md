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

Routes: `devise_for :users, skip: [:registrations, :passwords]`

Blazer routes gated by `authenticate :user` block.

Seed file: creates a default admin user with credentials from `ADMIN_EMAIL` and `ADMIN_PASSWORD` environment variables.

## Blazer Configuration

Mounted at `/blazer` behind Devise auth.

`config/blazer.yml` with static data sources using ERB for credentials:
- Primary: local webstats database (uses `DATABASE_URL` or Rails database config)
- Client apps: connection strings via ERB/environment variables (e.g., `url: <%= ENV["CLIENT_A_DATABASE_URL"] %>`)
- Adding a new client requires editing `blazer.yml` and setting the corresponding env var

Audit logging enabled (`Blazer.audit = true`).

## Health Endpoint

`GET /health` — public, no authentication.

Checks:
1. **Database:** `ActiveRecord::Base.connection.execute("SELECT 1")`
2. **Outbound connectivity:** HTTP HEAD request to `https://google.com` via stdlib `Net::HTTP` (timeout: 5s)

Response:
- `200 OK` with JSON `{ "status": "ok", "checks": { "database": "ok", "outbound": "ok" } }`
- `503 Service Unavailable` with JSON indicating which check failed

## Background Jobs

Solid Queue with PostgreSQL backend:
- Install via `bin/rails solid_queue:install`, then ensure migrations target primary database
- Configured in `config/solid_queue.yml`
- `config.active_job.queue_adapter = :solid_queue`

## Caching

Solid Cache with PostgreSQL backend:
- Install via `bin/rails solid_cache:install`, then ensure migrations target primary database
- Configured in `config/solid_cache.yml`
- `config.cache_store = :solid_cache_store`

## Testing

RSpec replaces Minitest:
- `rspec-rails`, `factory_bot_rails`, `shoulda-matchers`
- Request specs for `/health`
- Model spec for `User`
- Use `use_transactional_fixtures = true` (no `database_cleaner` gem needed)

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
- `master.key`
- `config/credentials/*.key`
- `/public/assets`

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
│   ├── solid_cache.yml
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
