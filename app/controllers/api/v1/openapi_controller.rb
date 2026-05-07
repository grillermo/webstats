class Api::V1::OpenapiController < ActionController::API
  def show
    send_file Rails.root.join("config/openapi/v1.yaml"),
              type: "application/yaml",
              disposition: "inline"
  end
end
