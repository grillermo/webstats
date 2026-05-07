require "rails_helper"

RSpec.describe "Api::V1::Events", type: :request do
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

  describe "POST /api/v1/events" do
    it "creates an event with a valid token and payload" do
      visit = Ahoy::Visit.create!(visit_token: "visit-event-1", visitor_token: "visitor-event-1", started_at: Time.current)

      payload = {
        visit_id: visit.id,
        name: "button_click",
        properties: { section: "hero" },
        time: Time.current.iso8601,
        source_app: "storefront"
      }

      expect {
        post "/api/v1/events", params: payload.to_json, headers: headers
      }.to change(Ahoy::Event, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)).to include("id", "name" => "button_click")
      expect(Ahoy::Event.last.source_app).to eq("storefront")
    end

    it "returns unauthorized without a valid token" do
      post "/api/v1/events", params: { name: "sign_up" }.to_json,
                           headers: headers.except("Authorization")

      expect(response).to have_http_status(:unauthorized)
      expect(JSON.parse(response.body)).to eq("error" => "unauthorized")
    end

    it "returns validation errors for invalid payload" do
      payload = {
        name: "missing_visit",
        properties: { source: "landing" },
        time: Time.current.iso8601
      }

      post "/api/v1/events", params: payload.to_json, headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(JSON.parse(response.body).fetch("errors").first).to be_present
    end
  end
end
