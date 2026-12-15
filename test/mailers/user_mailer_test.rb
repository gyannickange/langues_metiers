require "test_helper"

class UserMailerTest < ActionMailer::TestCase
  test "otp_email" do
    user = User.new(otp_code: "123456", email: "alice@Insertrix.com")
    mail = UserMailer.with(user: user).otp_email

    assert_equal "Ton code de connexion Insertrix", mail.subject
    assert_equal [ "alice@Insertrix.com" ], mail.to
    assert_match "123456", mail.body.encoded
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
end
