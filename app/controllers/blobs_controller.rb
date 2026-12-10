
require "base64"
require "securerandom"

class BlobsController < ActionController::API
  before_action :authenticate

  # Upload a blob
  def create
    identifier = params[:id]
    encoded_data = params[:data]

    if !identifier.is_a?(String) || identifier.blank? ||
       !encoded_data.is_a?(String)
      return render json: { error: "Invalid id or data" },
                    status: :bad_request
    end

    begin
      data = Base64.strict_decode64(encoded_data)
    rescue ArgumentError
      return render json: { error: "Invalid Base64 data" },
                    status: :bad_request
    end

    if Blob.exists?(identifier: identifier)
      return render json: { error: "Blob already exists" },
                    status: :conflict
    end

    backend = ENV.fetch("STORAGE_BACKEND", "local")
    key = SecureRandom.uuid
    storage = Storage::Factory.build(backend)

    storage.store(key, data)

    begin
      Blob.create!(
        identifier: identifier,
        size: data.bytesize,
        storage_backend: backend,
        storage_key: key
      )

    rescue ActiveRecord::RecordNotUnique
      storage.delete(key)

      return render json: { error: "Blob already exists" },
                    status: :conflict

    rescue ActiveRecord::RecordInvalid => e
      storage.delete(key)

      if e.record.errors.added?(:identifier, :taken, value: identifier)
        return render json: { error: "Blob already exists" },
                      status: :conflict
      end

      raise

    rescue ActiveRecord::ActiveRecordError
      storage.delete(key)
      raise
    end

    render json: { id: identifier }, status: :created

  rescue StandardError => e
    Rails.logger.error("Blob upload failed: #{e.class}")

    render json: { error: "Unable to store blob" },
           status: :internal_server_error
  end

  # Retrieve a blob
  def show
    blob = Blob.find_by(identifier: params[:id])

    unless blob
      return render json: { error: "Blob not found" },
                    status: :not_found
    end

    storage = Storage::Factory.build(blob.storage_backend)
    data = storage.retrieve(blob.storage_key)

    render json: {
      id: blob.identifier,
      data: Base64.strict_encode64(data),
      size: blob.size.to_s,
      created_at: blob.created_at.utc.iso8601
    }, status: :ok

  rescue StandardError => e
    Rails.logger.error("Blob retrieval failed: #{e.class}")

    render json: { error: "Unable to retrieve blob" },
           status: :internal_server_error
  end

  private

  # Verify the Bearer token
  def authenticate
    expected_token = ENV["API_TOKEN"]
    provided_token = request.headers["Authorization"]

    unless expected_token.present? &&
           ActiveSupport::SecurityUtils.secure_compare(
             provided_token.to_s, "Bearer #{expected_token}"
           )
      render json: { error: "Unauthorized" },
             status: :unauthorized
    end
  end
end
