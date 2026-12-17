require "test_helper"

class Admin::CareersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(email: "admin#{SecureRandom.hex(4)}@test.com", password: "password123", role: :admin)
    post user_session_path, params: { user: { email: @admin.email, password: "password123" } }
    @metier = Career.create!(title: "Métier #{SecureRandom.hex(4)}", status: :published)
  end

  test "update persists the four diagnostic fields on a career" do
    patch admin_career_path(@metier), params: { career: {
      academic_field_slug: "langues",
      disc_types: [ "C", "S" ],
      required_skills: [ "langues_etrangeres", "communication_ecrite" ],
      affirmations_text: "Affirmation une\nAffirmation deux"
    } }

    assert_redirected_to admin_careers_path
    @metier.reload
    assert_equal "langues", @metier.academic_field_slug
    assert_equal [ "C", "S" ], @metier.disc_types
    assert_equal [ "langues_etrangeres", "communication_ecrite" ], @metier.required_skills
    assert_equal [ "Affirmation une", "Affirmation deux" ], @metier.affirmations
  end

  test "update with invalid academic_field re-renders with an error" do
    patch admin_career_path(@metier), params: { career: { academic_field_slug: "bogus" } }

    assert_response :unprocessable_entity
    assert_select "li", text: /academic field/
  end

  test "update persists first_action and premium_pitch" do
    patch admin_career_path(@metier), params: { career: {
      first_action: "Faites X",
      premium_pitch: "Le premium fait Y"
    } }

    assert_redirected_to admin_careers_path
    @metier.reload
    assert_equal "Faites X", @metier.first_action
    assert_equal "Le premium fait Y", @metier.premium_pitch
  end

  test "update redirects with see_other so Turbo does not replay the PATCH" do
    patch admin_career_path(@metier), params: { career: { title: "Nouveau titre" } }

    assert_response :see_other
  end

  test "destroy redirects with see_other so Turbo does not replay the DELETE" do
    delete admin_career_path(@metier)

    assert_response :see_other
    assert_redirected_to admin_careers_path
  end

  test "index renders without missing translations" do
    get admin_careers_path

    assert_response :success
    assert_no_match "translation missing", response.body
  end

  test "new renders without missing translations" do
    get new_admin_career_path

    assert_response :success
    assert_no_match "translation missing", response.body
  end

  test "edit renders without missing translations" do
    get edit_admin_career_path(@metier)

    assert_response :success
    assert_no_match "translation missing", response.body
  end

  test "update records the signed-in admin as whodunnit" do
    patch admin_career_path(@metier), params: { career: { title: "Titre modifié" } }

    assert_equal @admin.id.to_s, @metier.versions.last.whodunnit
  end

  test "edit renders version history after an update" do
    @metier.update!(title: "Titre modifié")

    get edit_admin_career_path(@metier)

    assert_select "h2", text: "Historique des modifications"
  end

  test "edit warns when a published, diagnostic-eligible career has no required_skills" do
    career = Career.create!(title: "Sans compétences #{SecureRandom.hex(4)}", status: :published,
                             academic_field_slug: "langues", required_skills: [])

    get edit_admin_career_path(career)

    assert_response :success
    assert_includes response.body, "aucune compétence requise renseignée"
  end

  test "edit does not warn when required_skills is present" do
    career = Career.create!(title: "Avec compétences #{SecureRandom.hex(4)}", status: :published,
                             academic_field_slug: "langues", required_skills: [ "numerique" ])

    get edit_admin_career_path(career)

    assert_not_includes response.body, "aucune compétence requise renseignée"
  end

  test "update stores reverse affirmations from 1-based numbers typed by the admin" do
    patch admin_career_path(@metier), params: { career: {
      affirmations_text: "Une\nDeux\nTrois\nQuatre",
      reverse_affirmation_numbers_text: "4, x 0"
    } }

    assert_redirected_to admin_careers_path
    assert_equal [ 3 ], @metier.reload.reverse_affirmation_indexes
    assert_equal "4", @metier.reverse_affirmation_numbers_text
  end

  test "index search treats % and _ as plain characters" do
    get admin_careers_path(q: "%")

    assert_response :success
    assert_select "td", text: @metier.title, count: 0
  end

  test "index ignores an unknown status and shows status labels in French" do
    get admin_careers_path(status: "bogus")

    assert_response :success
    assert_select "td", text: @metier.title
    assert_select "span", text: "Publié"
  end

  test "create redirects with the career flash" do
    post admin_careers_path, params: { career: { title: "Nouveau #{SecureRandom.hex(3)}", status: "draft" } }

    assert_redirected_to admin_careers_path
    assert_equal I18n.t("flash.career_created"), flash[:notice]
  end

  test "the browser tab shows the page title" do
    get admin_careers_path

    assert_select "title", text: "Carrières · Insertrix"
  end
end
