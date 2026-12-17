module Diagnostics
  # Flags runs that need a human look: the same answer everywhere, contradicted reverse-scored
  # items, a run that was too short. It never discards a result: it only feeds the back-office.
  class QualityChecks
    MIN_DURATION_MINUTES      = 8
    MIN_CONSISTENT_RATIO      = 0.75
    MAX_REVERSE_GAP           = 2
    STRAIGHT_LINING_MIN_ITEMS = 4

    def self.call(diagnostic, finished_at: Time.current)
      new(diagnostic, finished_at).call
    end

    def initialize(diagnostic, finished_at)
      @diagnostic  = diagnostic
      @finished_at = finished_at
      @answers     = diagnostic.diagnostic_answers.includes(:diagnostic_question).to_a
    end

    def call
      straight          = straight_lining_steps
      consistent, total = reverse_consistency
      # The diagnostic is created when the interest step is submitted, so this duration
      # covers the later steps only, not the interest questions.
      duration          = ((@finished_at - @diagnostic.created_at) / 60.0).round

      {
        "straight_lining_steps"    => straight,
        "reverse_items_consistent" => consistent,
        "reverse_items_total"      => total,
        "duration_minutes"         => duration,
        "needs_review"             => straight.any? ||
                                      (total.positive? && consistent < total * MIN_CONSISTENT_RATIO) ||
                                      duration < MIN_DURATION_MINUTES
      }
    end

    private

    def straight_lining_steps
      {
        "interest"   => raw_values { |a| a.diagnostic_question&.kind == "interest" },
        "disc"       => raw_values { |a| a.diagnostic_question&.kind == "disc" },
        "validation" => raw_values { |a| a.career_id.present? }
      }.select { |_, values| values.size >= STRAIGHT_LINING_MIN_ITEMS && values.uniq.size == 1 }.keys
    end

    def raw_values(&block)
      @answers.select(&block).map(&:points_awarded)
    end

    # A reverse-scored item is consistent when its (already reversed) value stays within
    # MAX_REVERSE_GAP points of the mean of the direct items of the same DISC type.
    def reverse_consistency
      disc = @answers.select { |a| a.diagnostic_question&.kind == "disc" }
      checks = disc.group_by { |a| a.diagnostic_question.disc_type }.values.flat_map do |list|
        reversed, direct = list.partition { |a| a.diagnostic_question.reverse_scored? }
        next [] if direct.empty?

        mean = direct.sum { |a| effective(a) }.to_f / direct.size
        reversed.map { |a| (effective(a) - mean).abs <= MAX_REVERSE_GAP }
      end
      [ checks.count(true), checks.size ]
    end

    def effective(answer)
      answer.effective_value ||
        Diagnostics::LikertScoring.effective_value(answer.points_awarded, reverse_scored: answer.diagnostic_question.reverse_scored?)
    end
  end
end
