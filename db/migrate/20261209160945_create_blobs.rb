class CreateBlobs < ActiveRecord::Migration[8.1]
  def change
    create_table :blobs do |t|
      t.string :identifier, null: false
      t.integer :size, null: false
      t.string :storage_backend, null: false
      t.string :storage_key, null: false

      t.timestamps
    end

    add_index :blobs, :identifier, unique: true
  end
end
