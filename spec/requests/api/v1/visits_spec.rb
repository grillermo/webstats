require "rails_helper"

RSpec.describe "Api::V1::Visits", type: :request do
  let(:token) { "test-ingest-token" }
  let(:headers) do
    {
      "Authorization" => "Bearer #{token}",
      "Content-Type" => "application/json"
    }
  end

  around do |example|
    previous_token = ENV["API_INGEST_TOKEN"]
    ENV["API_INGEST_TOKEN"] = token
    example.run
    ENV["API_INGEST_TOKEN"] = previous_token
  end

  describe "POST /api/v1/visits" do
    it "creates a visit with a valid token and payload" do
      payload = {
        visit_token: "visit-1",
        visitor_token: "visitor-1",
        ip: "10.0.0.1",
        user_agent: "RSpec",
        started_at: Time.current.iso8601,
        source_app: "storefront"
      }

      expect {
        post "/api/v1/visits", params: payload.to_json, headers: headers
      }.to change(Ahoy::Visit, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)).to include("id", "visit_token" => "visit-1")
      expect(Ahoy::Visit.last.source_app).to eq("storefront")
    end

    it "returns unauthorized without a valid token" do
      post "/api/v1/visits", params: { visit_token: "visit-2" }.to_json,
                           headers: headers.except("Authorization")

      expect(response).to have_http_status(:unauthorized)
      expect(JSON.parse(response.body)).to eq("error" => "unauthorized")
    end

    it "returns validation errors for invalid payload" do
      post "/api/v1/visits", params: { unknown: "field" }.to_json, headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(JSON.parse(response.body).fetch("errors").first).to include("Unpermitted parameters")
    end
  end
end
