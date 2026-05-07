# WebStats Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Rails 8 analytics platform with Blazer, PostgreSQL-only infrastructure (Solid Queue, Solid Cache), Devise auth, and a health endpoint.

**Architecture:** Single Rails app, single PostgreSQL database per environment holding all tables (app, queue, cache, Blazer). Devise guards Blazer; health endpoint is public.

**Tech Stack:** Ruby 3.4.7, Rails 8, PostgreSQL, Devise, Blazer, Solid Queue, Solid Cache, RSpec

---

## Chunk 1: Rails App Generation & Foundation

### Task 1: Generate Rails Application

**Files:**
- Create: entire Rails app scaffold
- Create: `.ruby-version`

**Prerequisites:** Ruby 3.4.7 installed via rbenv, PostgreSQL running locally.

- [ ] **Step 1: Verify Ruby version**

```bash
rbenv local 3.4.7
ruby --version
# Expected: ruby 3.4.7
```

- [ ] **Step 2: Generate Rails app**

```bash
cd /Users/grillermo/c/webstats
rails new . --database=postgresql --skip-test --skip-system-test --skip-kamal --skip-solid --name=webstats
```

Flags:
- `--database=postgresql`: PostgreSQL adapter
- `--skip-test`: We'll add RSpec manually
- `--skip-system-test`: No system tests needed
- `--skip-kamal`: No deployment tooling
- `--skip-solid`: We'll install Solid Queue/Cache manually to control migrations
- `--name=webstats`: App module name

- [ ] **Step 3: Create .ruby-version**

```bash
echo "3.4.7" > .ruby-version
```

- [ ] **Step 4: Hardcode Ruby version in Gemfile**

Add to top of `Gemfile` (replace any existing ruby line):

```ruby
ruby "3.4.7"
```

- [ ] **Step 5: Configure .gitignore**

Append these entries to the generated `.gitignore`:

```
# macOS
.DS_Store

# Environment
.env*

# Coverage
/coverage

# Keys
master.key
config/credentials/*.key

# Assets
/public/assets

# PIDs
*.pid
```

Verify these Rails defaults are already present: `tmp/`, `log/*.log`, `/storage`, `node_modules/`.

- [ ] **Step 6: Configure database.yml**

Replace `config/database.yml`:

```yaml
default: &default
  adapter: postgresql
  encoding: unicode
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>

development:
  <<: *default
  database: webstats_development

test:
  <<: *default
  database: webstats_test

production:
  <<: *default
  database: webstats_production
  url: <%= ENV["DATABASE_URL"] %>
```

- [ ] **Step 7: Create databases**

```bash
bin/rails db:create
# Expected: Created database 'webstats_development'
#           Created database 'webstats_test'
```

- [ ] **Step 8: Verify Rails boots**

```bash
bin/rails runner "puts Rails.version"
# Expected: 8.x.x (no errors)
```

- [ ] **Step 9: Commit**

```bash
git add -A
git commit -m "feat: generate Rails 8 app with PostgreSQL

Ruby 3.4.7, skip test/system-test/kamal/solid for manual setup."
```

---

### Task 2: Set Up RSpec

**Files:**
- Modify: `Gemfile`
- Create: `spec/rails_helper.rb`
- Create: `spec/spec_helper.rb`
- Create: `.rspec`

- [ ] **Step 1: Add testing gems to Gemfile**

Add to `:development, :test` group:

```ruby
group :development, :test do
  gem "rspec-rails"
  gem "factory_bot_rails"
end

group :test do
  gem "shoulda-matchers"
  gem "webmock"
end
```

- [ ] **Step 2: Bundle install**

```bash
bundle install
```

- [ ] **Step 3: Run RSpec installer**

```bash
bin/rails generate rspec:install
# Expected: creates .rspec, spec/spec_helper.rb, spec/rails_helper.rb
```

- [ ] **Step 4: Configure rails_helper.rb**

Add to `spec/rails_helper.rb` inside the `RSpec.configure` block:

```ruby
RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.include FactoryBot::Syntax::Methods
end
```

Add after the `RSpec.configure` block:

```ruby
Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end
```

