class Career < ApplicationRecord
  has_paper_trail

  include Sluggable
  slug_source :title

  enum :status, { draft: 0, published: 1, archived: 2 }, default: :published

  scope :diagnostic, -> { where.not(academic_field_slug: nil) }

  has_many :trajectories, dependent: :destroy

  validates :title, presence: true
  validates :status, presence: true

  validates :academic_field_slug,
            inclusion: { in: ->(_record) { Diagnostics::Vocabulary.academic_field_slugs }, message: "is not a valid academic field" },
            allow_blank: true
  validate :diagnostic_arrays_within_vocabulary

  before_validation :normalize_diagnostic_arrays

  def affirmations_text
    Array(affirmations).join("\n")
  end

  def affirmations_text=(value)
    self.affirmations = split_lines(value)
  end

  # Admins type 1-based affirmation numbers ("4"); indexes are stored 0-based.
  def reverse_affirmation_numbers_text
    Array(reverse_affirmation_indexes).map { |index| index.to_i + 1 }.join(", ")
  end

  def reverse_affirmation_numbers_text=(value)
    numbers = value.to_s.split(/[\s,;]+/).filter_map { |token| Integer(token, exception: false) }
    self.reverse_affirmation_indexes = numbers.select(&:positive?).map { |number| number - 1 }
  end

  def reverse_affirmation?(index)
    Array(reverse_affirmation_indexes).map(&:to_i).include?(index.to_i)
  end

  def active_trajectory
    trajectories.active.last
  end

  private

  def split_lines(value)
    value.to_s.split("\n").map(&:strip).reject(&:blank?)
  end

  def normalize_diagnostic_arrays
    self.disc_types           = Array(disc_types).map(&:to_s).reject(&:blank?)
    self.required_skills = Array(required_skills).map(&:to_s).reject(&:blank?)
    self.reverse_affirmation_indexes = Array(reverse_affirmation_indexes).reject(&:blank?)
                                                                        .map { |index| Integer(index.to_s, exception: false) }
                                                                        .compact.select { |index| index >= 0 }.uniq.sort
  end

  def diagnostic_arrays_within_vocabulary
    invalid_disc = disc_types - Diagnostics::Vocabulary.disc_type_slugs
    if invalid_disc.any?
      errors.add(:disc_types, "contient des valeurs invalides : #{invalid_disc.join(', ')}")
    end

    invalid_skills = required_skills - Diagnostics::Vocabulary.skill_slugs
    if invalid_skills.any?
      errors.add(:required_skills, "contient des valeurs invalides : #{invalid_skills.join(', ')}")
    end
  end
end
