module Diagnostics
  # Four-level skill scale used at the skills step: 0 "never done" to 3 "with ease".
  module SkillScale
    MAX = 3

    module_function

    def labels = I18n.t("diagnostics.skill_scale.levels")

    def valid?(value) = value.is_a?(Integer) && value.between?(0, MAX)

    def score(levels)
      return 0.0 if levels.empty?

      levels.sum.to_f / (levels.size * MAX) * 100
    end
  end
end
