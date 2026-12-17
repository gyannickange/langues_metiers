require "test_helper"

class Admin::DiagnosticsControllerTest < ActionDispatch::IntegrationTest
  def setup
    @admin = User.create!(email: "admin#{SecureRandom.hex(4)}@test.com", password: "password123", role: :admin)
    @user  = User.create!(email: "diag#{SecureRandom.hex(4)}@test.com", password: "password123",
                           first_name: "Diag", last_name: "Test", city: "Cotonou",
                           country: "BJ", diploma: "Licence", employment_status: "Étudiant")
    @assessment = Assessment.create!(title: "Admin Diagnostics Show #{SecureRandom.hex(4)}", active: false)

    @disc_question = @assessment.diagnostic_questions.create!(kind: :disc, text: "Je décide vite.", disc_type: "D", position: 1)

    @primary   = Career.create!(title: "Traducteur #{SecureRandom.hex(4)}",
                                 status: :published, academic_field_slug: "langues", disc_types: [ "D" ], required_skills: [], affirmations: %w[a b])
    @secondary = Career.create!(title: "Interprète #{SecureRandom.hex(4)}",
                                 status: :published, academic_field_slug: "geo", disc_types: [ "I" ], required_skills: [])

    @diagnostic = Diagnostic.create!(user: @user, assessment: @assessment, status: :completed,
                                      primary_career: @primary, complementary_career: @secondary)
    @disc_answer = @diagnostic.diagnostic_answers.create!(diagnostic_question: @disc_question, dimension_slug: "D", answer_value: "4", points_awarded: 4)

    post user_session_path, params: { user: { email: @admin.email, password: "password123" } }
  end

  test "show renders the plain answer list without scoring badges for a legacy diagnostic" do
    @diagnostic.update!(score_data: {
      "top_career_ids" => [ { "id" => @primary.id, "score" => 3 }, { "id" => @secondary.id, "score" => 0 } ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_select ".bg-indigo-50", count: 0
    assert_select "details", count: 0
    assert_select "h4", text: /#{Regexp.escape(@disc_question.text)}/
  end

  test "show renders the score overview cards and affirmation row for a fully scored diagnostic" do
    @diagnostic.diagnostic_answers.create!(career: @primary, affirmation_index: 0, affirmation_text: "a",
                                            answer_value: "5", points_awarded: 5, effective_value: 5)
    @diagnostic.update!(score_data: {
      "dominant_disc_types"      => [ "D" ],
      "dominant_academic_fields" => [ "langues" ],
      "retained_careers" => [
        {
          "career_id" => @primary.id, "academic_field_slug" => "langues", "academic_field_score" => 80.0,
          "matched_disc_types" => [ "D" ], "disc_match_count" => 1,
          "skill_score" => 100.0, "missing_required_skills" => false, "affirmation_score" => 100.0, "final_score" => 100.0
        },
        {
          "career_id" => @secondary.id, "academic_field_slug" => "geo", "academic_field_score" => 50.0,
          "matched_disc_types" => [], "disc_match_count" => 0,
          "skill_score" => 0.0, "missing_required_skills" => true, "affirmation_score" => 0.0, "final_score" => 0.0
        }
      ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_select "details", count: 2
    assert_includes response.body, "Filtre de personnalité"
    assert_includes response.body, "ancien calcul 40/60"
    assert_includes response.body, "Métier 1 · « a (5/5) »"
    assert_select "[data-category='affirmation'][data-scored='true']"
  end

  test "show renders a confirmed payment" do
    Payment.create!(user: @user, diagnostic: @diagnostic, provider: :stripe, status: :confirmed)

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_select "span", text: /Payé · Carte bancaire/
  end

  test "a free testing payment is shown as offered, without an amount" do
    Payment.create!(user: @user, diagnostic: @diagnostic, provider: :stripe, status: :confirmed,
                    provider_payment_id: "#{Payment::FREE_ID_PREFIX}abcd")

    get admin_diagnostic_path(@diagnostic)

    assert_select "span", text: "Payé · Offert"
  end

  test "index lists every status by default and filters by the chosen status" do
    other_user = User.create!(email: "other#{SecureRandom.hex(4)}@test.com", password: "password123",
                              first_name: "Awa", last_name: "Koné")
    pending = Diagnostic.create!(user: other_user, status: :pending_payment)

    get admin_diagnostics_path

    assert_response :success
    assert_select "a[href=?]", admin_diagnostic_path(@diagnostic)
    assert_select "a[href=?]", admin_diagnostic_path(pending)
    assert_select "a[aria-current='page']", text: "Tous"

    get admin_diagnostics_path(status: "pending_payment")

    assert_select "a[href=?]", admin_diagnostic_path(pending)
    assert_select "a[href=?]", admin_diagnostic_path(@diagnostic), count: 0
    assert_select "a[aria-current='page']", text: "Attente de paiement"
  end

  test "index ignores an unknown status filter" do
    get admin_diagnostics_path(status: "bogus")

    assert_response :success
    assert_select "a[href=?]", admin_diagnostic_path(@diagnostic)
  end

  test "index searches candidates by name or e-mail and keeps the status filter" do
    other_user = User.create!(email: "awa#{SecureRandom.hex(4)}@test.com", password: "password123",
                              first_name: "Awa", last_name: "Koné")
    other = Diagnostic.create!(user: other_user, status: :completed)

    get admin_diagnostics_path(q: "diag test")

    assert_select "a[href=?]", admin_diagnostic_path(@diagnostic)
    assert_select "a[href=?]", admin_diagnostic_path(other), count: 0

    get admin_diagnostics_path(q: other_user.email.upcase, status: "completed")

    assert_select "a[href=?]", admin_diagnostic_path(other)
    assert_select "a[href=?]", admin_diagnostic_path(@diagnostic), count: 0
    assert_select "input[name='status'][value='completed']"
  end

  test "index treats SQL wildcards in the search as plain text" do
    get admin_diagnostics_path(q: "%")

    assert_response :success
    assert_select "a[href=?]", admin_diagnostic_path(@diagnostic), count: 0
    assert_includes response.body, "Aucun diagnostic ne correspond"
  end

  test "show draws the interest and DISC bars and flags a disagreement" do
    AcademicField.find_or_create_by!(slug: "langues") { |field| field.name = "Langues" }
    @diagnostic.update!(feedback: "pas_vraiment", score_data: {
      "academic_field_scores"    => { "langues" => 82.0, "geo" => 40.0 },
      "dominant_academic_fields" => [ "langues" ],
      "disc_scores"              => { "I" => 78.0, "D" => 69.0 },
      "dominant_disc_types"      => [ "I" ],
      "retained_careers" => [
        { "career_id" => @primary.id, "academic_field_slug" => "langues", "academic_field_score" => 82.0,
          "skill_score" => 90.0, "affirmation_score" => 70.0, "skills_ready" => true, "fit_level" => "tres_forte" },
        { "career_id" => @secondary.id, "academic_field_slug" => "geo", "academic_field_score" => 40.0,
          "skill_score" => 30.0, "affirmation_score" => 50.0, "skills_ready" => false, "fit_level" => "a_explorer" }
      ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_select "h2#interests-title", text: "Intérêts"
    assert_select "span.font-semibold", text: "Langues"
    assert_select "h2#disc-title", text: "Personnalité DISC"
    assert_select "div.bg-disc-i[style='width: 78%']"
    assert_select "span", text: "Principal"
    assert_select "span", text: "Complémentaire"
    assert_select "dd.text-fit-explore", text: "Oui"
    assert_includes response.body, "Rapport PDF pas encore généré"
  end

  test "show renders the answer filter bar with category data attributes on each row" do
    @diagnostic.update!(score_data: {
      "dominant_disc_types"      => [ "D" ],
      "dominant_academic_fields" => [ "langues" ],
      "retained_careers" => [
        {
          "career_id" => @primary.id, "academic_field_slug" => "langues", "academic_field_score" => 80.0,
          "matched_disc_types" => [ "D" ], "disc_match_count" => 1,
          "skill_score" => 100.0, "missing_required_skills" => false, "affirmation_score" => 100.0, "final_score" => 100.0
        },
        {
          "career_id" => @secondary.id, "academic_field_slug" => "geo", "academic_field_score" => 50.0,
          "matched_disc_types" => [], "disc_match_count" => 0,
          "skill_score" => 0.0, "missing_required_skills" => true, "affirmation_score" => 0.0, "final_score" => 0.0
        }
      ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_select "[data-controller='answer-filter']"
    assert_select "[data-answer-filter-filter-param='disc']"
    assert_select "[data-answer-filter-filter-param='scored']"
    assert_select "[data-answer-filter-filter-param='affirmation']"
    assert_select "button[aria-pressed='true'][data-answer-filter-filter-param='all']"
    assert_select "[data-answer-filter-target='empty']"
    assert_select "[data-category='disc'][data-scored='true']"
  end

  test "show exposes career filters and readable answer contributions" do
    @diagnostic.update!(score_data: {
      "dominant_disc_types"      => [ "D" ],
      "dominant_academic_fields" => [ "langues" ],
      "retained_careers" => [
        {
          "career_id" => @primary.id, "academic_field_slug" => "langues", "academic_field_score" => 80.0,
          "matched_disc_types" => [ "D" ], "disc_match_count" => 1,
          "skill_score" => 100.0, "missing_required_skills" => false, "affirmation_score" => 100.0, "final_score" => 100.0
        },
        {
          "career_id" => @secondary.id, "academic_field_slug" => "geo", "academic_field_score" => 50.0,
          "matched_disc_types" => [], "disc_match_count" => 0,
          "skill_score" => 0.0, "missing_required_skills" => true, "affirmation_score" => 0.0, "final_score" => 0.0
        }
      ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_select "[data-answer-filter-filter-param='career-#{@primary.id}']"
    assert_includes response.body, "Type DISC Dominant retenu"
    assert_includes response.body, "Filtre de personnalité"
    assert_includes response.body, "Choix de l’utilisateur"
  end

  test "show does not crash when the diagnostic has career-affirmation answers with no diagnostic_question" do
    career = Career.create!(title: "Analyste #{SecureRandom.hex(4)}", status: :published, affirmations: [ "Ça me ressemble." ])
    @diagnostic.diagnostic_answers.create!(career: career, affirmation_index: 0, affirmation_text: "Ça me ressemble.",
                                            answer_value: "5", points_awarded: 5, effective_value: 5)

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
  end

  test "show summarises the finalists, the rule, the quality checks and the candidate's answer" do
    career = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published)
    d = Diagnostic.create!(
      user: @user, status: :paid, feedback: "oui",
      score_data: {
        "retained_careers" => [ { "career_id" => career.id, "academic_field_score" => 75.0, "skill_score" => 75.0,
                                  "affirmation_score" => 70.0, "affirmation_level" => "forte",
                                  "skills_ready" => true, "fit_level" => "tres_forte" } ],
        "ranking_rule" => "affinite_puis_competences",
        "quality" => { "straight_lining_steps" => [], "reverse_items_consistent" => 7, "reverse_items_total" => 8,
                       "duration_minutes" => 24, "needs_review" => false }
      }
    )

    get admin_diagnostic_path(d)

    assert_response :success
    assert_select "h2", text: "Adéquation des finalistes"
    assert_match(/Classement par affinité/, response.body)
    assert_match(/Déjà là/, response.body)
    assert_match(/7 sur 8/, response.body)
    assert_match(/Oui, tout à fait/, response.body)
    assert_no_match(/Pondération|points finaux/, response.body)
  end

  test "show audits a new-method diagnostic with levels and the new rules" do
    @diagnostic.update!(score_data: {
      "dominant_disc_types"      => [ "D" ],
      "dominant_academic_fields" => [ "langues", "geo", "socio" ],
      "ranking_rule"             => "affinite_puis_competences",
      "retained_careers" => [
        { "career_id" => @primary.id, "academic_field_slug" => "langues", "academic_field_score" => 80.0,
          "matched_disc_types" => [ "D" ], "disc_match_count" => 1, "skill_score" => 100.0, "affirmation_score" => 100.0,
          "affirmation_level" => "tres_forte", "skills_ready" => true, "fit_level" => "tres_forte" },
        { "career_id" => @secondary.id, "academic_field_slug" => "geo", "academic_field_score" => 50.0,
          "matched_disc_types" => [], "disc_match_count" => 0, "skill_score" => 0.0, "affirmation_score" => 25.0,
          "affirmation_level" => "a_explorer", "skills_ready" => false, "fit_level" => "a_explorer" }
      ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_includes response.body, "Départage dans une filière"
    assert_includes response.body, "Classe les métiers"
    assert_no_match(/points finaux|Compétences \(40%\)|Filtre de personnalité|bonus au score/, response.body)
  end

  test "show keeps the former rules for a legacy diagnostic" do
    @diagnostic.update!(score_data: {
      "dominant_disc_types" => [ "D" ], "dominant_academic_fields" => [ "langues" ],
      "retained_careers" => [
        { "career_id" => @primary.id, "academic_field_score" => 80.0, "matched_disc_types" => [ "D" ], "disc_match_count" => 1,
          "skill_score" => 100.0, "affirmation_score" => 100.0, "final_score" => 100.0 },
        { "career_id" => @secondary.id, "academic_field_score" => 50.0, "matched_disc_types" => [], "disc_match_count" => 0,
          "skill_score" => 0.0, "affirmation_score" => 0.0, "final_score" => 0.0 }
      ]
    })

    get admin_diagnostic_path(@diagnostic)

    assert_response :success
    assert_includes response.body, "ancien calcul 40/60"
    assert_includes response.body, "40% du score final"
  end
end
