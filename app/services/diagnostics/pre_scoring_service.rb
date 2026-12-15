module Diagnostics
  class PreScoringService
    class InsufficientCareersError < StandardError; end

    FIELDS_COUNT     = 3
    DISC_TYPES_COUNT = 2
    FINALISTS_COUNT  = 5
    MIN_FINALISTS    = 2
    # Finalists taken from the 1st, 2nd and 3rd academic field.
    QUOTAS = [ 2, 2, 1 ].freeze

    def self.call(diagnostic)
      new(diagnostic).call
    end

    def initialize(diagnostic)
      @diagnostic = diagnostic
    end

    def call
      academic_field_scores = dimension_scores(kind: "interest")
      disc_scores           = dimension_scores(kind: "disc")

      dominant_academic_fields = top_dimensions(academic_field_scores, FIELDS_COUNT)
      dominant_disc_types      = top_dimensions(disc_scores, DISC_TYPES_COUNT)

      pool = Career.diagnostic.published.where(academic_field_slug: dominant_academic_fields).to_a
      raise InsufficientCareersError, "Not enough careers for the dominant academic fields" if pool.size < MIN_FINALISTS

      @diagnostic.update!(
        score_data: {
          "academic_field_scores"    => academic_field_scores,
          "disc_scores"              => disc_scores,
          "dominant_academic_fields" => dominant_academic_fields,
          "dominant_disc_types"      => dominant_disc_types,
          "retained_careers"         => finalists(pool, dominant_academic_fields, dominant_disc_types, academic_field_scores)
        }
      )
    end

    private

    def dimension_scores(kind:)
      grouped = Hash.new { |h, k| h[k] = [] }

      @diagnostic.diagnostic_answers.includes(:diagnostic_question).each do |answer|
        question = answer.diagnostic_question
        next unless question && question.kind == kind

        dimension = kind == "disc" ? question.disc_type : question.academic_field_slug
        next unless dimension

        value = answer.effective_value || Diagnostics::LikertScoring.effective_value(answer.points_awarded, reverse_scored: question.reverse_scored?)
        grouped[dimension] << value
      end

      grouped.transform_values do |values|
        Diagnostics::LikertScoring.normalize(Diagnostics::LikertScoring.average(values)).round(2)
      end
    end

    # The dimension name is a secondary key so ties always resolve the same way.
    def top_dimensions(scores, count)
      scores.sort_by { |dimension, score| [ -score, dimension ] }.first(count).map(&:first)
    end

    def finalists(pool, dominant_fields, dominant_disc_types, academic_field_scores)
      entries = pool.map do |career|
        matched = career.disc_types & dominant_disc_types
        {
          career:               career,
          matched_disc_types:   matched,
          disc_match_count:     matched.size,
          academic_field_score: academic_field_scores[career.academic_field_slug].to_f
        }
      end

      # Within a field DISC only breaks ties; it never removes a career.
      by_field = entries.group_by { |entry| entry[:career].academic_field_slug }
      picked = dominant_fields.each_with_index.flat_map do |slug, rank|
        Array(by_field[slug]).sort_by { |entry| ranking_key(entry) }.first(QUOTAS.fetch(rank, 0))
      end
      rest = (entries - picked).sort_by { |entry| ranking_key(entry) }

      (picked + rest).first(FINALISTS_COUNT).sort_by { |entry| ranking_key(entry) }.map do |entry|
        {
          "career_id"            => entry[:career].id,
          "academic_field_slug"  => entry[:career].academic_field_slug,
          "academic_field_score" => entry[:academic_field_score],
          "matched_disc_types"   => entry[:matched_disc_types],
          "disc_match_count"     => entry[:disc_match_count]
        }
      end
    end

    def ranking_key(entry)
      [ -entry[:academic_field_score], -entry[:disc_match_count], entry[:career].id.to_s ]
    end
  end
end
