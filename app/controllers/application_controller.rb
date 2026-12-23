class ApplicationController < ActionController::API
  before_action :reject_null_bytes!
  before_action :authorize!

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "Not found" }, status: :not_found
  end

  rescue_from ActionController::ParameterMissing do |error|
    render json: { error: error.message }, status: :bad_request
  end

  private

  # PostgreSQL can't store null bytes, so refuse them before they reach a query.
  def reject_null_bytes!
    return unless null_byte?(params.to_unsafe_h)

    render json: { error: "Text can't contain null characters" }, status: :bad_request
  end

  def null_byte?(value)
    case value
    when String then value.include?("\u0000")
    when Array then value.any? { |item| null_byte?(item) }
    when Hash then value.any? { |key, item| null_byte?(key) || null_byte?(item) }
    else false
    end
  end

  # The signed-in user, or nil. Safe to call on public endpoints.
  def current_user
    return @current_user if defined?(@current_user)

    payload = AuthToken.decode(bearer_token)
    @current_user = payload && User.find_by(id: payload["user_id"])
  end

  def bearer_token
    header = request.headers["Authorization"].to_s
    header.delete_prefix("Bearer ").strip if header.start_with?("Bearer ")
  end

  def authorize!
    render json: { error: "Please log in" }, status: :unauthorized unless current_user
  end

  def forbid(message)
    render json: { error: message }, status: :forbidden
  end

  def render_errors(record)
    render json: { errors: record.errors.full_messages }, status: :unprocessable_entity
  end
end
