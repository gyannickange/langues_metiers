module Admin
  class DashboardController < BaseController
    def index
      @diagnostics_count = Diagnostic.count
      @users_count = User.count
      @skills_count = Skill.count
      @careers_count = Career.count

      finished = Diagnostic.where.not(completed_at: nil)
      feedback_count = finished.where.not(feedback: nil).count
      @positive_feedback_rate = feedback_count.zero? ? nil : (finished.where(feedback: "oui").count * 100.0 / feedback_count).round
      @needs_review_count = finished.where("score_data -> 'quality' ->> 'needs_review' = 'true'").count
      # "Pas vraiment" on a "tres_forte" main career: the signal used to recalibrate the thresholds.
      @disagreement_count = finished.where(feedback: "pas_vraiment")
                                    .where("score_data -> 'retained_careers' -> 0 ->> 'fit_level' = 'tres_forte'").count
      @primary_levels = finished.pluck(Arel.sql("score_data -> 'retained_careers' -> 0 ->> 'fit_level'")).compact.tally
    end
  end
end
