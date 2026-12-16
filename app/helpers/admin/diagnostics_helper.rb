module Admin::DiagnosticsHelper
  # Literal class names so Tailwind detects them.
  STATUS_BADGE_CLASSES = {
    "in_progress"     => "bg-fit-good-bg text-fit-good",
    "pending_payment" => "bg-fit-explore-bg text-fit-explore",
    "paid"            => "bg-fit-strong-bg text-fit-strong",
    "completed"       => "bg-secondary-50 text-ink-700"
  }.freeze

  DISC_BAR_CLASSES = {
    "D" => "bg-disc-d",
    "I" => "bg-disc-i",
    "S" => "bg-disc-s",
    "C" => "bg-disc-c"
  }.freeze

  def admin_diagnostic_candidate_name(user)
    return "—" unless user

    [ user.first_name, user.last_name ].compact_blank.join(" ").presence || user.email
  end

  def admin_diagnostic_status_label(status)
    t("admin.diagnostics.statuses.#{status}", default: status.to_s.humanize)
  end

  def admin_diagnostic_status_badge(status)
    tag.span admin_diagnostic_status_label(status),
             class: "inline-block whitespace-nowrap rounded-full px-2.5 py-1.5 text-[13px] font-semibold #{STATUS_BADGE_CLASSES.fetch(status.to_s, "bg-secondary-50 text-ink-700")}"
  end

  # The payment method the candidate used, or nil when nothing was paid.
  def admin_diagnostic_payment_method(diagnostic)
    return t("admin.diagnostics.providers.free") if diagnostic.payment&.free?

    provider = diagnostic.payment&.provider || diagnostic.payment_provider
    t("admin.diagnostics.providers.#{provider}") if provider
  end

  # Keeps the existing admin convention: the stored amount_cents divided by 100.
  def admin_payment_amount(payment)
    return if payment.free? || payment.amount_cents.to_i <= 0

    unit = payment.currency == "XOF" ? "FCFA" : payment.currency
    number_to_currency(payment.amount_cents.to_i / 100, unit: unit, format: "%n\u00a0%u", precision: 0, delimiter: "\u00a0")
  end

  def admin_diagnostic_disc_bar_class(type)
    DISC_BAR_CLASSES.fetch(type.to_s, "bg-secondary")
  end

  # Clamps a 0-100 score for a bar width.
  def admin_diagnostic_bar_width(score)
    score.to_f.clamp(0, 100).round
  end
end
