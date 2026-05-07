# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

ahoy_queries = [
  {
    name: "Visits per day",
    statement: "SELECT date(started_at) as day, count(*) as visits FROM ahoy_visits WHERE source_app = 'readitsoon' GROUP BY day ORDER BY day DESC",
    data_source: "main"
  },
  {
    name: "Top referrers",
    statement: "SELECT referring_domain, count(*) as visits FROM ahoy_visits WHERE source_app = 'readitsoon' AND referring_domain IS NOT NULL GROUP BY referring_domain ORDER BY visits DESC LIMIT 20",
    data_source: "main"
  },
  {
    name: "Events by name",
    statement: "SELECT name, count(*) as count FROM ahoy_events WHERE source_app = 'readitsoon' GROUP BY name ORDER BY count DESC",
    data_source: "main"
  },
  {
    name: "Top landing pages",
    statement: "SELECT landing_page, count(*) as visits FROM ahoy_visits WHERE source_app = 'readitsoon' GROUP BY landing_page ORDER BY visits DESC LIMIT 20",
    data_source: "main"
  },
  {
    name: "Browser breakdown",
    statement: "SELECT browser, count(*) as visits FROM ahoy_visits WHERE source_app = 'readitsoon' GROUP BY browser ORDER BY visits DESC",
    data_source: "main"
  },
  {
    name: "Bookmarklet customizations",
    statement: "SELECT email, time FROM ahoy_events WHERE source_app = 'readitsoon' AND name = 'bookmarklet_customized' ORDER BY time DESC",
    data_source: "main"
  },
  {
    name: "Subscription invoice payments",
    statement: <<~SQL,
      SELECT properties->>'email' AS email,
             properties->>'invoice_id' AS invoice_id,
             properties->>'credits' AS credits,
             time
      FROM ahoy_events
      WHERE source_app = 'readitsoon' AND name = 'subscription.invoice_paid'
      ORDER BY time DESC
    SQL
    data_source: "main"
  },
  {
    name: "Unique users conversions",
    statement: <<~SQL,
      SELECT 'bookmarklet_customized' as step, count(DISTINCT email) as unique_users FROM ahoy_events WHERE source_app = 'readitsoon' AND name = 'bookmarklet_customized' AND email IS NOT NULL
      UNION ALL
      SELECT 'article_previewed' as step, count(DISTINCT email) as unique_users FROM ahoy_events WHERE source_app = 'readitsoon' AND name = 'article_previewed' AND email IS NOT NULL
      UNION ALL
      SELECT 'article_sent' as step, count(DISTINCT email) as unique_users FROM ahoy_events WHERE source_app = 'readitsoon' AND name = 'article_sent' AND email IS NOT NULL
    SQL
    data_source: "main"
  }
]

ahoy_queries.each do |attrs|
  Blazer::Query.find_or_create_by!(name: attrs[:name]) do |q|
    q.statement = attrs[:statement]
    q.data_source = attrs[:data_source]
  end
end
