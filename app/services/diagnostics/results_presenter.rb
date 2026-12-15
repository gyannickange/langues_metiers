module Diagnostics
  class ResultsPresenter
    attr_reader :diagnostic, :primary, :secondary

    def initialize(diagnostic)
      @diagnostic = diagnostic
      @primary = diagnostic.primary_career
      @secondary = diagnostic.complementary_career
      @answers = diagnostic.diagnostic_answers.includes(:diagnostic_question).to_a
    end

    def primary_name
      primary&.title.presence || score_profile(:dominant_profile, "name") || "Profil principal indisponible"
    end

    def primary_description
      primary&.description.presence ||
        score_profile(:dominant_profile, "description") ||
        "Une description détaillée sera ajoutée dès que les informations de ce métier seront complètes."
    end

    def secondary_name
      secondary&.title.presence || score_profile(:secondary_profile, "name") || "Profil secondaire indisponible"
    end

    def secondary_description
      secondary&.description.presence ||
        score_profile(:secondary_profile, "description") ||
        "Une description détaillée sera ajoutée dès que les informations de ce métier seront complètes."
    end

    def sectors
      [ primary&.sector, secondary&.sector ].filter_map(&:presence).uniq
    end

    def key_skills
      labels = Diagnostics::Vocabulary.skill_labels_by_slug
      Array(primary&.required_skills).filter_map { |slug| labels[slug] }.uniq
    end

    def development_axes
      trajectory = primary&.active_trajectory
      return [] unless trajectory

      [ trajectory.axe_1, trajectory.axe_2, trajectory.axe_3 ].filter_map(&:presence)
    end

    def first_action
      primary&.first_action.presence
    end

    def explanation_factors
      factors = []
      score_data = diagnostic.score_data.is_a?(Hash) ? diagnostic.score_data : {}

      dominant_disc = Array(score_data["dominant_disc_types"]).filter_map do |type|
        Diagnostics::Vocabulary::DISC_TYPES[type.to_s]
      end
      if dominant_disc.any?
        factors << {
          key: :disc,
          title: "Votre manière de travailler",
          text: I18n.t("diagnostics.results.disc_factor", types: dominant_disc.to_sentence)
        }
      end

      dominant_fields = Array(score_data["dominant_academic_fields"]).filter_map { |slug| academic_field_name(slug) }
      if dominant_fields.any?
        factors << {
          key: :interest,
          title: "Vos centres d’intérêt",
          text: "Votre intérêt pour #{dominant_fields.to_sentence} a orienté la sélection des métiers proposés."
        }
      end

      skills = key_skills.first(3)
      if skills.any?
        factors << {
          key: :skills,
          title: "Les compétences mobilisées",
          text: "Les compétences associées à ce métier comprennent notamment #{skills.to_sentence}."
        }
      end

      if diagnostic.diagnostic_answers.where(career_id: primary&.id).exists?
        factors << {
          key: :affirmations,
          title: "Votre validation finale",
          text: "Vous avez également évalué des affirmations qui vous correspondent dans ce métier."
        }
      end

      factors
    end

    def score_explanation_available?
      score_data = diagnostic.score_data
      score_data.is_a?(Hash) && score_data["retained_careers"].is_a?(Array) &&
        score_data["retained_careers"].any? { |entry| entry.is_a?(Hash) && (entry.key?("final_score") || entry.key?("fit_level")) }
    end

    def disclaimer = I18n.t("diagnostics.results.disclaimer")

    def priority_label
      diagnostic.user&.priority_label
    end

    def fit_level_for(career)
      entry_for(career)&.dig("fit_level")
    end

    # Two dimensions shown side by side, never added up.
    def sub_levels_for(career)
      entry = entry_for(career)
      return [] unless entry&.key?("fit_level")

      [
        { label: I18n.t("diagnostics.results.affinity_label"), text: Diagnostics::FitLevel.label(entry["affirmation_level"]) },
        { label: I18n.t("diagnostics.results.skills_label"),   text: Diagnostics::FitLevel.skills_label(entry["skills_ready"]) }
      ]
    end

    def other_tracks
      ids = Array(score_data_hash["other_tracks"])
      careers = Career.where(id: ids).index_by { |career| career.id.to_s }
      ids.filter_map do |id|
        career = careers[id.to_s]
        { career: career, level: fit_level_for(career) } if career
      end
    end

    def answer_summary
      @answers.sort_by { |answer| answer.diagnostic_question&.position.to_i }.filter_map do |answer|
        question = answer.diagnostic_question
        next unless question

        {
          kind: answer_kind_label(question),
          question: question.text,
          value: answer.answer_value,
          label: response_label(question, answer.answer_value)
        }
      end
    end

    # Dominant DISC types as [letter, name] pairs, shown as work-style chips.
    def dominant_disc_types
      Array(score_data_hash["dominant_disc_types"]).filter_map do |type|
        name = Diagnostics::Vocabulary::DISC_TYPES[type.to_s]
        [ type.to_s, name ] if name
      end
    end

    private

    def score_data_hash
      diagnostic.score_data.is_a?(Hash) ? diagnostic.score_data : {}
    end

    def entry_for(career)
      return nil unless career

      Array(score_data_hash["retained_careers"]).find { |entry| entry.is_a?(Hash) && entry["career_id"].to_s == career.id.to_s }
    end

    def academic_field_name(slug)
      return nil if slug.blank?

      AcademicField.find_by(slug: slug)&.name || slug.to_s.humanize
    end

    def answer_kind_label(question)
      {
        "disc" => "Profil de travail",
        "interest" => "Intérêt",
        "skill" => "Compétence"
      }.fetch(question.kind.to_s, question.kind.to_s.humanize)
    end

    def response_label(question, value)
      option = Array(question.options).find { |item| item.is_a?(Hash) && item["value"].to_s == value.to_s }
      return option["text"].presence || option["label"].presence || value.to_s if option

      {
        "1" => "Pas du tout moi",
        "2" => "Plutôt pas moi",
        "3" => "Partiellement moi",
        "4" => "Plutôt moi",
        "5" => "Tout à fait moi"
      }.fetch(value.to_s, value.to_s)
    end

    def score_profile(key, attribute)
      score_data = diagnostic.score_data
      return unless score_data.is_a?(Hash)

      profile = score_data[key.to_s] || score_data[key.to_sym]
      return unless profile.is_a?(Hash)

      (profile[attribute] || profile[attribute.to_sym]).presence
    end
  end
end
