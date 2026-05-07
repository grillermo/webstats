class Api::V1::BaseController < ActionController::API
  before_action :authenticate_ingest_token!

  rescue_from ActionController::ParameterMissing, with: :render_unprocessable_entity
  rescue_from ActionController::UnpermittedParameters, with: :render_unprocessable_entity
  rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity

  private

  def authenticate_ingest_token!
    header = request.headers["Authorization"].to_s
    token = header.delete_prefix("Bearer ")

    return if token.present? && ActiveSupport::SecurityUtils.secure_compare(token, ingest_token)

    render json: { error: "unauthorized" }, status: :unauthorized
  end

  def ingest_token
    ENV.fetch("API_INGEST_TOKEN")
  end

  def permit_strict_attributes(model_class, root_key)
    attributes = if params.key?(root_key)
      params.require(root_key).permit(*permitted_columns_for(model_class)).to_h
    else
      params.permit(*permitted_columns_for(model_class)).to_h
    end

    unknown_keys = payload_keys(root_key) - permitted_columns_for(model_class).map(&:to_s)
    raise ActionController::UnpermittedParameters, unknown_keys if unknown_keys.any?

    attributes
  end

  def payload_keys(root_key)
    payload = if params.key?(root_key)
      params.require(root_key)
    else
      params
    end

    payload.to_unsafe_h.keys - ["controller", "action", root_key.to_s]
  end

  def permitted_columns_for(model_class)
    model_class.column_names - ["id", "created_at", "updated_at"]
  end

  def render_unprocessable_entity(exception)
    errors = if exception.respond_to?(:record) && exception.record
      exception.record.errors.full_messages
    elsif exception.respond_to?(:params)
      ["Unpermitted parameters: #{exception.params.join(', ')}"]
    else
      [exception.message]
    end

    render json: { errors: errors }, status: :unprocessable_content
  end
end
