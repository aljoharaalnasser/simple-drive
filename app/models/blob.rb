class Blob < ApplicationRecord
  validates :identifier, presence: true, uniqueness: true
  validates :size, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :storage_backend, presence: true
  validates :storage_key, presence: true
end
