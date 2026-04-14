class BtcRate < ApplicationRecord
  validates :rate, presence: true, numericality: { greater_than: 0 }
  validates :fetched_at, presence: true
  validates :source, presence: true

  scope :latest_first, -> { order(fetched_at: :desc) }

  def self.latest
    latest_first.first
  end
end
