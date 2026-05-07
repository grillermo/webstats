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
