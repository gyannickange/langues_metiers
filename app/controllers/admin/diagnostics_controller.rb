class Admin::DiagnosticsController < Admin::BaseController
  STATUS_FILTERS = %w[all in_progress pending_payment paid completed].freeze

  def index
    @status_filter = STATUS_FILTERS.include?(params[:status]) ? params[:status] : "all"
    @query = params[:q].to_s.strip

    authorize_admin Diagnostic
    scope = admin_scope(Diagnostic).includes(:user, :primary_career, :complementary_career, :payment).order(created_at: :desc)
    scope = scope.where(status: @status_filter) unless @status_filter == "all"
    if @query.present?
      pattern = "%#{Diagnostic.sanitize_sql_like(@query)}%"
      scope = scope.joins(:user).where(
        "users.first_name ILIKE :q OR users.last_name ILIKE :q OR users.email ILIKE :q " \
        "OR CONCAT_WS(' ', users.first_name, users.last_name) ILIKE :q",
        q: pattern
      )
    end

    @pagy, @diagnostics = pagy(scope)
  end

  def show
    @diagnostic = Diagnostic.includes(:user, :primary_career, :complementary_career,
                                      { diagnostic_answers: :diagnostic_question }, :payment).find(params[:id])
    authorize_admin @diagnostic
    @assessment = @diagnostic.assessment || Assessment.find_by(active: true)
    @answers = @diagnostic.diagnostic_answers
                          .where.not(diagnostic_question_id: nil)
                          .includes(:diagnostic_question)
                          .references(:diagnostic_question)
                          .order("diagnostic_questions.position")
    @attribution = Diagnostics::AnswerAttributionPresenter.new(@diagnostic)
  end
end
