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
