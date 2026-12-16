require "csv"

module Admin
  # CSV export of the diagnostics of a dashboard period. Semicolon-separated with a UTF-8 BOM so a
  # French Excel opens it in columns with accents intact.
  class DiagnosticsCsv
    COLUMNS = %i[started_at candidate email status primary_career complementary_career level
                 payment_method amount currency].freeze
    BOM = "\uFEFF".freeze
    # A cell starting with one of these is read as a formula by spreadsheets (CSV injection).
    FORMULA_PREFIXES = [ "=", "+", "-", "@", "\t", "\r" ].freeze

    def initialize(diagnostics)
      @diagnostics = diagnostics
    end

    def to_csv
      BOM + CSV.generate(col_sep: ";") do |csv|
        csv << COLUMNS.map { |column| I18n.t("admin.dashboard.export.columns.#{column}") }
        @diagnostics.includes(:user, :primary_career, :complementary_career, :payment)
                    .order(created_at: :desc).each do |diagnostic|
          csv << row(diagnostic).map { |value| neutralize(value) }
        end
      end
    end

    private

    def row(diagnostic)
      user = diagnostic.user
      payment = diagnostic.payment
      [
        I18n.l(diagnostic.created_at, format: "%Y-%m-%d %H:%M"),
        [ user&.first_name, user&.last_name ].compact_blank.join(" "),
        user&.email,
        I18n.t("admin.diagnostics.statuses.#{diagnostic.status}", default: diagnostic.status.to_s),
        diagnostic.primary_career&.title,
        diagnostic.complementary_career&.title,
        level_label(diagnostic),
        payment_method(diagnostic, payment),
        amount(payment),
        (payment.currency if amount(payment))
      ]
    end

    def level_label(diagnostic)
      level = diagnostic.score_data.to_h.dig("retained_careers", 0, "fit_level")
      Diagnostics::FitLevel.label(level) if Diagnostics::FitLevel::LEVELS.include?(level)
    end

    def payment_method(diagnostic, payment)
      return I18n.t("admin.diagnostics.providers.free") if payment&.free?

      provider = payment&.provider || diagnostic.payment_provider
      I18n.t("admin.diagnostics.providers.#{provider}") if provider
    end

    # Whole currency units, as the admin screens show them; nil unless a real payment was confirmed.
    def amount(payment)
      return if payment.nil? || !payment.confirmed? || payment.free? || payment.amount_cents.to_i <= 0

      payment.amount_cents.to_i / 100
    end

    def neutralize(value)
      return value unless value.is_a?(String) && value.start_with?(*FORMULA_PREFIXES)

      "'#{value}"
    end
  end
end
