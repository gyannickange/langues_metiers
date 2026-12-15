# app/helpers/diagnostics_helper.rb
module DiagnosticsHelper
  BLOC_TITLES = {
    1 => "Identité Professionnelle",
    2 => "Relation au Marché",
    3 => "Dimension Digitale",
    4 => "Potentiel Stratégique",
    5 => "Clarté & Action"
  }.freeze

  BLOC_LABELS = {
    1 => "IDENTITÉ",
    2 => "MARCHÉ",
    3 => "DIGITAL",
    4 => "STRATÉGIE",
    5 => "CLARTÉ"
  }.freeze

  def bloc_title(n)
    "Bloc #{n} — #{BLOC_TITLES[n]}"
  end

  def bloc_label(n)
    BLOC_LABELS[n]
  end

  # Data attributes for a questionnaire step form: the answer counter and the greyed submit
  # of the sticky bottom bar (diagnostic_progress_controller.js).
  def diagnostic_progress_data(total)
    {
      controller: "diagnostic-progress",
      action: "change->diagnostic-progress#update",
      diagnostic_progress_total_value: total,
      diagnostic_progress_locale_value: I18n.locale,
      diagnostic_progress_one_value: t("diagnostics.steps.progress.one"),
      diagnostic_progress_other_value: t("diagnostics.steps.progress.other")
    }
  end
end
