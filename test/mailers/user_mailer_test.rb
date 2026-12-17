require "test_helper"

class UserMailerTest < ActionMailer::TestCase
  test "otp_email" do
    user = User.new(otp_code: "123456", email: "alice@Insertrix.com")
    mail = UserMailer.with(user: user).otp_email

    assert_equal "Ton code de connexion Insertrix", mail.subject
    assert_equal [ "alice@Insertrix.com" ], mail.to
    assert_equal [ "no-reply@insertrix.com" ], mail.from
    assert_match "123456", mail.body.encoded
  end

  test "otp_email text part carries the code" do
    user = User.new(otp_code: "123456", email: "alice@Insertrix.com")
    text = UserMailer.with(user: user).otp_email.text_part.body.decoded

    assert_includes text, "123456"
    assert_not_includes text, "find me in"
  end

  test "otp_email uses the indigo palette" do
    user = User.new(otp_code: "123456", email: "alice@Insertrix.com")
    mail = UserMailer.with(user: user).otp_email
    html = mail.html_part ? mail.html_part.body.decoded : mail.body.decoded

    assert_includes html, "#1e2a5a"
    assert_not_includes html.downcase, "#d4af37"
  end

  test "no e-mail template uses the retired palette" do
    %w[layouts/mailer.html.erb user_mailer/otp_email.html.erb diagnostic_mailer/incomplete_reminder.html.erb].each do |path|
      html = Rails.root.join("app/views", path).read.downcase
      %w[#d4af37 #111827 #f3f4f6].each { |old| assert_not_includes html, old, "#{path} contains #{old}" }
    end
  end

  test "otp_email follows the mockup: indigo header band, monospace code, sign-off" do
    user = User.new(otp_code: "123456", email: "alice@Insertrix.com")
    html = UserMailer.with(user: user).otp_email.then { |mail| mail.html_part ? mail.html_part.body.decoded : mail.body.decoded }

    assert_match(/padding: 32px 40px; background-color: #1e2a5a;/, html)
    assert_match(/Insertrix<span style="color: #e8a33d;">\.<\/span>/, html)
    assert_match(/monospace;">\s*123456\s*<\/span>/, html)
    assert_includes html, "À bientôt,"
    assert_match(/<strong style="color: #1e2a5a;">L&#39;équipe Insertrix<\/strong>/, html)
  end
end
