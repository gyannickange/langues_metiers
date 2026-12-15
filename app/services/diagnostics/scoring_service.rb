module Diagnostics
  class ScoringService
    class InsufficientCareersError < StandardError; end

    # No fixed weighting (decision of 2026-12-15): finalists are ranked by affinity, skills break
    # ties, and the level comes from Diagnostics::FitLevel.
    # See docs/superpowers/plans/2026-12-15-methode-calcul-diagnostic.md.
    RANKING_RULE = "affinite_puis_competences".freeze

    def self.call(diagnostic)
      new(diagnostic).call
    end

    def initialize(diagnostic)
      @diagnostic = diagnostic
    end

    def call
      score_data = @diagnostic.score_data.is_a?(Hash) ? @diagnostic.score_data : {}
      retained   = Array(score_data["retained_careers"]).select { |entry| entry.is_a?(Hash) && entry["career_id"].present? }
      raise InsufficientCareersError, "At least two retained careers are required to complete a diagnostic" if retained.size < 2

      careers_by_id = Career.where(id: retained.map { |e| e["career_id"] }).index_by { |c| c.id.to_s }
      scored = retained.filter_map { |entry| score_entry(entry, careers_by_id) }
      raise InsufficientCareersError, "At least two scorable careers are required to complete a diagnostic" if scored.size < 2

      ranked      = scored.sort_by { |entry| ranking_key(entry) }
      finished_at = Time.current

      @diagnostic.update!(
        primary_career:       careers_by_id[ranked[0]["career_id"].to_s],
        complementary_career: careers_by_id[ranked[1]["career_id"].to_s],
        status:               :pending_payment,
        completed_at:         finished_at,
        score_data:           score_data.except("weights", "stability").merge(
          "retained_careers" => ranked,
          "other_tracks"     => ranked.drop(2).map { |entry| entry["career_id"] },
          "ranking_rule"     => RANKING_RULE,
          "quality"          => Diagnostics::QualityChecks.call(@diagnostic, finished_at: finished_at)
        )
      )
    end

    private

    def score_entry(entry, careers_by_id)
      career = careers_by_id[entry["career_id"].to_s]
      return nil unless career

      required          = Array(career.required_skills)
      skill_score       = required.empty? ? 0.0 : Diagnostics::SkillScale.score(required.map { |slug| skill_levels[slug].to_i })
      affirmation_score = affirmation_score_for(career)

      entry.except("final_score", "skill_level").merge(
        "required_skills_snapshot" => required,
        "skill_levels_snapshot"    => skill_levels.slice(*required),
        "selected_matching_skills" => required.select { |slug| skill_levels[slug].to_i.positive? },
        "missing_required_skills"  => required.empty?,
        "skill_score"              => skill_score.round(2),
        "affirmation_score"        => affirmation_score.round(2),
        "affirmation_level"        => Diagnostics::FitLevel.affinity_level(affirmation_score),
        "skills_ready"             => Diagnostics::FitLevel.skills_ready?(skill_score),
        "fit_level"                => Diagnostics::FitLevel.for(affinity: affirmation_score, skills: skill_score)
      )
    end

    # Levels 0 to 3 per skill. A diagnostic started before this method shipped only has
    # selected_skills: a ticked skill counts as 3, which gives back the former percentage.
    def skill_levels
      @skill_levels ||=
        if @diagnostic.skill_levels.present?
          @diagnostic.skill_levels.transform_values(&:to_i)
        else
          Array(@diagnostic.selected_skills).index_with { Diagnostics::SkillScale::MAX }
        end
    end

    def affirmation_score_for(career)
      values = @diagnostic.diagnostic_answers.where(career_id: career.id).pluck(:effective_value).compact
      # A career with zero affirmations has an empty average (0), and normalize(0) would read as
      # -25% (below the 1..5 scale's floor) — treat "nothing to score" as 0%, not a negative score.
      return 0.0 if values.empty?

      Diagnostics::LikertScoring.normalize(Diagnostics::LikertScoring.average(values))
    end

    # Affinity first; then skills; then DISC, field interest and id, for a stable order.
    def ranking_key(entry)
      [
        -entry["affirmation_score"],
        -entry["skill_score"],
        -entry["disc_match_count"].to_i,
        -entry["academic_field_score"].to_f,
        entry["career_id"].to_s
      ]
    end
  end
end