- [ ] **Step 5: Run RSpec to verify setup**

```bash
bundle exec rspec
# Expected: 0 examples, 0 failures
```

- [ ] **Step 6: Commit**

```bash
git add -A
git commit -m "feat: add RSpec with FactoryBot and Shoulda Matchers"
```

---

## Chunk 2: Authentication

### Task 3: Install Devise and Create User Model

**Files:**
- Modify: `Gemfile`
- Create: `app/models/user.rb`
- Create: `db/migrate/*_devise_create_users.rb`
- Create: `config/initializers/devise.rb`
- Modify: `config/routes.rb`

- [ ] **Step 1: Add Devise to Gemfile**

```ruby
gem "devise"
```

- [ ] **Step 2: Bundle install**

```bash
bundle install
```

- [ ] **Step 3: Run Devise installer**

```bash
bin/rails generate devise:install
```

Follow installer instructions — add to `config/environments/development.rb`:

```ruby
config.action_mailer.default_url_options = { host: "localhost", port: 3000 }
```

- [ ] **Step 4: Generate User model**

```bash
bin/rails generate devise User
```

- [ ] **Step 5: Edit User model — restrict modules**

Edit `app/models/user.rb` to only include:

```ruby
class User < ApplicationRecord
  devise :database_authenticatable, :rememberable, :validatable
end
```

- [ ] **Step 6: Edit migration — remove unnecessary columns**

Open the generated migration. Keep only columns for `database_authenticatable`, `rememberable`, and `validatable`:

```ruby
class DeviseCreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      ## Database authenticatable
      t.string :email,              null: false, default: ""
      t.string :encrypted_password, null: false, default: ""

      ## Rememberable
      t.datetime :remember_created_at

      t.timestamps null: false
    end

    add_index :users, :email, unique: true
  end
end
```

- [ ] **Step 7: Configure routes — skip registration and password**

Edit `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  devise_for :users, skip: [:registrations, :passwords]
end
```

- [ ] **Step 8: Run migration**

```bash
bin/rails db:migrate
# Expected: CreateUsers migration runs successfully
```

- [ ] **Step 9: Create seed file**

Edit `db/seeds.rb`:

```ruby
if User.count.zero?
  User.create!(
    email: ENV.fetch("ADMIN_EMAIL", "admin@webstats.local"),
    password: ENV.fetch("ADMIN_PASSWORD", "password123")
  )
  puts "Admin user created: #{ENV.fetch('ADMIN_EMAIL', 'admin@webstats.local')}"
end
```

- [ ] **Step 10: Seed the database**

```bash
bin/rails db:seed
# Expected: "Admin user created: admin@webstats.local"
```

- [ ] **Step 11: Commit**

```bash
git add -A
git commit -m "feat: add Devise User model (sign-in only, no registration)"
```

---

### Task 4: User Model Spec

**Files:**
- Create: `spec/models/user_spec.rb`
- Create: `spec/factories/users.rb`

- [ ] **Step 1: Create user factory**

Create `spec/factories/users.rb`:

```ruby
FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "test#{n}@example.com" }
    password { "password123" }
  end
end
```

- [ ] **Step 2: Write user model spec**

Create `spec/models/user_spec.rb`:

```ruby
require "rails_helper"

RSpec.describe User, type: :model do
  describe "validations" do
    subject { build(:user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    it { is_expected.to validate_presence_of(:password) }
  end

  describe "devise modules" do
    it "includes only database_authenticatable, rememberable, and validatable" do
      expected_modules = [:database_authenticatable, :rememberable, :validatable]
      expect(User.devise_modules).to match_array(expected_modules)
    end
  end
end
```

- [ ] **Step 3: Run specs**

```bash
bundle exec rspec spec/models/user_spec.rb
# Expected: all pass
```

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "test: add User model spec and factory"
```

---

## Chunk 3: Health Endpoint

### Task 5: Health Controller with TDD

**Files:**
- Create: `app/controllers/health_controller.rb`
- Modify: `config/routes.rb`
- Create: `spec/requests/health_spec.rb`

- [ ] **Step 1: Write request spec**

Create `spec/requests/health_spec.rb`:

```ruby
require "rails_helper"

