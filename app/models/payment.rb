class Payment < ApplicationRecord
  belongs_to :user
  belongs_to :diagnostic

  enum :provider, { stripe: 0, pawapay: 1 }
  enum :status,   { pending: 0, confirmed: 1, failed: 2 }

  validates :provider, presence: true

  # The free testing flow records a confirmed payment whose id starts with this prefix.
  FREE_ID_PREFIX = "dev_payment_".freeze

  # Payments that charged the candidate, excluding the free testing flow.
  scope :charged, -> {
    where("payments.provider_payment_id IS NULL OR payments.provider_payment_id NOT LIKE ?",
          "#{sanitize_sql_like(FREE_ID_PREFIX)}%")
  }

  # amount_cents keeps the admin convention: whole currency units times 100.
  def self.amount_cents_for(price)
    price.to_i * 100
  end

  def free?
    provider_payment_id.to_s.start_with?(FREE_ID_PREFIX)
  end
end
