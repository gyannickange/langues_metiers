require "test_helper"

class DiagnosticMailerTest < ActionMailer::TestCase
  setup do
    user = User.create!(email: "relance#{SecureRandom.hex(4)}@test.com", password: "password123", first_name: "Awa")
    @diagnostic = Diagnostic.create!(user: user, status: :in_progress)
  end

  test "incomplete_reminder renders for every delay and links to the diagnostic's current step" do
    %w[30m 1h 1d].each do |delay_type|
      mail = DiagnosticMailer.incomplete_reminder(@diagnostic.id, delay_type)
      html = mail.html_part ? mail.html_part.body.decoded : mail.body.decoded

      assert_equal [ @diagnostic.user.email ], mail.to
      assert_includes html, %(href="http://example.com/diagnostics/#{@diagnostic.id}"), delay_type
      assert_includes html, "Reprendre mon diagnostic"
    end
  end
end
