require "test_helper"

module Storage
  class DatabaseTest < ActiveSupport::TestCase

    setup do
      @storage = Storage::Database.new
      @key = SecureRandom.uuid
      @data = "Hello Database"
    end

    # Test storing data
    test "stores data in the database" do
      @storage.store(@key, @data)

      assert StoredBlob.exists?(storage_key: @key)
    end

    # Test retrieving data
    test "retrieves stored data" do
      @storage.store(@key, @data)

      assert_equal @data, @storage.retrieve(@key)
    end

    # Test deleting data
    test "deletes stored data" do
      @storage.store(@key, @data)
      @storage.delete(@key)

      refute StoredBlob.exists?(storage_key: @key)
    end

    # Test storing binary data
    test "stores and retrieves binary data" do
      binary_data = "\x00\x01\x02\xFF".b

      @storage.store(@key, binary_data)

      assert_equal binary_data, @storage.retrieve(@key)
    end

  end
end