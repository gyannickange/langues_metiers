require "test_helper"

class Users::SessionsControllerTest < ActionDispatch::IntegrationTest
  TURBO_STREAM_HEADERS = { "Accept" => "text/vnd.turbo-stream.html" }.freeze

  test "sign-in presents Google and OTP authentication" do
    get new_user_session_path

    assert_response :success
    assert_select "form[action='#{send_otp_path}']", count: 1
    assert_select "input[type='email'][autocomplete='email']", count: 1
    assert_select "form[action='#{user_google_oauth2_omniauth_authorize_path}']", count: 1
  end

  test "sign-in follows the Claude Design mockup" do
    get new_user_session_path

    assert_select "turbo-frame#auth_flow h1", text: I18n.t("auth.login_title")
    assert_select "turbo-frame#auth_flow span", text: I18n.t("auth.passwordless_label")
    assert_select "#email-hint", text: I18n.t("auth.email_hint")
    assert_select "input[type='email'][aria-describedby='email-hint']", count: 1
    assert_select "input[type='submit'][value='#{I18n.t("auth.email_submit")}'][data-turbo-submits-with]", count: 1
    assert_no_match(/Facebook/, response.body)
  end

  test "requesting a code returns the accessible OTP state" do
    email = "otp-polish@example.com"

    assert_difference "ActionMailer::Base.deliveries.size", 1 do
      post send_otp_path, params: { email: email }, headers: TURBO_STREAM_HEADERS
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_match(/target="auth_flow"/, response.body)
    assert_match(/autocomplete="one-time-code"/, response.body)
    assert_match(/data-controller="otp-resend"/, response.body)
    assert_match(/role="status"/, response.body)
    assert_match(/data-otp-resend-seconds-value="45"/, response.body)
    assert_match(/#{Regexp.escape(I18n.t("auth.verify_title"))}<\/h1>/, response.body)
    assert_match(/<strong class="break-all text-secondary">#{Regexp.escape(email)}<\/strong>/, response.body)
    assert_match(/#{Regexp.escape(I18n.t("auth.panel_footer"))}/, response.body)
    assert User.exists?(email: email)
  end

  test "an invalid code is announced and remains recoverable" do
    user = User.create!(email: "invalid-otp@example.com", password: "password123")
    user.generate_otp!

    post verify_otp_path,
         params: { email: user.email, otp_code: "000000" },
         headers: TURBO_STREAM_HEADERS

    assert_response :success
    assert_match(/role="alert"/, response.body)
    assert_match(/aria-live="assertive"/, response.body)
    assert_match(/data-controller="otp-resend"/, response.body)
  end
end
