
require "test_helper"
require "securerandom"

class Storage::FtpTest < ActiveSupport::TestCase

  setup do
    skip "FTP tests are disabled" unless ENV["RUN_FTP_TESTS"] == "true"

    @storage = Storage::Factory.build("ftp")
    @key = SecureRandom.uuid
  end

  teardown do
    if @storage && @key
      begin
        @storage.delete(@key)
      rescue Net::FTPPermError => e
        raise unless e.message.start_with?("550")
      end
    end
  end

  test "stores data successfully" do
    @storage.store(@key, "Hello FTP")

    assert_equal "Hello FTP", @storage.retrieve(@key)
  end

  test "retrieves stored data" do
    @storage.store(@key, "Test data")

    assert_equal "Test data", @storage.retrieve(@key)
  end

  test "deletes stored data" do
    @storage.store(@key, "Delete me")
    @storage.delete(@key)

    assert_raises(Net::FTPPermError) do
      @storage.retrieve(@key)
    end
  end

  test "preserves binary data" do
    data = "\x00\x01\x02\xFF".b

    @storage.store(@key, data)

    assert_equal data, @storage.retrieve(@key)
  end

  test "rejects invalid storage keys" do
    assert_raises(ArgumentError) do
      @storage.store("../unsafe-file", "Test")
    end
  end

end