RSpec.describe "Health endpoint", type: :request do
  describe "GET /health" do
    context "when all checks pass" do
      before do
        stub_request(:head, "https://google.com/").to_return(status: 200)
      end

      it "returns 200 with ok status" do
        get "/health"

        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body["status"]).to eq("ok")
        expect(body["checks"]["database"]).to eq("ok")
        expect(body["checks"]["outbound"]).to eq("ok")
      end
    end

    context "when database check fails" do
      before do
        stub_request(:head, "https://google.com/").to_return(status: 200)
        allow(ActiveRecord::Base).to receive(:connection).and_raise(ActiveRecord::ConnectionNotEstablished)
      end

      it "returns 503 with failure details" do
        get "/health"

        expect(response).to have_http_status(:service_unavailable)
        body = JSON.parse(response.body)
        expect(body["status"]).to eq("error")
        expect(body["checks"]["database"]).to eq("error")
      end
    end

    context "when outbound check fails" do
      before do
        stub_request(:head, "https://google.com/").to_timeout
      end

      it "returns 503 with failure details" do
        get "/health"

        expect(response).to have_http_status(:service_unavailable)
        body = JSON.parse(response.body)
        expect(body["status"]).to eq("error")
        expect(body["checks"]["outbound"]).to eq("error")
      end
    end
  end
end
```

Note: WebMock disables real network connections by default in tests. Add to `spec/rails_helper.rb`:

```ruby
require "webmock/rspec"
```

- [ ] **Step 2: Run spec — expect failure**

```bash
bundle exec rspec spec/requests/health_spec.rb
# Expected: FAIL — no route matches /health
```

- [ ] **Step 3: Add route**

Add to `config/routes.rb`:

```ruby
get "/health", to: "health#show"
```

- [ ] **Step 4: Implement HealthController**

Create `app/controllers/health_controller.rb`:

```ruby
require "net/http"

class HealthController < ActionController::API
  def show
    checks = {
      database: check_database,
      outbound: check_outbound
    }

    status = checks.values.all? { |v| v == "ok" } ? :ok : :service_unavailable
    overall = status == :ok ? "ok" : "error"

    render json: { status: overall, checks: checks }, status: status
  end

  private

  def check_database
    ActiveRecord::Base.connection.execute("SELECT 1")
    "ok"
  rescue StandardError
    "error"
  end

  def check_outbound
    uri = URI("https://google.com")
    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 5) do |http|
      http.head(uri.path.presence || "/")
    end
    "ok"
  rescue StandardError
    "error"
  end
