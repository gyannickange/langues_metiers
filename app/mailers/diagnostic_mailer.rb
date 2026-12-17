class DiagnosticMailer < ApplicationMailer
  REMINDER_DELAYS = %w[30m 1h 1d].freeze

  def incomplete_reminder(diagnostic_id, delay_type)
    @diagnostic = Diagnostic.find(diagnostic_id)
    @user = @diagnostic.user
    @delay_type = delay_type.to_s

    key = REMINDER_DELAYS.include?(@delay_type) ? @delay_type : "default"
    mail(to: @user.email, subject: t("diagnostic_mailer.incomplete_reminder.subjects.#{key}"))
  end
end
