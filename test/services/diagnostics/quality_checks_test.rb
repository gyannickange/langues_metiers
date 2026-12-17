require "test_helper"

class Diagnostics::QualityChecksTest < ActiveSupport::TestCase
  def setup
    user = User.create!(email: "qc#{SecureRandom.hex(3)}@test.com", password: "password123")
    @assessment = Assessment.create!(title: "QC #{SecureRandom.hex(3)}", active: false)
    @diagnostic = Diagnostic.create!(user: user, assessment: @assessment, status: :in_progress)
    @diagnostic.update_column(:created_at, 30.minutes.ago)
    @position = 0
  end

  test "flags a step where every answer is the same" do
    4.times { answer!(kind: :interest, raw: 3, academic_field_slug: "langues") }
    assert_equal [ "interest" ], checks["straight_lining_steps"]
    assert checks["needs_review"]
  end

  test "does not flag identical answers on a step with fewer than 4 items" do
    3.times { answer!(kind: :interest, raw: 3, academic_field_slug: "langues") }
    assert_equal [], checks["straight_lining_steps"]
  end

  test "counts reverse-scored items consistent with the direct items of the same DISC type" do
    3.times { answer!(kind: :disc, raw: 5, disc_type: "D") }
    answer!(kind: :disc, raw: 1, disc_type: "D", reverse: true) # 5 once reversed: consistent
    3.times { answer!(kind: :disc, raw: 4, disc_type: "I") }
    answer!(kind: :disc, raw: 5, disc_type: "I", reverse: true) # 1 once reversed: inconsistent
    assert_equal 1, checks["reverse_items_consistent"]
    assert_equal 2, checks["reverse_items_total"]
    assert checks["needs_review"]
  end

  test "flags a run shorter than 8 minutes" do
    @diagnostic.update_column(:created_at, 5.minutes.ago)
    assert_equal 5, checks["duration_minutes"]
    assert checks["needs_review"]
  end

  test "a run without any anomaly does not need review" do
    [ 1, 3, 5, 4 ].each { |raw| answer!(kind: :interest, raw: raw, academic_field_slug: "langues") }
    assert_equal [], checks["straight_lining_steps"]
    assert_equal 0, checks["reverse_items_total"]
    assert_equal false, checks["needs_review"]
  end

  private

  def checks = Diagnostics::QualityChecks.call(@diagnostic.reload, finished_at: Time.current)

  def answer!(kind:, raw:, reverse: false, **attrs)
    question = @assessment.diagnostic_questions.create!(kind: kind, text: "Q#{@position += 1}", position: @position, reverse_scored: reverse, **attrs)
    @diagnostic.diagnostic_answers.create!(diagnostic_question: question, answer_value: raw.to_s, points_awarded: raw,
                                           effective_value: Diagnostics::LikertScoring.effective_value(raw, reverse_scored: reverse))
  end
end
