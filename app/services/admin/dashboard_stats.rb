module Admin
  # Aggregates shown on the admin dashboard. Period figures cover the diagnostics created in the
  # chosen window; the "to handle" counters are the current backlog, whatever the period.
  class DashboardStats
    PERIODS = { "7" => 7, "30" => 30, "90" => 90, "all" => nil }.freeze
    DEFAULT_PERIOD = "30".freeze
    FUNNEL_STEPS = %i[interest disc skills validation payment paid].freeze
    RECENT_LIMIT = 6
    TOP_LIMIT = 5
    STALE_AFTER = 1.day
    PENDING_PAYMENT_AFTER = 24.hours

    # Literal SQL with bound statuses. Each condition also accepts every later step.
    PAID_SQL = "diagnostics.status IN (:paid_statuses)".freeze
    PAYMENT_SQL = "diagnostics.completed_at IS NOT NULL OR diagnostics.status IN (:paid_statuses)".freeze
    VALIDATION_SQL = "EXISTS (SELECT 1 FROM diagnostic_answers a WHERE a.diagnostic_id = diagnostics.id AND a.career_id IS NOT NULL) " \
                     "OR diagnostics.completed_at IS NOT NULL OR diagnostics.status IN (:paid_statuses)".freeze
    SKILLS_SQL = "diagnostics.skill_levels <> '{}'::jsonb OR diagnostics.selected_skills <> '[]'::jsonb " \
                 "OR EXISTS (SELECT 1 FROM diagnostic_answers a WHERE a.diagnostic_id = diagnostics.id AND a.career_id IS NOT NULL) " \
                 "OR diagnostics.completed_at IS NOT NULL OR diagnostics.status IN (:paid_statuses)".freeze
    DISC_SQL = "EXISTS (SELECT 1 FROM diagnostic_answers a JOIN diagnostic_questions q ON q.id = a.diagnostic_question_id " \
               "WHERE a.diagnostic_id = diagnostics.id AND q.kind = 'disc') " \
               "OR diagnostics.skill_levels <> '{}'::jsonb OR diagnostics.selected_skills <> '[]'::jsonb " \
               "OR EXISTS (SELECT 1 FROM diagnostic_answers a WHERE a.diagnostic_id = diagnostics.id AND a.career_id IS NOT NULL) " \
               "OR diagnostics.completed_at IS NOT NULL OR diagnostics.status IN (:paid_statuses)".freeze
    FUNNEL_SQL = { disc: DISC_SQL, skills: SKILLS_SQL, validation: VALIDATION_SQL, payment: PAYMENT_SQL, paid: PAID_SQL }.freeze

    attr_reader :period

    def initialize(period: nil, now: Time.current)
      @period = PERIODS.key?(period.to_s) ? period.to_s : DEFAULT_PERIOD
      @now = now
    end

    def days
      PERIODS[period]
    end

    def scope
      @scope ||= days ? Diagnostic.where(created_at: (@now - days.days)..@now) : Diagnostic.all
    end

    def started
      @started ||= scope.count
    end

    # Percentage change against the previous window of the same length; nil when it cannot be computed.
    def started_delta
      return unless days

      previous = Diagnostic.where(created_at: (@now - (2 * days).days)...(@now - days.days)).count
      return if previous.zero?

      ((started - previous) * 100.0 / previous).round
    end

    def completion_rate
      percent(funnel[:payment], started)
    end

    def paid_count
      funnel[:paid]
    end

    # Each step counts the diagnostics that reached it or any later step, so the funnel never grows.
    def funnel
      @funnel ||= begin
        binds = { paid_statuses: Diagnostic.statuses.values_at("paid", "completed") }
        counts = FUNNEL_SQL.transform_values { |condition| scope.where(condition, binds).count }
        { interest: started }.merge(counts)
      end
    end

    # The step pair that loses the largest share of candidates, as [from, to, percent], or nil.
    def worst_drop
      FUNNEL_STEPS.each_cons(2).filter_map do |from, to|
        next if funnel[from].zero?

        [ from, to, ((funnel[from] - funnel[to]) * 100.0 / funnel[from]).round ]
      end.max_by(&:last)
    end

    def drop_from_previous(step)
      index = FUNNEL_STEPS.index(step)
      return if index.zero?

      previous = funnel[FUNNEL_STEPS[index - 1]]
      return if previous.zero?

      ((previous - funnel[step]) * 100.0 / previous).round
    end

    def status_counts
      @status_counts ||= Diagnostic.statuses.keys.index_with(0).merge(scope.group(:status).count)
    end

    def confirmed_payments
      Payment.confirmed.charged.where(diagnostic_id: scope.select(:id))
    end

    def provider_counts
      @provider_counts ||= Payment.providers.keys.index_with(0).merge(confirmed_payments.group(:provider).count)
    end

    # Whole currency units, keeping the admin convention of amount_cents / 100.
    def revenue
      confirmed_payments.sum(:amount_cents).to_i / 100
    end

    def mobile_money_failure_rate
      mobile = Payment.pawapay.where(diagnostic_id: scope.select(:id))
      percent(mobile.failed.count, mobile.count)
    end

    def finished
      scope.where.not(completed_at: nil)
    end

    def positive_feedback_rate
      answered = finished.where.not(feedback: nil)
      percent(answered.where(feedback: "oui").count, answered.count)
    end

    def primary_levels
      @primary_levels ||= Diagnostics::FitLevel::LEVELS.index_with(0)
        .merge(finished.pluck(Arel.sql("score_data -> 'retained_careers' -> 0 ->> 'fit_level'")).compact.tally.slice(*Diagnostics::FitLevel::LEVELS))
    end

    # "Pas vraiment" on a "tres_forte" main career: the signal used to recalibrate the thresholds.
    def disagreement_count
      finished.where(feedback: "pas_vraiment")
              .where("score_data -> 'retained_careers' -> 0 ->> 'fit_level' = 'tres_forte'").count
    end

    # Share of scored diagnostics where each field is among the dominant ones, top first.
    def dominant_fields
      lists = scored_lists("dominant_academic_fields")
      return [] if lists.empty?

      names = AcademicField.where(slug: lists.flatten.uniq).pluck(:slug, :name).to_h
      lists.flatten.tally.sort_by { |slug, count| [ -count, slug ] }.first(TOP_LIMIT).map do |slug, count|
        { label: names[slug] || slug.humanize, percent: percent(count, lists.size) }
      end
    end

    # Share of scored diagnostics by their first DISC type, in D-I-S-C order.
    def disc_shares
      lists = scored_lists("dominant_disc_types")
      firsts = lists.filter_map(&:first).tally
      Diagnostics::Vocabulary::DISC_TYPES.keys.map { |type| [ type, percent(firsts.fetch(type, 0), lists.size) ] }
    end

    # The most frequent pair of dominant DISC types, as "I·C", or nil.
    def top_disc_combo
      combo, = scored_lists("dominant_disc_types").select { |list| list.size >= 2 }
                                                 .map { |list| list.first(2).join("·") }
                                                 .tally.max_by { |key, count| [ count, key ] }
      combo
    end

    def top_careers
      counts = scope.where.not(primary_career_id: nil).group(:primary_career_id).count
                    .sort_by { |id, count| [ -count, id.to_s ] }.first(TOP_LIMIT)
      careers = Career.where(id: counts.map(&:first)).index_by(&:id)
      fields = AcademicField.where(slug: careers.values.map(&:academic_field_slug).compact).pluck(:slug, :name).to_h
      counts.filter_map do |id, count|
        career = careers[id]
        { career: career, field: fields[career.academic_field_slug], count: count } if career
      end
    end

    def recent
      scope.includes(:user, :primary_career).order(created_at: :desc).limit(RECENT_LIMIT)
    end

    def pending_payments_count
      Payment.pending.where(created_at: ...(@now - PENDING_PAYMENT_AFTER)).count
    end

    def stalled_count
      Diagnostic.in_progress.where(created_at: ...(@now - STALE_AFTER)).count
    end

    def needs_review_count
      Diagnostic.where.not(completed_at: nil).where("score_data -> 'quality' ->> 'needs_review' = 'true'").count
    end

    private

    def scored_lists(key)
      @scored_lists ||= {}
      @scored_lists[key] ||= scope.pluck(Arel.sql(ActiveRecord::Base.sanitize_sql([ "score_data -> ?", key ])))
                                  .filter_map { |value| Array(value).map(&:to_s).presence }
    end

    def percent(part, total)
      total.to_i.zero? ? nil : (part * 100.0 / total).round
    end
  end
end
