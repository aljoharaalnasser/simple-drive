class CreateStoredBlobs < ActiveRecord::Migration[8.1]
  def change
    create_table :stored_blobs do |t|
      t.string :storage_key, null: false
      t.binary :data, null: false

      t.timestamps
    end

    add_index :stored_blobs, :storage_key, unique: true
  end
end
