require "net/http" # Send HTTP requests
require "uri"      # Handle URLs
require "openssl"  # Generate authentication signatures
require "digest"   # Generate hashes
require "time"     # Handle timestamps

module Storage
  class S3 < Base # Inherit from the Base storage class

    # Load S3 configuration from environment variables
    def initialize
      @endpoint = ENV.fetch("S3_ENDPOINT") # Server URL
      @bucket = ENV.fetch("AWS_BUCKET") # Storage container
      @region = ENV.fetch("AWS_REGION") # Server region

      # Credentials used for authentication
      @access_key = ENV.fetch("AWS_ACCESS_KEY_ID")
      @secret_key = ENV.fetch("AWS_SECRET_ACCESS_KEY")
    end

    # Upload data using an HTTP PUT request
    def store(key, data)
      request("PUT", key, data)
    end

    # Retrieve data using an HTTP GET request
    def retrieve(key)
      request("GET", key).body
    end

    # Remove data using an HTTP DELETE request
    def delete(key)
      request("DELETE", key)
    end

        private

    # Send an HTTP request to the S3 server
    def request(method, key, data = "")

      # Encode the key so it can safely be used in a URL
      encoded_key = key.split("/", -1).map do |part|
        URI.encode_www_form_component(part).gsub("+", "%20").gsub("%7E", "~").gsub("*", "%2A")
      end.join("/")

      # Build the URL of the stored object
      uri = URI.parse("#{@endpoint.chomp("/")}/#{@bucket}/#{encoded_key}")

      # Select the appropriate HTTP request type
      request_class = {
        "PUT" => Net::HTTP::Put,
        "GET" => Net::HTTP::Get,
        "DELETE" => Net::HTTP::Delete
      }.fetch(method)

      # Create the HTTP request
      http_request = request_class.new(uri)

      # Attach the data when uploading
      http_request.body = data if method == "PUT"

      # Sign the request for S3 authentication
      sign_request(http_request, uri, data)

      # Connect to the storage server
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 10
      http.read_timeout = 30

      # Send the request and receive the response
      response = http.request(http_request)

      # Check whether the request was successful
      unless response.is_a?(Net::HTTPSuccess)
        raise "S3 request failed: #{response.code}"
      end

      response
    end
        # Generate the authentication signature for S3
    def sign_request(request, uri, data)

      # Generate the current UTC date and time
      now = Time.now.utc
      timestamp = now.strftime("%Y%m%dT%H%M%SZ")
      date = now.strftime("%Y%m%d")

      # Generate a SHA-256 hash of the data
      payload_hash = Digest::SHA256.hexdigest(data)

      # Add the required authentication headers
      request["Host"] = uri.authority
      request["x-amz-date"] = timestamp
      request["x-amz-content-sha256"] = payload_hash

      # Prepare the headers for signing
      canonical_headers =
        "host:#{uri.authority}\n" +
        "x-amz-content-sha256:#{payload_hash}\n" +
        "x-amz-date:#{timestamp}\n"

      signed_headers = "host;x-amz-content-sha256;x-amz-date"

      # Build a standardized representation of the request
      canonical_request = [
        request.method,
        uri.path,
        "",
        canonical_headers,
        signed_headers,
        payload_hash
      ].join("\n")

      # Define the scope of the credentials
      scope = "#{date}/#{@region}/s3/aws4_request"

      # Prepare the string that will be signed
      string_to_sign = [
        "AWS4-HMAC-SHA256",
        timestamp,
        scope,
        Digest::SHA256.hexdigest(canonical_request)
      ].join("\n")

      # Generate the signing key
      date_key = hmac("AWS4#{@secret_key}", date)
      region_key = hmac(date_key, @region)
      service_key = hmac(region_key, "s3")
      signing_key = hmac(service_key, "aws4_request")

      # Generate the final signature
      signature = OpenSSL::HMAC.hexdigest(
        "SHA256", signing_key, string_to_sign
      )

      # Attach the authentication information
      request["Authorization"] =
        "AWS4-HMAC-SHA256 Credential=#{@access_key}/#{scope}, " +
        "SignedHeaders=#{signed_headers}, " +
        "Signature=#{signature}"
    end

    # Generate an HMAC-SHA256 value
    def hmac(key, data)
      OpenSSL::HMAC.digest("SHA256", key, data)
    end

  end
end