require "test_helper"

class DiagnosticReminderJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  setup do
    @user = User.create!(email: "job#{SecureRandom.hex(4)}@test.com", password: "password123")
  end

  test "sends the reminder for a diagnostic still in progress" do
    diagnostic = Diagnostic.create!(user: @user, status: :in_progress)

    assert_emails(1) { DiagnosticReminderJob.perform_now(diagnostic.id, "30m") }
  end

  test "sends nothing once the diagnostic has moved on" do
    diagnostic = Diagnostic.create!(user: @user, status: :completed)

    assert_emails(0) { DiagnosticReminderJob.perform_now(diagnostic.id, "30m") }
  end
end
