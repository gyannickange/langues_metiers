require "test_helper"

class Admin::DashboardStatsTest < ActiveSupport::TestCase
  include ActiveSupport::Testing::TimeHelpers

  def setup
    @user = User.create!(email: "stats#{SecureRandom.hex(3)}@test.com", password: "password123")
    @assessment = Assessment.create!(title: "Stats #{SecureRandom.hex(3)}", active: false)
    @disc_question = @assessment.diagnostic_questions.create!(kind: :disc, text: "Je décide vite.", disc_type: "D", position: 1)
    @career = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues")
  end

  def diagnostic(**attributes)
    Diagnostic.create!({ user: @user, assessment: @assessment, status: :in_progress }.merge(attributes))
  end

  test "an unknown period falls back to 30 days and the window excludes older diagnostics" do
    recent = diagnostic
    old = diagnostic(created_at: 40.days.ago)

    stats = Admin::DashboardStats.new(period: "bogus")

    assert_equal "30", stats.period
    assert_includes stats.scope, recent
    assert_not_includes stats.scope, old
    assert_includes Admin::DashboardStats.new(period: "all").scope, old
  end

  test "the funnel counts each diagnostic at the furthest step it reached" do
    diagnostic # interests only
    with_disc = diagnostic
    with_disc.diagnostic_answers.create!(diagnostic_question: @disc_question, answer_value: "4", points_awarded: 4)
    diagnostic(skill_levels: { "x" => 2 })
    with_affirmation = diagnostic
    with_affirmation.diagnostic_answers.create!(career: @career, affirmation_index: 0, affirmation_text: "a", answer_value: "4", points_awarded: 4)
    diagnostic(status: :pending_payment, completed_at: Time.current)
    diagnostic(status: :paid, completed_at: Time.current)

    stats = Admin::DashboardStats.new(period: "30")

    assert_equal({ interest: 6, disc: 5, skills: 4, validation: 3, payment: 2, paid: 1 }, stats.funnel)
    assert_equal 33, stats.completion_rate
    assert_equal [ :payment, :paid, 50 ], stats.worst_drop
    assert_nil stats.drop_from_previous(:interest)
    assert_equal 17, stats.drop_from_previous(:disc)
  end

  test "started_delta compares with the previous window and is nil without one" do
    2.times { diagnostic }
    diagnostic(created_at: 10.days.ago)

    assert_equal 100, Admin::DashboardStats.new(period: "7").started_delta
    assert_nil Admin::DashboardStats.new(period: "90").started_delta
    assert_nil Admin::DashboardStats.new(period: "all").started_delta
  end

  test "revenue counts confirmed payments only and the Mobile Money failure rate uses pawapay payments" do
    Payment.create!(user: @user, diagnostic: diagnostic(status: :paid), provider: :pawapay, status: :confirmed, amount_cents: 300_000)
    Payment.create!(user: @user, diagnostic: diagnostic, provider: :pawapay, status: :failed, amount_cents: 300_000)
    Payment.create!(user: @user, diagnostic: diagnostic(status: :paid), provider: :stripe, status: :confirmed, amount_cents: 300_000)

    stats = Admin::DashboardStats.new(period: "30")

    assert_equal 6_000, stats.revenue
    assert_equal 2, stats.paid_count
    assert_equal({ "stripe" => 1, "pawapay" => 1 }, stats.provider_counts)
    assert_equal 50, stats.mobile_money_failure_rate
  end

  test "free testing payments are not counted as revenue nor as card payments" do
    Payment.create!(user: @user, diagnostic: diagnostic(status: :paid), provider: :stripe, status: :confirmed,
                    provider_payment_id: "#{Payment::FREE_ID_PREFIX}abcd", amount_cents: 300_000)

    stats = Admin::DashboardStats.new(period: "30")

    assert_equal 0, stats.revenue
    assert_equal({ "stripe" => 0, "pawapay" => 0 }, stats.provider_counts)
  end

  test "the backlog counts old pending payments, stalled diagnostics and profiles to review" do
    travel_to 2.days.ago do
      Payment.create!(user: @user, diagnostic: diagnostic(status: :pending_payment), provider: :pawapay, status: :pending)
      diagnostic
    end
    Payment.create!(user: @user, diagnostic: diagnostic(status: :pending_payment), provider: :pawapay, status: :pending)
    diagnostic
    diagnostic(status: :paid, completed_at: Time.current, score_data: { "quality" => { "needs_review" => true } })

    stats = Admin::DashboardStats.new(period: "7")

    assert_equal 1, stats.pending_payments_count
    assert_equal 1, stats.stalled_count
    assert_equal 1, stats.needs_review_count
  end

  test "dominant fields, DISC shares and the most frequent combination come from the scored diagnostics" do
    AcademicField.find_or_create_by!(slug: "langues") { |field| field.name = "Langues" }
    diagnostic(score_data: { "dominant_academic_fields" => [ "langues", "geo" ], "dominant_disc_types" => [ "I", "C" ] })
    diagnostic(score_data: { "dominant_academic_fields" => [ "langues" ], "dominant_disc_types" => [ "I", "C" ] })
    diagnostic(score_data: { "dominant_academic_fields" => [ "socio" ], "dominant_disc_types" => [ "D", "I" ] })
    diagnostic

    stats = Admin::DashboardStats.new(period: "30")

    assert_equal({ label: "Langues", percent: 67 }, stats.dominant_fields.first)
    assert_equal [ [ "D", 33 ], [ "I", 67 ], [ "S", 0 ], [ "C", 0 ] ], stats.disc_shares
    assert_equal "I·C", stats.top_disc_combo
  end

  test "an empty period gives no rates instead of dividing by zero" do
    stats = Admin::DashboardStats.new(period: "7")

    assert_equal 0, stats.started
    assert_nil stats.completion_rate
    assert_nil stats.positive_feedback_rate
    assert_nil stats.mobile_money_failure_rate
    assert_nil stats.worst_drop
    assert_empty stats.dominant_fields
    assert_nil stats.top_disc_combo
  end
end
