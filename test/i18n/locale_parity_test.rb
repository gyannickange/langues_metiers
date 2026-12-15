require "test_helper"

# CLAUDE.md: every user-facing string has keys in both fr and en. Only fr is enabled at runtime,
# so the en files are checked by reading the YAML directly.
class LocaleParityTest < ActiveSupport::TestCase
  PAIRS = %w[
    config/locales/diagnostic_method
    config/locales/models/user
  ].freeze

  def flat_keys(hash, prefix = nil)
    hash.flat_map do |key, value|
      path = [ prefix, key ].compact.join(".")
      value.is_a?(Hash) ? flat_keys(value, path) : [ path ]
    end
  end

  test "French and English files define the same keys" do
    PAIRS.each do |base|
      fr = flat_keys(YAML.load_file(Rails.root.join("#{base}.fr.yml"))["fr"])
      en = flat_keys(YAML.load_file(Rails.root.join("#{base}.en.yml"))["en"])
      assert_equal fr.sort, en.sort, "#{base}: keys differ between fr and en"
    end
  end
end
