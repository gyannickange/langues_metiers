require "test_helper"

class DiagnosticContentTest < ActiveSupport::TestCase
  SEED_ASSESSMENT = "Diagnostic Langues & Métiers".freeze

  def setup
    silence_seeds { Rails.application.load_seed }
    @assessment = Assessment.find_by!(title: SEED_ASSESSMENT)
  end

  test "4 active interest questions per academic field" do
    counts = @assessment.diagnostic_questions.interest.active.reorder(nil).group(:academic_field_slug).count
    AcademicField.pluck(:slug).each { |slug| assert_equal 4, counts[slug], "field #{slug}" }
  end

  test "8 active DISC questions per type, 2 of them reverse-scored" do
    disc = @assessment.diagnostic_questions.disc.active
    %w[D I S C].each do |type|
      assert_equal 8, disc.where(disc_type: type).count, "type #{type}"
      assert_equal 2, disc.where(disc_type: type, reverse_scored: true).count, "type #{type}, reverse-scored"
    end
  end

  test "active question positions are unique per kind" do
    %w[interest disc].each do |kind|
      positions = @assessment.diagnostic_questions.where(kind: kind).active.pluck(:position)
      assert_equal positions.uniq.size, positions.size, kind
    end
  end

  test "4 affirmations per career, the last one reverse-scored, never naming the career" do
    Career.diagnostic.published.find_each do |career|
      assert_equal 4, career.affirmations.size, career.title
      assert_equal [ 3 ], career.reverse_affirmation_indexes, career.title
      career.affirmations.each { |text| assert_no_match(/#{Regexp.escape(career.title)}/i, text) }
    end
  end

  test "every skill required by a career has a situation that does not contain its name" do
    slugs = Career.diagnostic.published.flat_map(&:required_skills).uniq
    Skill.where(slug: slugs).find_each do |skill|
      assert skill.situation.present?, skill.slug
      assert_no_match(/#{Regexp.escape(skill.name)}/i, skill.situation, skill.slug)
    end
  end

  test "no interest question names a career" do
    titles = Career.diagnostic.published.pluck(:title)
    @assessment.diagnostic_questions.interest.active.pluck(:text).each do |text|
      titles.each { |title| assert_no_match(/#{Regexp.escape(title)}/i, text) }
    end
  end

  test "re-running the seeds creates no duplicate question" do
    assert_no_difference -> { DiagnosticQuestion.count } do
      silence_seeds { Rails.application.load_seed }
    end
  end

  test "a retired question is deactivated, keeps its text and its recorded answers" do
    old = @assessment.diagnostic_questions.create!(kind: :interest, text: "Ancienne question", academic_field_slug: "langues", position: 99, active: true)
    user = User.create!(email: "seed#{SecureRandom.hex(3)}@test.com", password: "password123")
    diagnostic = Diagnostic.create!(user: user, assessment: @assessment)
    answer = diagnostic.diagnostic_answers.create!(diagnostic_question: old, answer_value: "4", points_awarded: 4, effective_value: 4)

    silence_seeds { Rails.application.load_seed }

    assert_not old.reload.active?
    assert_equal "Ancienne question", old.text
    assert_equal old.id, answer.reload.diagnostic_question_id
  end

  test "a situation edited in the back office is not overwritten" do
    skill = Skill.find_by!(slug: "negociation")
    skill.update!(situation: "Texte revu par l'équipe.")

    silence_seeds { Rails.application.load_seed }

    assert_equal "Texte revu par l'équipe.", skill.reload.situation
  end

  private

  def silence_seeds(&block)
    original = $stdout
    $stdout = StringIO.new
    block.call
  ensure
    $stdout = original
  end
end
