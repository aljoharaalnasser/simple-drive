module Storage
  class Database < Base

    # Store binary data in the separate stored_blobs table
    def store(key, data)
      # Suppress SQL debug logs to protect sensitive blob content
      ActiveRecord::Base.logger.silence do
        StoredBlob.create!(storage_key: key, data: data)
      end
    end

    # Retrieve the stored binary data using its unique key
    def retrieve(key)
      StoredBlob.find_by!(storage_key: key).data
    end

    # Delete the stored data using its unique key
    def delete(key)
      StoredBlob.where(storage_key: key).delete_all
    end

  end
end