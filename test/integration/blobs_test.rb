require "test_helper"
require "base64"

class BlobsTest < ActionDispatch::IntegrationTest
  setup do
    # Save the original environment settings
    @original_token = ENV["API_TOKEN"]
    @original_backend = ENV["STORAGE_BACKEND"]

    # Configure the testing environment
    ENV["API_TOKEN"] = "test-api-token"
    ENV["STORAGE_BACKEND"] = "database"

    @headers = {
      "Authorization" => "Bearer test-api-token"
    }
  end

  teardown do
    # Restore the original environment settings
    ENV["API_TOKEN"] = @original_token
    ENV["STORAGE_BACKEND"] = @original_backend
  end

  test "uploads a blob successfully" do
    post "/v1/blobs",
      params: { id: "api-test", data: "SGVsbG8=" },
      headers: @headers, as: :json

    assert_response :created
    assert_equal "api-test", response.parsed_body["id"]
  end

  test "retrieves a blob successfully" do
    post "/v1/blobs",
      params: { id: "api-test", data: "SGVsbG8=" },
      headers: @headers, as: :json

    assert_response :created

    get "/v1/blobs/api-test", headers: @headers

    assert_response :ok
    assert_equal "api-test", response.parsed_body["id"]
    assert_equal "SGVsbG8=", response.parsed_body["data"]
    assert_equal "5", response.parsed_body["size"]
    assert_not_nil response.parsed_body["created_at"]
  end

  test "rejects requests without authentication" do
    post "/v1/blobs",
      params: { id: "api-test", data: "SGVsbG8=" },
      as: :json

    assert_response :unauthorized

    get "/v1/blobs/api-test"

    assert_response :unauthorized
  end

  test "rejects an incorrect token" do
    get "/v1/blobs/api-test",
      headers: { "Authorization" => "Bearer wrong-token" }

    assert_response :unauthorized
  end

  test "rejects invalid Base64 data" do
    post "/v1/blobs",
      params: { id: "api-test", data: "invalid!!!" },
      headers: @headers, as: :json

    assert_response :bad_request
  end

  test "rejects missing id" do
    post "/v1/blobs",
      params: { data: "SGVsbG8=" },
      headers: @headers, as: :json

    assert_response :bad_request
  end

  test "rejects missing data" do
    post "/v1/blobs",
      params: { id: "api-test" },
      headers: @headers, as: :json

    assert_response :bad_request
  end

  test "rejects duplicate identifiers" do
    2.times do |i|
      post "/v1/blobs",
        params: { id: "duplicate-test", data: "SGVsbG8=" },
        headers: @headers, as: :json

      assert_response(i.zero? ? :created : :conflict)
    end
  end

  test "returns not found for nonexistent blobs" do
    get "/v1/blobs/nonexistent-test", headers: @headers

    assert_response :not_found
  end

  test "supports path based identifiers" do
    post "/v1/blobs",
      params: {
        id: "documents/report.txt",
        data: "SGVsbG8="
      },
      headers: @headers, as: :json

    assert_response :created

    get "/v1/blobs/documents/report.txt", headers: @headers

    assert_response :ok
    assert_equal "documents/report.txt", response.parsed_body["id"]
  end

  test "preserves binary data" do
    data = Base64.strict_encode64("\x00\x01\x02\xFF".b)

    post "/v1/blobs",
      params: { id: "binary-test", data: data },
      headers: @headers, as: :json

    assert_response :created

    get "/v1/blobs/binary-test", headers: @headers

    assert_response :ok
    assert_equal data, response.parsed_body["data"]
    assert_equal "4", response.parsed_body["size"]
  end
end
