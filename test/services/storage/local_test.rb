require "test_helper"
require "tmpdir"

class LocalStorageTest < ActiveSupport::TestCase
  setup do
    # Create a temporary directory for testing
    @directory = Dir.mktmpdir
    @storage = Storage::Local.new(directory: @directory)
  end

  teardown do
    # Remove the temporary directory after each test
    FileUtils.remove_entry(@directory)
  end

  test "stores data in a local file" do
    @storage.store("test-key", "Hello")

    assert File.exist?(File.join(@directory, "test-key"))
  end

  test "retrieves stored data" do
    @storage.store("test-key", "Hello")

    assert_equal "Hello", @storage.retrieve("test-key")
  end

  test "deletes stored data" do
    @storage.store("test-key", "Hello")
    @storage.delete("test-key")

    assert_not File.exist?(File.join(@directory, "test-key"))
  end

  test "preserves binary data" do
    data = "\x00\x01\x02\xFF".b

    @storage.store("binary-key", data)

    assert_equal data, @storage.retrieve("binary-key")
  end

  test "rejects invalid storage keys" do
    assert_raises(ArgumentError) do
      @storage.store("../invalid", "Hello")
    end
  end
end
