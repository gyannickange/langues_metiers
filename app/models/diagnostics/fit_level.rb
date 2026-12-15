module Diagnostics
  # Fit level of a career for a candidate. No weighting: careers are ranked by affinity, and the
  # level comes from this affinity × skills matrix, so strong skills never make up for weak affinity.
  # Thresholds are provisional, to be calibrated during the pilot. The candidate only sees the level.
  module FitLevel
    AFFINITY_MIN        = 60 # below: "a_explorer", whatever the skills
    SKILLS_MIN          = 60 # below: skills "to develop"
    AFFINITY_STRONG_MIN = 75 # describes affinity alone: "tres_forte" or "forte"

    LEVELS = %w[tres_forte forte a_explorer].freeze

    BADGE_CLASSES = {
      "tres_forte" => "bg-fit-strong-bg text-fit-strong",
      "forte"      => "bg-fit-good-bg text-fit-good",
      "a_explorer" => "bg-fit-explore-bg text-fit-explore"
    }.freeze

    module_function

    def for(affinity:, skills:)
      return "a_explorer" if affinity.to_f < AFFINITY_MIN

      skills_ready?(skills) ? "tres_forte" : "forte"
    end

    def affinity_level(score)
      value = score.to_f
      return "tres_forte" if value >= AFFINITY_STRONG_MIN
      return "forte" if value >= AFFINITY_MIN

      "a_explorer"
    end

    def skills_ready?(score) = score.to_f >= SKILLS_MIN

    def skills_label(ready)
      I18n.t(ready ? "diagnostics.fit_levels.skills_ready" : "diagnostics.fit_levels.skills_to_develop")
    end

    def label(level)
      key = level.to_s
      raise KeyError, "unknown fit level: #{key.inspect}" unless LEVELS.include?(key)

      I18n.t("diagnostics.fit_levels.#{key}")
    end

    def badge_class(level) = BADGE_CLASSES.fetch(level.to_s)

    # The ranking rule in one sentence, for the back office.
    def rule
      I18n.t("diagnostics.fit_levels.rule", affinity_min: AFFINITY_MIN, skills_min: SKILLS_MIN)
    end
  end
end
