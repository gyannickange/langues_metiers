require "test_helper"
require "minitest/mock"

class DiagnosticsControllerTest < ActionDispatch::IntegrationTest
  def setup
    @user  = User.create!(email: "ctrl#{SecureRandom.hex(4)}@test.com", password: "password123",
                          first_name: "Test", last_name: "User", city: "Cotonou",
                          country: "BJ", diploma: "Licence", employment_status: "Étudiant")
    @assessment = Assessment.create!(title: "Diagnostic Test #{SecureRandom.hex(4)}", active: true)
  end

  test "GET new redirects unauthenticated users to sign-in" do
    get new_diagnostic_path
    assert_redirected_to new_user_session_path
  end

  test "GET new redirects to interest collection path for authenticated user" do
    sign_in @user
    assert_no_difference "Diagnostic.count" do
      get new_diagnostic_path
    end
    assert_redirected_to interest_diagnostics_path
  end

  test "GET interest renders Likert questions for in_progress diagnostic" do
    sign_in @user
    @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Les langues m'attirent.", academic_field_slug: "langues", position: 1
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)
    get interest_diagnostic_path(d)
    assert_response :success
    assert_select "fieldset", count: 1
    assert_select "legend", text: /Les langues m'attirent/
    assert_select "input[type='radio'][value='1']", count: 1
    assert_select "input[type='radio'][value='5']", count: 1
  end

  test "GET interest renders Likert scale labels" do
    sign_in @user
    @assessment.diagnostic_questions.create!(
      kind: :interest, text: "L'espace m'attire.", academic_field_slug: "geo", position: 1
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)
    get interest_diagnostic_path(d)
    assert_response :success
    assert_includes response.body, "Je n&#39;aimerais pas du tout"
    assert_includes response.body, "J&#39;aimerais beaucoup"
  end

  test "GET disc renders for diagnostic with interest answers" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1
    )
    @assessment.diagnostic_questions.create!(
      kind: :disc, text: "Je prends des initiatives.", disc_type: "D", position: 2
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)
    d.diagnostic_answers.create!(
      diagnostic_question: q, dimension_slug: "langues", answer_value: "3", points_awarded: 3
    )
    get disc_diagnostic_path(d)
    assert_response :success
    assert_select "fieldset", count: 1
    assert_select "fieldset.diagnostic-motion-item"
    assert_select ".peer-focus-visible\\:ring-2", count: 5
  end

  test "GET validation shows shuffled affirmations without any career title" do
    sign_in @user
    c1 = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[A1 A2])
    c2 = Career.create!(title: "Guide #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[B1 B2])

    get validation_diagnostic_path(diagnostic_with_finalists(c1, c2))

    assert_response :success
    assert_select "h1", text: "Ces affirmations vous ressemblent-elles\u00A0?"
    assert_select "fieldset", count: 4
    assert_select "input[type='submit'][value*='paiement']"
    assert_no_match(/#{Regexp.escape(c1.title)}|#{Regexp.escape(c2.title)}/, response.body)
  end

  test "GET validation numbers affirmations from 1 across the whole page" do
    sign_in @user
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[A1 A2])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[B1 B2])

    get validation_diagnostic_path(diagnostic_with_finalists(c1, c2))

    assert_equal %w[1. 2. 3. 4.], css_select("legend span").map { |node| node.text.strip }
  end

  test "POST submit_validation reverses the rating of a reverse-scored affirmation" do
    sign_in @user
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[A1 A2], reverse_affirmation_indexes: [ 1 ])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[B1])
    d = diagnostic_with_finalists(c1, c2)

    post submit_validation_diagnostic_path(d), params: { affirmations: { c1.id => { "0" => "5", "1" => "2" }, c2.id => { "0" => "3" } } }

    assert_equal 5, d.diagnostic_answers.find_by(career: c1, affirmation_index: 0).effective_value
    answer = d.diagnostic_answers.find_by(career: c1, affirmation_index: 1)
    assert_equal [ 2, 4 ], [ answer.points_awarded, answer.effective_value ]
  end

  test "GET interest uses the liking scale, and the other steps keep the identity scale" do
    sign_in @user
    @assessment.diagnostic_questions.create!(kind: :interest, text: "Traduire un document.", academic_field_slug: "langues", position: 1)
    @assessment.diagnostic_questions.create!(kind: :disc, text: "Je décide vite.", disc_type: "D", position: 2)
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)

    get interest_diagnostic_path(d)
    assert_includes response.body, "Je n&#39;aimerais pas du tout"
    assert_includes response.body, "J&#39;aimerais beaucoup"
    assert_includes response.body, "indiquez si vous aimeriez la faire"
    assert_not_includes response.body, "pas du tout moi) à 5"

    get disc_diagnostic_path(d)
    assert_includes response.body, "Pas du tout moi"
    assert_not_includes response.body, "J&#39;aimerais beaucoup"
  end

  test "GET results blocked for pending_payment diagnostic" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :pending_payment, assessment: @assessment)
    get results_diagnostic_path(d)
    assert_redirected_to pay_diagnostic_path(d)
  end

  test "GET pay shows the free testing offer without payment methods" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :pending_payment, assessment: @assessment)

    get pay_diagnostic_path(d)

    assert_response :success
    assert_includes response.body, "2 000 F CFA"
    assert_includes response.body, "0 F CFA"
    assert_select "button", text: /Accéder gratuitement à mes résultats/
    assert_select "h2", text: /Payer par carte bancaire/, count: 0
    assert_select "h2", text: /Payer par Mobile Money/, count: 0
  end

  test "GET pay shows the free offer in the mockup layout" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :pending_payment, assessment: @assessment)

    get pay_diagnostic_path(d)

    assert_response :success
    assert_select "header span", text: "Diagnostic terminé"
    assert_select "section.bg-secondary[aria-label*='2 000 F CFA'] s", text: "2 000 F CFA"
    assert_select "section.bg-secondary .text-highlight", text: "0 F CFA"
    assert_select "h1", text: "Votre diagnostic est offert"
    assert_select "form[action='#{process_payment_diagnostic_path(d)}'] div.sticky button[data-turbo-submits-with]", count: 1
  end

  test "GET pay shows the Mobile Money and card choices when the diagnostic is not free" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :pending_payment, assessment: @assessment)
    MobileOperator.create!(name: "MTN Mobile Money", code: "MTN_MOMO_BJ_#{SecureRandom.hex(2)}", country_code: "BJ")

    Diagnostic.stub(:price, 2_000) do
      get pay_diagnostic_path(d)
    end

    assert_response :success
    assert_select "header a[aria-label]", count: 1
    assert_select "input[type='radio'][name='pay_method'][value='momo'][checked]"
    assert_select "input[type='radio'][name='pay_method'][value='card']"
    assert_select "form input[name='payment_method'][value='pawapay']"
    assert_select "form input[name='payment_method'][value='stripe']"
    assert_select "input[type='radio'][name='operator_code']", minimum: 1
    assert_select "input[type='tel'][name='phone'][required]"
    assert_select "button", text: "Payer 2 000 F CFA"
    assert_select "button", text: "Continuer vers le paiement"
  end

  test "POST process_payment unlocks a free diagnostic without an external payment" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :pending_payment, assessment: @assessment)

    assert_difference "Payment.count", 1 do
      post process_payment_diagnostic_path(d)
    end

    assert_redirected_to results_diagnostic_path(d)
    assert d.reload.paid?
    assert d.payment.confirmed?
    assert d.payment.free?
    assert_equal 0, d.payment.amount_cents
  end

  test "GET results renders honest empty states for sparse diagnostic data" do
    sign_in @user
    career = Career.create!(title: "Analyste", status: :published)
    d = Diagnostic.create!(
      user: @user,
      status: :completed,
      assessment: @assessment,
      primary_career: career,
      score_data: nil
    )

    get results_diagnostic_path(d)

    assert_response :success
    assert_select "h2", text: /Analyste/
    assert_select "[data-controller='pdf-status']", count: 0
    assert_select "p", text: /Aucune compétence clé n'est encore renseignée/
    assert_select "p", text: /Aucun axe de développement n'est encore renseigné/
    assert_not_includes response.body, "Analyse Stratégique"
    assert_not_includes response.body, "Stratège de projet"
  end

  test "GET results follows the mockup: fit levels, other tracks, numbered axes and first action" do
    sign_in @user
    main = Career.create!(title: "Chargé de communication", status: :published, required_skills: [], first_action: "Contacter trois agences.")
    main.trajectories.create!(axe_1: "Premier axe", axe_2: "Deuxième axe", axe_3: "")
    complement = Career.create!(title: "Interprète", status: :published, required_skills: [])
    other = Career.create!(title: "UX Writer", status: :published, required_skills: [])
    d = Diagnostic.create!(
      user: @user, status: :completed, assessment: @assessment,
      primary_career: main, complementary_career: complement, completed_at: Time.zone.local(2026, 12, 15, 10),
      score_data: {
        "retained_careers" => [
          { "career_id" => main.id, "fit_level" => "tres_forte", "affirmation_level" => "tres_forte", "skills_ready" => true },
          { "career_id" => complement.id, "fit_level" => "forte", "affirmation_level" => "forte", "skills_ready" => false },
          { "career_id" => other.id, "fit_level" => "a_explorer", "affirmation_level" => "a_explorer", "skills_ready" => false }
        ],
        "other_tracks" => [ other.id ]
      }
    )

    Diagnostics::GeneratePdfService.stub(:call, ->(_diagnostic) { }) do
      get results_diagnostic_path(d)
    end

    assert_response :success
    assert_select "header span", text: "Rapport émis le 15.12.2026"
    assert_select "section.bg-secondary" do
      assert_select "h2", text: "Chargé de communication"
      assert_select ".text-highlight", text: "Adéquation très forte"
      assert_select "dl dt", count: 2
      assert_select "dd", text: "Déjà là"
    end
    assert_select "#secondary-career", text: "Interprète"
    assert_select ".text-fit-good", text: "Adéquation forte"
    assert_select "#other-tracks-title + ul li", text: /UX Writer.*Vous attire moins pour l’instant/m
    assert_equal %w[01 02], css_select("ol li span[aria-hidden]").map { |node| node.text.strip }
    assert_select "section.bg-highlight-100 p", text: "Contacter trois agences."
  end

  test "GET results explains the recommendation and labels recorded Likert answers" do
    sign_in @user
    question = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Les langues m'attirent.", academic_field_slug: "langues", position: 1
    )
    career = Career.create!(title: "Traducteur", status: :published, required_skills: [])
    d = Diagnostic.create!(
      user: @user,
      status: :completed,
      assessment: @assessment,
      primary_career: career,
      score_data: {
        "dominant_disc_types"      => [ "D" ],
        "dominant_academic_fields" => [ "langues", "geo" ],
        "retained_careers"         => [ { "career_id" => career.id, "final_score" => 80.0 } ]
      }
    )
    d.diagnostic_answers.create!(diagnostic_question: question, dimension_slug: "langues", answer_value: "4", points_awarded: 4, effective_value: 4)

    Diagnostics::GeneratePdfService.stub(:call, ->(_diagnostic) { }) do
      get results_diagnostic_path(d)
    end

    assert_response :success
    assert_includes response.body, "Pourquoi ce métier vous correspond"
    assert_select "li", text: /Dominant/ do
      assert_select "span.bg-disc-d", text: "D"
    end
    assert_includes response.body, "Plutôt moi"
    assert_select "p", text: /Les langues m'attirent\./
    assert_includes response.body, "Votre intérêt pour Langues et Géographie"
    assert_select "#avis h2", text: "Le métier principal vous parle-t-il ?"
    assert_match(/aide à la réflexion, pas un test psychologique/, response.body)
  end

  test "POST feedback stores the candidate's answer" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :paid, assessment: @assessment)

    post feedback_diagnostic_path(d), params: { feedback: "oui" }

    assert_redirected_to results_diagnostic_path(d, anchor: "avis")
    assert_equal "oui", d.reload.feedback
    assert_not_nil d.feedback_at
  end

  test "POST feedback rejects an unknown value" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :paid, assessment: @assessment)

    post feedback_diagnostic_path(d), params: { feedback: "bof" }

    assert_response :unprocessable_entity
    assert_nil d.reload.feedback
  end

  test "POST feedback keeps the first answer on a second submission" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :paid, assessment: @assessment)
    post feedback_diagnostic_path(d), params: { feedback: "oui" }
    first_at = d.reload.feedback_at

    post feedback_diagnostic_path(d), params: { feedback: "pas_vraiment" }

    assert_redirected_to results_diagnostic_path(d, anchor: "avis")
    assert_equal [ "oui", first_at ], [ d.reload.feedback, d.feedback_at ]
  end

  test "POST feedback is refused before payment" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :pending_payment, assessment: @assessment)

    post feedback_diagnostic_path(d), params: { feedback: "oui" }

    assert_redirected_to pay_diagnostic_path(d)
    assert_nil d.reload.feedback
  end

  test "POST feedback cannot be given by an admin on someone else's diagnostic" do
    admin = User.create!(email: "admin#{SecureRandom.hex(4)}@test.com", password: "password123", role: :admin)
    d = Diagnostic.create!(user: @user, status: :paid, assessment: @assessment)
    sign_in admin

    post feedback_diagnostic_path(d), params: { feedback: "oui" }

    assert_response :forbidden
    assert_nil d.reload.feedback
  end

  test "GET pdf status reports whether the report is ready" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :completed, assessment: @assessment)

    get pdf_status_diagnostic_path(d, format: :json)

    assert_response :success
    assert_equal({ "ready" => false }, response.parsed_body)
  end

  test "GET results remains available and queues a retry when PDF generation fails" do
    sign_in @user
    career = Career.create!(title: "Analyste", status: :published)
    d = Diagnostic.create!(user: @user, status: :completed, assessment: @assessment, primary_career: career)

    Diagnostics::GeneratePdfService.stub(:call, ->(_diagnostic) { raise Prawn::Errors::CannotFit }) do
      assert_enqueued_with(job: Diagnostics::GeneratePdfJob, args: [ d.id ]) do
        get results_diagnostic_path(d)
      end
    end

    assert_response :success
    assert_select "[data-controller='pdf-status']", count: 1
    assert_select ".diagnostic-status-pulse", count: 1
  end

  test "GET show redirects in_progress to interest when no answers" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)
    get diagnostic_path(d)
    assert_redirected_to interest_diagnostic_path(d)
  end

  test "GET show resumes at validation once skill levels have been given, instead of sending the user back to skills" do
    sign_in @user
    d, _c1, _c2 = diagnostic_with_retained_careers
    d.update!(skill_levels: { "langues_etrangeres" => 2 })

    get diagnostic_path(d)

    assert_redirected_to validation_diagnostic_path(d)
  end

  test "GET show still resumes at validation for a legacy diagnostic with selected_skills" do
    sign_in @user
    d, _c1, _c2 = diagnostic_with_retained_careers
    d.update!(selected_skills: [ "numerique" ])

    get diagnostic_path(d)

    assert_redirected_to validation_diagnostic_path(d)
  end

  test "GET show resumes at validation when a career-affirmation answer already exists" do
    sign_in @user
    d, c1, _c2 = diagnostic_with_retained_careers
    d.diagnostic_answers.create!(career: c1, affirmation_index: 0, affirmation_text: "Ça me ressemble.",
                                  answer_value: "5", points_awarded: 5, effective_value: 5)

    get diagnostic_path(d)

    assert_redirected_to validation_diagnostic_path(d)
  end

  test "GET show resumes at skills once disc is answered but no skills are selected yet" do
    sign_in @user
    d, _c1, _c2 = diagnostic_with_retained_careers

    get diagnostic_path(d)

    assert_redirected_to skills_diagnostic_path(d)
  end

  test "POST submit_interest rejects missing answers" do
    sign_in @user
    @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)

    assert_no_difference "DiagnosticAnswer.count" do
      post submit_interest_diagnostic_path(d), params: { answers: {} }
    end

    assert_redirected_to interest_diagnostic_path(d)
  end

  test "POST submit_interest saves answer with academic_field_slug from question and Likert value" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "lettres", position: 1
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)

    assert_difference "DiagnosticAnswer.count", 1 do
      post submit_interest_diagnostic_path(d), params: { answers: { q.id => "4" } }
    end

    answer = d.diagnostic_answers.last
    assert_equal "lettres", answer.dimension_slug
    assert_equal "4",       answer.answer_value
    assert_equal 4,         answer.points_awarded
    assert_redirected_to disc_diagnostic_path(d)
  end

  test "POST submit_interest rejects out-of-range Likert value" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)

    assert_no_difference "DiagnosticAnswer.count" do
      post submit_interest_diagnostic_path(d), params: { answers: { q.id => "6" } }
    end

    assert_redirected_to interest_diagnostic_path(d)
  end

  test "POST create_from_interest creates diagnostic and saves answers with academic_field_slug" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "geo", position: 1
    )

    assert_difference [ "Diagnostic.count", "DiagnosticAnswer.count" ], 1 do
      post submit_interest_diagnostics_path, params: { answers: { q.id => "3" } }
    end

    answer = DiagnosticAnswer.last
    assert_equal "geo", answer.dimension_slug
    assert_equal "3",   answer.answer_value
    assert_equal 3,     answer.points_awarded
    assert_redirected_to disc_diagnostic_path(Diagnostic.last)
  end

  test "POST create_from_interest rejects out-of-range Likert value" do
    sign_in @user
    @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1
    )

    assert_no_difference [ "Diagnostic.count", "DiagnosticAnswer.count" ] do
      post submit_interest_diagnostics_path, params: { answers: { DiagnosticQuestion.last.id => "7" } }
    end

    assert_redirected_to interest_diagnostics_path
  end

  test "POST submit_disc rejects invalid answers" do
    sign_in @user
    question = @assessment.diagnostic_questions.create!(kind: :disc, text: "Q?", disc_type: "D", position: 1)
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)

    assert_no_difference "DiagnosticAnswer.count" do
      post submit_disc_diagnostic_path(d), params: { answers: { question.id => "6" } }
    end

    assert_redirected_to disc_diagnostic_path(d)
  end

  test "POST submit_interest persists effective_value alongside points_awarded" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)

    post submit_interest_diagnostic_path(d), params: { answers: { q.id => "4" } }

    assert_equal 4, d.diagnostic_answers.last.effective_value
  end

  test "POST submit_disc persists an inverted effective_value for a reverse_scored question" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(
      kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1
    )
    reversed = @assessment.diagnostic_questions.create!(
      kind: :disc, text: "Je déteste décider vite.", disc_type: "D", position: 2, reverse_scored: true
    )
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)
    d.diagnostic_answers.create!(diagnostic_question: q, dimension_slug: "langues", answer_value: "3", points_awarded: 3, effective_value: 3)
    Career.create!(title: "Filler #{SecureRandom.hex(4)}", status: :published, academic_field_slug: "langues", disc_types: [ "D" ])
    Career.create!(title: "Filler2 #{SecureRandom.hex(4)}", status: :published, academic_field_slug: "langues", disc_types: [ "D" ])

    post submit_disc_diagnostic_path(d), params: { answers: { reversed.id => "4" } }

    answer = d.diagnostic_answers.find_by(diagnostic_question: reversed)
    assert_equal 4, answer.points_awarded
    assert_equal 2, answer.effective_value
  end

  def diagnostic_with_retained_careers
    AcademicField.find_or_create_by!(slug: "langues") { |f| f.name = "Langues"; f.position = 1 }
    c1 = Career.create!(title: "Métier A #{SecureRandom.hex(4)}", status: :published, academic_field_slug: "langues", disc_types: [ "D" ], required_skills: [ "langues_etrangeres" ], affirmations: [ "Ça me ressemble." ])
    c2 = Career.create!(title: "Métier B #{SecureRandom.hex(4)}", status: :published, academic_field_slug: "langues", disc_types: [ "D" ], required_skills: [ "numerique" ], affirmations: [ "Ça aussi." ])
    d = Diagnostic.create!(
      user: @user, status: :in_progress, assessment: @assessment,
      score_data: {
        "dominant_academic_fields" => [ "langues" ],
        "dominant_disc_types"      => [ "D" ],
        "retained_careers" => [
          { "career_id" => c1.id, "academic_field_slug" => "langues", "academic_field_score" => 90.0, "matched_disc_types" => [ "D" ], "disc_match_count" => 1 },
          { "career_id" => c2.id, "academic_field_slug" => "langues", "academic_field_score" => 90.0, "matched_disc_types" => [ "D" ], "disc_match_count" => 1 }
        ]
      }
    )
    [ d, c1, c2 ]
  end

  test "GET skills shows situations, never the skill name nor the career title" do
    sign_in @user
    skill = situation_skill
    c1 = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    c2 = Career.create!(title: "Guide #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])

    get skills_diagnostic_path(diagnostic_with_finalists(c1, c2))

    assert_response :success
    assert_select "legend", text: /Échanger par écrit avec un partenaire/
    assert_select "input[type='radio'][name='skill_levels[#{skill.slug}]']", count: 4
    assert_no_match(/Langues étrangères|#{Regexp.escape(c1.title)}|#{Regexp.escape(c2.title)}/, response.body)
  end

  test "GET skills lists each skill required by the finalists once" do
    sign_in @user
    d, _c1, _c2 = diagnostic_with_retained_careers

    get skills_diagnostic_path(d)

    assert_response :success
    assert_select "fieldset", count: 2
    assert_select "input[type='radio'][name='skill_levels[langues_etrangeres]']", count: 4
    assert_select "input[type='radio'][name='skill_levels[numerique]']", count: 4
  end

  test "questionnaire steps share the mockup header and sticky action bar" do
    sign_in @user
    q = @assessment.diagnostic_questions.create!(kind: :interest, text: "Q?", academic_field_slug: "langues", position: 1)
    @assessment.diagnostic_questions.create!(kind: :disc, text: "D1", disc_type: "D", position: 2)
    @assessment.diagnostic_questions.create!(kind: :disc, text: "D2", disc_type: "I", position: 3)
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment)
    d.diagnostic_answers.create!(diagnostic_question: q, dimension_slug: "langues", answer_value: "3", points_awarded: 3)

    get disc_diagnostic_path(d)

    assert_select "header.sticky", text: /Étape 2 sur 4/
    assert_select "header ol li", count: 4
    assert_select "header ol li[aria-current='step']", text: /Personnalité/
    assert_select "header ol li span.bg-primary", count: 2
    assert_select "form[data-controller='diagnostic-progress'][data-diagnostic-progress-total-value='2']"
    assert_select "form[data-diagnostic-progress-one-value='%{count} réponse sur %{total}']"
    assert_select "div.sticky [data-diagnostic-progress-target='counter']", text: "0 réponse sur 2"
    assert_select "input[type='submit'][value='Continuer'][data-incomplete='true']:not([disabled])", count: 1
  end

  test "GET skills counts already saved levels and offers them as buttons" do
    sign_in @user
    d, _c1, _c2 = diagnostic_with_retained_careers
    d.update!(skill_levels: { "langues_etrangeres" => 2 })

    get skills_diagnostic_path(d)

    assert_select "header ol li[aria-current='step']", text: /Compétences/
    assert_select "input[type='radio'][name='skill_levels[langues_etrangeres]'][value='2'][checked].peer.sr-only", count: 1
    assert_select "[data-diagnostic-progress-target='counter']", text: "1 réponse sur 2"
    assert_select "input[type='submit'][value='Continuer vers la validation'][data-incomplete]", count: 1
  end

  test "GET skills redirects to disc when the pool hasn't been computed yet" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment, score_data: {})

    get skills_diagnostic_path(d)

    assert_redirected_to disc_diagnostic_path(d)
  end

  test "POST submit_skills stores a 0 to 3 level for each required skill" do
    sign_in @user
    skill = situation_skill
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [])
    d = diagnostic_with_finalists(c1, c2)

    post submit_skills_diagnostic_path(d), params: { skill_levels: { skill.slug => "2", "intrus" => "3" } }

    assert_redirected_to validation_diagnostic_path(d)
    assert_equal({ skill.slug => 2 }, d.reload.skill_levels)
  end

  test "POST submit_skills rejects a missing or out-of-scale answer" do
    sign_in @user
    skill = situation_skill
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [])
    d = diagnostic_with_finalists(c1, c2)

    [ { skill_levels: { skill.slug => "4" } }, { skill_levels: { skill.slug => "2.5" } }, {}, { skill_levels: "2" } ].each do |params|
      post submit_skills_diagnostic_path(d), params: params

      assert_redirected_to skills_diagnostic_path(d)
      assert_equal({}, d.reload.skill_levels)
    end
  end

  test "POST submit_skills ignores a required skill whose Skill record was deleted, so the candidate is not stuck" do
    sign_in @user
    skill = situation_skill
    removed = Skill.create!(slug: "removed_skill", name: "Removed skill", position: 99)
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug, removed.slug ])
    removed.destroy!
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [])
    d = diagnostic_with_finalists(c1, c2)

    post submit_skills_diagnostic_path(d), params: { skill_levels: { skill.slug => "0" } }

    assert_redirected_to validation_diagnostic_path(d)
    assert_equal({ skill.slug => 0 }, d.reload.skill_levels)
  end

  test "POST submit_skills is idempotent across resubmissions" do
    sign_in @user
    d, _c1, _c2 = diagnostic_with_retained_careers

    post submit_skills_diagnostic_path(d), params: { skill_levels: { "langues_etrangeres" => "1", "numerique" => "3" } }
    post submit_skills_diagnostic_path(d), params: { skill_levels: { "langues_etrangeres" => "2", "numerique" => "0" } }

    assert_equal({ "langues_etrangeres" => 2, "numerique" => 0 }, d.reload.skill_levels)
  end

  test "GET validation redirects when score data is malformed" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :in_progress, assessment: @assessment, score_data: nil)

    get validation_diagnostic_path(d)

    assert_redirected_to skills_diagnostic_path(d)
  end

  test "POST submit_validation persists one DiagnosticAnswer per affirmation with a career snapshot" do
    sign_in @user
    d, c1, c2 = diagnostic_with_retained_careers

    assert_difference "DiagnosticAnswer.count", 2 do
      post submit_validation_diagnostic_path(d), params: {
        affirmations: { c1.id => { "0" => "5" }, c2.id => { "0" => "3" } }
      }
    end

    answer = d.diagnostic_answers.find_by(career: c1, affirmation_index: 0)
    assert_equal "Ça me ressemble.", answer.affirmation_text
    assert_equal "5", answer.answer_value
    assert_equal 5, answer.points_awarded
    assert_equal 5, answer.effective_value
  end

  test "POST submit_validation rejects incomplete affirmation ratings" do
    sign_in @user
    d, c1, _c2 = diagnostic_with_retained_careers

    assert_no_difference "DiagnosticAnswer.count" do
      post submit_validation_diagnostic_path(d), params: { affirmations: { c1.id => { "0" => "5" } } }
    end

    assert_redirected_to validation_diagnostic_path(d)
  end

  test "POST submit_validation rolls back already-saved answers when a later rating is out of range" do
    sign_in @user
    d, c1, c2 = diagnostic_with_retained_careers

    assert_no_difference "DiagnosticAnswer.count" do
      post submit_validation_diagnostic_path(d), params: {
        affirmations: { c1.id => { "0" => "5" }, c2.id => { "0" => "9" } }
      }
    end

    assert_redirected_to validation_diagnostic_path(d)
    assert_nil d.diagnostic_answers.find_by(career: c1, affirmation_index: 0),
      "the c1 answer must not survive when a later career's rating is invalid"
  end

  test "POST submit_validation is idempotent across resubmissions" do
    sign_in @user
    d, c1, c2 = diagnostic_with_retained_careers
    params = { affirmations: { c1.id => { "0" => "5" }, c2.id => { "0" => "3" } } }

    post submit_validation_diagnostic_path(d), params: params
    assert_no_difference "DiagnosticAnswer.count" do
      post submit_validation_diagnostic_path(d), params: { affirmations: { c1.id => { "0" => "2" }, c2.id => { "0" => "4" } } }
    end

    assert_equal 2, d.diagnostic_answers.find_by(career: c1, affirmation_index: 0).points_awarded
    assert_equal 4, d.diagnostic_answers.find_by(career: c2, affirmation_index: 0).points_awarded
  end

  private

  def sign_in(user)
    post user_session_path, params: { user: { email: user.email, password: "password123" } }
  end

  def situation_skill
    skill = Skill.find_or_create_by!(slug: "langues_etrangeres") { |s| s.name = "Langues étrangères"; s.position = 1 }
    skill.update!(situation: "Échanger par écrit avec un partenaire dans une autre langue.")
    skill
  end

  def diagnostic_with_finalists(*careers)
    Diagnostic.create!(
      user: @user, status: :in_progress, assessment: @assessment,
      score_data: {
        "retained_careers" => careers.map do |c|
          { "career_id" => c.id, "academic_field_slug" => c.academic_field_slug, "academic_field_score" => 75.0,
            "matched_disc_types" => [], "disc_match_count" => 0 }
        end
      }
    )
  end
end
