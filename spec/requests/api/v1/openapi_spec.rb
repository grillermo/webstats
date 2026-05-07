require "rails_helper"

RSpec.describe "Api::V1::Openapi", type: :request do
  describe "GET /api/v1/openapi.yaml" do
    it "serves the OpenAPI specification" do
      get "/api/v1/openapi.yaml"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/yaml")
      expect(response.body).to include("openapi: 3.0.3")
      expect(response.body).to include("/api/v1/visits")
      expect(response.body).to include("/api/v1/events")
    end
  end
end
