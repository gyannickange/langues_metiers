class User < ApplicationRecord
  has_paper_trail only: [ :role ]

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :omniauthable, omniauth_providers: [ :google_oauth2, :facebook ]

  enum :role, { user: 0, admin: 1 }, default: :user

  has_many :user_skills, dependent: :destroy
  has_many :skills, through: :user_skills
  has_many :diagnostics, dependent: :destroy
  has_many :payments,    dependent: :destroy

  # What matters most to the candidate (optional, asked at onboarding). Shown on the results;
  # it never changes the ranking. Labels: activerecord.enums.user.priority.<value>.
  PRIORITIES = %w[emploi_rapide passion international entreprendre].freeze

  validates :priority, inclusion: { in: PRIORITIES }, allow_nil: true

  def self.priority_label_for(value)
    return nil if value.blank?

    I18n.t("activerecord.enums.user.priority.#{value}")
  end

  def self.priority_options
    PRIORITIES.map { |value| [ priority_label_for(value), value ] }
  end

  def priority_label
    self.class.priority_label_for(priority)
  end

  def onboarded?
    return true if admin?

    first_name.present? && last_name.present? && city.present? && country.present? && diploma.present? && employment_status.present?
  end

  def generate_otp!
    self.otp_code = rand(100_000..999_999).to_s
    self.otp_sent_at = Time.current
    save!(validate: false)
  end

  def otp_valid?(code)
    return false if otp_code.blank? || otp_sent_at.nil?
    return false if Time.current > otp_sent_at + 10.minutes

    otp_code == code.to_s
  end

  def clear_otp!
    update_columns(otp_code: nil, otp_sent_at: nil)
  end

  def self.from_omniauth(auth)
    existing_identity = find_by(provider: auth.provider, uid: auth.uid)
    return existing_identity if existing_identity

    user = find_or_initialize_by(email: auth.info.email.to_s.downcase.strip)

    if user.new_record?
      user.first_name = auth.info.first_name
      user.last_name = auth.info.last_name
      user.password = Devise.friendly_token[0, 20]
    end

    user.provider = auth.provider
    user.uid = auth.uid
    user.save!
    user
  end
end
