require "test_helper"

class OnboardingControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "onboarding-#{SecureRandom.hex(8)}@example.com",
      password: "password123"
    )

    post user_session_path,
      params: { user: { email: @user.email, password: "password123" } },
      headers: @default_headers
  end

  test "shows the required onboarding form" do
    get onboarding_path, headers: @default_headers

    assert_response :success
    assert_select "h1", text: "Finalisez votre profil"
    assert_select "form[action='#{onboarding_path}']" do
      assert_select "input[type='text'][required]", count: 4
      assert_select "select[required]", count: 1
      assert_select "input[type='radio'][name='user[employment_status]'][required]", count: 1
      assert_select "button[type='submit']", text: /Enregistrer et continuer/
    end
  end

  test "situation is picked from pills that keep the stored French values" do
    get onboarding_path

    assert_select "fieldset legend", text: I18n.t("onboarding.fields.employment_status")
    assert_select "input[type='radio'][name='user[employment_status]']", count: 5
    assert_select "input[type='radio'][name='user[employment_status]'][value=\"En recherche d'emploi\"]", count: 1
    assert_select "select[name='user[diploma]'] option[value='Baccalauréat']", text: "Baccalauréat"
    assert_select "#priority-hint", text: I18n.t("onboarding.priority.hint")
    assert_select "div.sticky button[type='submit']", count: 1
  end

  test "the chosen situation is checked again when the form is re-rendered" do
    @user.update_column(:email, "")

    patch onboarding_path, params: { user: { first_name: "A", last_name: "B", city: "Abidjan", country: "CI",
                                             diploma: "Master", employment_status: "En emploi" } }

    assert_response :unprocessable_entity
    assert_select "input[type='radio'][value='En emploi'][checked]", count: 1
    assert_select "select[name='user[diploma]'] option[value='Master'][selected]", count: 1
  end

  test "shows an accessible error summary when the user update fails" do
    # Onboarding fields have no model validations; an invalid email exercises the
    # controller's existing failure render without changing production behavior.
    @user.update_column(:email, "")

    patch onboarding_path,
      params: {
        user: {
          first_name: "",
          last_name: "",
          city: "",
          country: "",
          diploma: "",
          employment_status: ""
        }
      },
      headers: @default_headers

    assert_response :unprocessable_entity
    assert_select "[role='alert'][aria-labelledby='onboarding-errors-heading']" do
      assert_select "#onboarding-errors-heading", count: 1
      assert_select "li", minimum: 1
    end
  end

  test "PATCH onboarding stores the chosen priority" do
    patch onboarding_path, params: { user: { first_name: "A", last_name: "B", city: "Cotonou", country: "BJ",
                                             diploma: "Licence", employment_status: "Étudiant(e)", priority: "passion" } }
    assert_equal "passion", @user.reload.priority
  end

  test "PATCH onboarding ignores an unknown priority" do
    patch onboarding_path, params: { user: { first_name: "A", last_name: "B", city: "Cotonou", country: "BJ",
                                             diploma: "Licence", employment_status: "Étudiant(e)", priority: "devenir_riche" } }
    assert_nil @user.reload.priority
  end

  test "shows the optional priority choices" do
    get onboarding_path
    assert_select "input[type=radio][name='user[priority]']", count: User::PRIORITIES.size
    assert_select "input[type=radio][name='user[priority]'][required]", count: 0
    assert_select "legend", text: /Ce qui compte le plus pour vous/
  end
end
