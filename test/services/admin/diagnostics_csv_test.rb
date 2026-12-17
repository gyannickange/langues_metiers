require "test_helper"
require "csv"

class Admin::DiagnosticsCsvTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "csv#{SecureRandom.hex(3)}@test.com", password: "password123",
                         first_name: "Awa", last_name: "Koné")
    @career = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues")
  end

  def rows(scope = Diagnostic.where(user: @user))
    csv = Admin::DiagnosticsCsv.new(scope).to_csv
    assert csv.start_with?("﻿"), "expected a UTF-8 BOM"
    CSV.parse(csv.delete_prefix("﻿"), col_sep: ";")
  end

  test "writes a header and one row per diagnostic with the candidate, careers, level and payment" do
    diagnostic = Diagnostic.create!(user: @user, status: :paid, primary_career: @career,
                                    score_data: { "retained_careers" => [ { "fit_level" => "tres_forte" } ] })
    Payment.create!(user: @user, diagnostic: diagnostic, provider: :pawapay, status: :confirmed,
                    amount_cents: 200_000, currency: "XOF")

    header, row = rows

    assert_equal I18n.t("admin.dashboard.export.columns").values, header
    assert_equal "Awa Koné", row[1]
    assert_equal @user.email, row[2]
    assert_equal I18n.t("admin.diagnostics.statuses.paid"), row[3]
    assert_equal @career.title, row[4]
    assert_nil row[5]
    assert_equal Diagnostics::FitLevel.label("tres_forte"), row[6]
    assert_equal "Mobile Money", row[7]
    assert_equal [ "2000", "XOF" ], row[8..9]
  end

  test "a free or unconfirmed payment carries no amount" do
    free = Diagnostic.create!(user: @user, status: :paid)
    Payment.create!(user: @user, diagnostic: free, provider: :stripe, status: :confirmed, amount_cents: 0,
                    provider_payment_id: "#{Payment::FREE_ID_PREFIX}#{SecureRandom.hex(4)}")
    pending = Diagnostic.create!(user: @user, status: :pending_payment, created_at: 1.hour.ago)
    Payment.create!(user: @user, diagnostic: pending, provider: :pawapay, status: :pending, amount_cents: 200_000)

    _header, free_row, pending_row = rows

    assert_equal [ "Offert", nil, nil ], free_row[7..9]
    assert_equal [ "Mobile Money", nil, nil ], pending_row[7..9]
  end

  test "only exports the given scope" do
    Diagnostic.create!(user: @user, status: :in_progress)
    other = User.create!(email: "other#{SecureRandom.hex(3)}@test.com", password: "password123")
    Diagnostic.create!(user: other, status: :in_progress)

    assert_equal 2, rows.size
  end

  test "neutralizes cells a spreadsheet would read as a formula" do
    @user.update!(first_name: "=HYPERLINK(\"http://x\")", last_name: nil)
    Diagnostic.create!(user: @user, status: :in_progress)

    assert_equal "'=HYPERLINK(\"http://x\")", rows.last[1]
  end
end
