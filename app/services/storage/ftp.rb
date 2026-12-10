
require "net/ftp"
require "stringio"

module Storage
class Ftp < Base

    # Load FTP configuration from environment variables
    def initialize
      @host = ENV.fetch("FTP_HOST")
      @port = Integer(ENV.fetch("FTP_PORT", "21"))
      @username = ENV.fetch("FTP_USERNAME")
      @password = ENV.fetch("FTP_PASSWORD")
      @directory = ENV.fetch("FTP_DIRECTORY", "/")
    end

    # Upload binary data to the FTP server
    def store(key, data)
      validate_key(key)

      with_connection do |ftp|
        ftp.storbinary("STOR #{key}", StringIO.new(data), 16384)
      end
    end

    # Retrieve binary data from the FTP server
    def retrieve(key)
      validate_key(key)
      data = "".b

      with_connection do |ftp|
        ftp.retrbinary("RETR #{key}", 16384) do |chunk|
          data << chunk
        end
      end

      data
    end

    # Delete a stored file
    def delete(key)
      validate_key(key)

      with_connection do |ftp|
        ftp.delete(key)
      end
    end

    private

    # Connect to the FTP server
    def with_connection
      ftp = Net::FTP.new
      ftp.passive = true
      ftp.open_timeout = 10
      ftp.read_timeout = 30

      ftp.connect(@host, @port)
      ftp.login(@username, @password)
      ftp.chdir(@directory)

      yield ftp
    ensure
      ftp.close if ftp && !ftp.closed?
    end

    # Prevent unsafe file paths
    def validate_key(key)
      unless key.match?(/\A[a-zA-Z0-9_-]+\z/)
        raise ArgumentError, "Invalid storage key"
      end
    end

  end
end

