require "test_helper"
require "securerandom"

class S3StorageTest < ActiveSupport::TestCase

  setup do
    # Only run when S3 testing is enabled
    skip "S3 testing is disabled" unless ENV["RUN_S3_TESTS"] == "true"

    @storage = Storage::S3.new

    # Generate a unique key for each test
    @key = "test-#{SecureRandom.uuid}"
  end

  teardown do
    # Remove the test object from S3
    @storage.delete(@key) if @storage && @key
  end

  test "stores data in S3" do
    response = @storage.store(@key, "Hello S3")

    assert_kind_of Net::HTTPSuccess, response
  end

  test "retrieves stored data" do
    @storage.store(@key, "Hello S3")

    assert_equal "Hello S3", @storage.retrieve(@key)
  end

  test "deletes stored data" do
    @storage.store(@key, "Hello S3")
    @storage.delete(@key)

    error = assert_raises(RuntimeError) do
      @storage.retrieve(@key)
    end

    assert_equal "S3 request failed: 404", error.message
  end

  test "preserves binary data" do
    data = "\x00\x01\x02\xFF".b

    @storage.store(@key, data)

    assert_equal data, @storage.retrieve(@key).b
  end
end