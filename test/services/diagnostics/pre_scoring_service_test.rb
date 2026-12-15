require "test_helper"

class Diagnostics::PreScoringServiceTest < ActiveSupport::TestCase
  # Interest answer (1 to 5) given to each field: 100, 75, 50 and 25 once normalized to 100.
  FIELDS = { "langues" => 5, "geo" => 4, "socio" => 3, "lettres" => 2 }.freeze

  def setup
    FIELDS.keys.each_with_index do |slug, i|
      AcademicField.find_or_create_by!(slug: slug) { |f| f.name = slug.capitalize; f.position = i + 1 }
    end
    @user = User.create!(email: "pre#{SecureRandom.hex(4)}@test.com", password: "password123",
                         first_name: "Pre", last_name: "Test", city: "Cotonou",
                         country: "BJ", diploma: "Licence", employment_status: "Étudiant")
    @assessment = Assessment.create!(title: "Pre #{SecureRandom.hex(4)}", active: false)
    @diagnostic = Diagnostic.create!(user: @user, assessment: @assessment, status: :in_progress)

    position = 0
    FIELDS.each do |slug, value|
      question = @assessment.diagnostic_questions.create!(kind: :interest, text: "Intérêt #{slug}", academic_field_slug: slug, position: position += 1)
      answer!(question, value, slug)
    end
    { "D" => 5, "I" => 4, "S" => 2, "C" => 1 }.each do |type, value|
      question = @assessment.diagnostic_questions.create!(kind: :disc, text: "DISC #{type}", disc_type: type, position: position += 1)
      answer!(question, value, type)
    end

    # Dominant DISC types: D and I.
    @langues = [ career!("langues", [ "C" ]), career!("langues", [ "D" ]), career!("langues", [ "D" ]) ]
    @geo     = 3.times.map { career!("geo", [ "S" ]) }
    @socio   = 2.times.map { career!("socio", [ "I" ]) }
    @lettres = career!("lettres", [ "D" ])
  end

  test "keeps the 3 strongest academic fields" do
    call
    assert_equal %w[langues geo socio], score_data["dominant_academic_fields"]
  end

  test "keeps 5 finalists: 2, 2 then 1 by field rank" do
    call
    assert_equal 5, finalists.size
    assert_equal({ "langues" => 2, "geo" => 2, "socio" => 1 }, finalists.map { |e| e["academic_field_slug"] }.tally)
  end

  test "DISC does not filter: a career with no shared type can be a finalist" do
    call
    geo_ids = @geo.map(&:id)
    assert finalists.any? { |e| geo_ids.include?(e["career_id"]) && e["disc_match_count"].zero? }
  end

  test "DISC breaks ties between careers of the same field" do
    call
    langues_ids = finalists.select { |e| e["academic_field_slug"] == "langues" }.map { |e| e["career_id"] }
    assert_not_includes langues_ids, @langues.first.id
  end

  test "orders finalists by field interest" do
    call
    scores = finalists.map { |e| e["academic_field_score"] }
    assert_equal scores.sort.reverse, scores
  end

  test "fills with the best remaining career when a field lacks careers" do
    @geo.drop(1).each(&:destroy!)
    call
    assert_equal 5, finalists.size
    assert_equal 1, finalists.count { |e| e["academic_field_slug"] == "geo" }
    assert_includes finalists.map { |e| e["career_id"] }, @langues.first.id
  end

  test "no longer stores a fallback key" do
    call
    assert finalists.none? { |e| e.key?("fallback") }
  end

  test "raises InsufficientCareersError with fewer than 2 careers in the 3 fields" do
    Career.where(academic_field_slug: %w[langues geo socio]).where.not(id: @langues.last.id).destroy_all
    assert_raises(Diagnostics::PreScoringService::InsufficientCareersError) { call }
  end

  test "does not change the diagnostic status" do
    call
    assert @diagnostic.reload.in_progress?
  end

  private

  def call = Diagnostics::PreScoringService.call(@diagnostic)
  def score_data = @diagnostic.reload.score_data
  def finalists = score_data["retained_careers"]

  def answer!(question, value, dimension)
    @diagnostic.diagnostic_answers.create!(diagnostic_question: question, dimension_slug: dimension,
                                           answer_value: value.to_s, points_awarded: value, effective_value: value)
  end

  def career!(slug, disc_types)
    Career.create!(title: "#{slug} #{SecureRandom.hex(4)}", status: :published, academic_field_slug: slug, disc_types: disc_types)
  end
end