end
```


- [ ] **Step 5: Run specs — expect pass**

```bash
bundle exec rspec spec/requests/health_spec.rb
# Expected: 3 examples, 0 failures
```

- [ ] **Step 6: Commit**

```bash
git add -A
git commit -m "feat: add /health endpoint with DB and outbound checks"
```

---

## Chunk 4: Solid Queue & Solid Cache

### Task 6: Install Solid Queue

**Files:**
- Modify: `Gemfile`
- Create: `config/solid_queue.yml`
- Create: `db/migrate/*_create_solid_queue_tables.rb`
- Modify: `config/environments/production.rb`

- [ ] **Step 1: Add solid_queue to Gemfile**

```ruby
gem "solid_queue"
```

- [ ] **Step 2: Bundle install**

```bash
bundle install
```

- [ ] **Step 3: Run Solid Queue installer**

```bash
bin/rails solid_queue:install
```

This generates `config/solid_queue.yml` and a migration. Verify the migration is in `db/migrate/`.

- [ ] **Step 4: Ensure migration uses primary database**

Check the generated migration. If it references a separate queue database, edit it to use the default (primary) database. Remove any `queue` database entries from `database.yml` if the installer added them.

- [ ] **Step 5: Configure Active Job adapter**

Add to `config/application.rb`:

```ruby
config.active_job.queue_adapter = :solid_queue
```

- [ ] **Step 6: Run migration**

```bash
bin/rails db:migrate
# Expected: Solid Queue tables created
```

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "feat: install Solid Queue with PostgreSQL primary database"
```

---

### Task 7: Install Solid Cache

**Files:**
- Modify: `Gemfile`
- Create: `config/solid_cache.yml`
- Create: `db/migrate/*_create_solid_cache_tables.rb`

- [ ] **Step 1: Add solid_cache to Gemfile**

```ruby
gem "solid_cache"
```

- [ ] **Step 2: Bundle install**

```bash
bundle install
```

- [ ] **Step 3: Run Solid Cache installer**

```bash
bin/rails solid_cache:install
```

- [ ] **Step 4: Ensure migration uses primary database**

Check the generated migration. Remove any `cache` database entries from `database.yml` if the installer added them. The cache tables should live in the primary database.

- [ ] **Step 5: Configure cache store**

In `config/environments/production.rb`:

```ruby
config.cache_store = :solid_cache_store
```

In `config/environments/development.rb`:

```ruby
config.cache_store = :solid_cache_store
```

- [ ] **Step 6: Run migration**

```bash
bin/rails db:migrate
# Expected: Solid Cache tables created
```

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "feat: install Solid Cache with PostgreSQL primary database"
```

---

## Chunk 5: Blazer Integration

### Task 8: Install and Configure Blazer

**Files:**
- Modify: `Gemfile`
- Create: `config/blazer.yml`
- Create: `db/migrate/*_create_blazer_tables.rb`
- Modify: `config/routes.rb`

- [ ] **Step 1: Add Blazer to Gemfile**

```ruby
gem "blazer"
```

- [ ] **Step 2: Bundle install**

```bash
bundle install
```

- [ ] **Step 3: Run Blazer installer**

```bash
bin/rails generate blazer:install
# Expected: creates config/blazer.yml and migration
```

- [ ] **Step 4: Configure blazer.yml**

Replace `config/blazer.yml` with:

```yaml
data_sources:
  main:
    url: <%= ENV["DATABASE_URL"] || "postgres://localhost/webstats_#{Rails.env}" %>
    smart_variables:
      new_query: true
    cache: 60
    audit: true

  # Example client data source — uncomment and set env var:
  # client_a:
  #   url: <%= ENV["CLIENT_A_DATABASE_URL"] %>
  #   read_only: true
  #   cache: 60

audit: true
```

- [ ] **Step 5: Mount Blazer behind authentication**

Edit `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  devise_for :users, skip: [:registrations, :passwords]

  authenticate :user do
    mount Blazer::Engine, at: "/blazer"
  end

  get "/health", to: "health#show"
end
```

- [ ] **Step 6: Run migration**

```bash
bin/rails db:migrate
# Expected: Blazer tables created (blazer_queries, blazer_audits, blazer_dashboards, etc.)
```

- [ ] **Step 7: Verify Blazer mounts**

```bash
bin/rails routes | grep blazer
# Expected: shows blazer routes under /blazer
```

- [ ] **Step 8: Commit**

```bash
git add -A
git commit -m "feat: install Blazer with auth-gated routes and ERB data sources"
```

---

## Chunk 6: Final Verification

### Task 9: Full Integration Check

- [ ] **Step 1: Run full test suite**

```bash
bundle exec rspec
# Expected: all specs pass
```

- [ ] **Step 2: Verify app boots and serves**

```bash
bin/rails server -p 3000 &
SERVER_PID=$!
sleep 3
curl -s http://localhost:3000/health | python3 -m json.tool
# Expected: {"status": "ok", "checks": {"database": "ok", "outbound": "ok"}}
```

- [ ] **Step 3: Verify Blazer requires auth**

```bash
curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/blazer
# Expected: 302 (redirect to sign in)
kill $SERVER_PID
```

- [ ] **Step 4: Run db:migrate:status**

```bash
bin/rails db:migrate:status
# Expected: all migrations show "up" — users, solid_queue, solid_cache, blazer
```

- [ ] **Step 5: Commit schema**

```bash
git add db/schema.rb
git commit -m "chore: update schema.rb with all migrations"
```

- [ ] **Step 6: Final commit — mark project as bootstrapped**

```bash
git add -A
git commit -m "chore: WebStats application bootstrap complete" --allow-empty
```
