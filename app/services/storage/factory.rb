module Storage
  class Factory

    # Create the appropriate storage backend
    def self.build(backend = ENV.fetch("STORAGE_BACKEND", "local"))
      case backend
      when "local"
        directory = ENV.fetch(
          "LOCAL_STORAGE_PATH",
          Rails.root.join("storage", "blobs").to_s
        )

        Local.new(directory: directory)

      when "database"
        Database.new

      when "s3"
        S3.new

     when "ftp"
  Ftp.new
  
      else
        raise ArgumentError, "Unsupported storage backend"
      end
    end
  end
end