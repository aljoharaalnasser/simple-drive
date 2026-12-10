require "fileutils"

module Storage
  class Local < Base # inherits from the storage interface
    def initialize(directory:) # Sets up the storage directory.
      @directory = directory
      FileUtils.mkdir_p(@directory)
    end

    def store(key, data)
      File.binwrite(file_path(key), data)
    end

    def retrieve(key)
      File.binread(file_path(key))
    end

    def delete(key)
      FileUtils.rm_f(file_path(key))
    end

    private

    def file_path(key)
      unless key.match?(/\A[a-zA-Z0-9_-]+\z/)
        raise ArgumentError, "Invalid storage key"
      end

      File.join(@directory, key)
    end
  end
end
