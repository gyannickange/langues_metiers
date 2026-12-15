require "test_helper"

class Diagnostics::ResultsPresenterLevelsTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "lv#{SecureRandom.hex(3)}@test.com", password: "password123", priority: "international")
    @careers = 3.times.map { |i| Career.create!(title: "Métier #{i} #{SecureRandom.hex(3)}", status: :published) }
    entries = @careers.zip(%w[tres_forte forte a_explorer]).map do |career, level|
      { "career_id" => career.id, "fit_level" => level, "affirmation_level" => (level == "a_explorer" ? "a_explorer" : "tres_forte"),
        "skills_ready" => level == "tres_forte", "affirmation_score" => 80.0, "skill_score" => 50.0 }
    end
    @diagnostic = Diagnostic.create!(
      user: @user, status: :paid, primary_career: @careers[0], complementary_career: @careers[1],
      score_data: { "retained_careers" => entries, "other_tracks" => [ @careers[2].id ], "dominant_disc_types" => [ "S" ] }
    )
    @presenter = Diagnostics::ResultsPresenter.new(@diagnostic)
  end

  test "fit_level_for gives each career's level" do
    assert_equal "tres_forte", @presenter.fit_level_for(@careers[0])
    assert_equal "forte", @presenter.fit_level_for(@careers[1])
  end

  test "sub_levels_for shows affinity and skills separately" do
    assert_equal [ { label: "Affinité avec le métier", text: "Très forte" }, { label: "Compétences", text: "Déjà là" } ],
                 @presenter.sub_levels_for(@careers[0])
    assert_equal [ { label: "Affinité avec le métier", text: "Très forte" }, { label: "Compétences", text: "À développer" } ],
                 @presenter.sub_levels_for(@careers[1])
  end

  test "other_tracks lists the other tracks with their level" do
    assert_equal [ { career: @careers[2], level: "a_explorer" } ], @presenter.other_tracks
  end

  test "other_tracks skips a career that no longer exists" do
    @diagnostic.score_data["other_tracks"] << SecureRandom.uuid
    @diagnostic.save!
    assert_equal [ @careers[2] ], Diagnostics::ResultsPresenter.new(@diagnostic).other_tracks.map { |track| track[:career] }
  end

  test "DISC is presented as a style that ruled out no career" do
    factor = @presenter.explanation_factors.find { |f| f[:key] == :disc }
    assert_match(/n’a écarté aucun métier/, factor[:text])
  end

  test "priority_label and disclaimer" do
    assert_equal "Travailler à l'international", @presenter.priority_label
    assert_match(/aide à la réflexion, pas un test psychologique/, @presenter.disclaimer)
  end

  test "a legacy diagnostic without levels breaks nothing" do
    @diagnostic.update!(score_data: {})
    presenter = Diagnostics::ResultsPresenter.new(@diagnostic)
    assert_nil presenter.fit_level_for(@careers[0])
    assert_equal [], presenter.sub_levels_for(@careers[0])
    assert_equal [], presenter.other_tracks
  end
end
