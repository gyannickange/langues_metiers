# app/controllers/diagnostics_controller.rb
class DiagnosticsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_diagnostic, only: [
    :show, :interest, :submit_interest, :disc, :submit_disc,
    :skills, :submit_skills, :validation, :submit_validation,
    :pay, :process_payment, :results, :pdf_status, :download_pdf, :feedback
  ]
  before_action :require_paid!, only: [ :results, :pdf_status, :download_pdf, :feedback ]

  def new
    assessment = Assessment.find_by(active: true) || Assessment.first
    unless assessment
      redirect_to root_path, alert: "Aucune évaluation disponible pour le moment."
      return
    end
    redirect_to interest_diagnostics_path
  end

  def interest_start
    assessment = Assessment.find_by(active: true) || Assessment.first
    unless assessment
      redirect_to root_path, alert: "Aucune évaluation disponible pour le moment."
      return
    end
    @questions = assessment.diagnostic_questions.interest.active.ordered
  end

  def create_from_interest
    assessment = Assessment.find_by(active: true) || Assessment.first
    unless assessment
      redirect_to root_path, alert: "Aucune évaluation disponible pour le moment."
      return
    end

    questions = assessment.diagnostic_questions.interest.active.ordered
    answers = valid_answers_for(questions) do |_question, value|
      numeric_value = Integer(value, exception: false)
      numeric_value if (1..5).include?(numeric_value)
    end
    return redirect_to interest_diagnostics_path, alert: "Veuillez répondre à toutes les questions." unless answers

    ActiveRecord::Base.transaction do
      @diagnostic = current_user.diagnostics.create!(status: :in_progress, assessment: assessment)
      answers.each do |question, value|
        @diagnostic.diagnostic_answers.create!(
          diagnostic_question: question,
          dimension_slug:      question.academic_field_slug,
          answer_value:        value.to_s,
          points_awarded:      value,
          effective_value:     Diagnostics::LikertScoring.effective_value(value, reverse_scored: question.reverse_scored?)
        )
      end
    end

    redirect_to disc_diagnostic_path(@diagnostic)
  end

  def show
    redirect_to current_step_path(@diagnostic)
  end

  def interest
    @questions = active_assessment.diagnostic_questions.interest.active.ordered
  end

  def disc
    @questions = active_assessment.diagnostic_questions.disc.active.ordered
  end

  def skills
    @careers = retained_career_records
    return redirect_to disc_diagnostic_path(@diagnostic), alert: "Veuillez compléter les étapes précédentes." if @careers.size < 2

    @skills = required_skills_for(@careers)
  end

  def validation
    @top_careers = retained_career_records
    return redirect_to skills_diagnostic_path(@diagnostic), alert: "Veuillez compléter les étapes précédentes." if @top_careers.size < 2

    @affirmation_items = Diagnostics::AffirmationDeck.new(@diagnostic, @top_careers).items
  end

  def submit_interest
    questions = active_assessment.diagnostic_questions.interest.active.ordered
    answers = valid_answers_for(questions) do |_question, value|
      numeric_value = Integer(value, exception: false)
      numeric_value if (1..5).include?(numeric_value)
    end
    return redirect_incomplete_answers(:interest) unless answers

    ActiveRecord::Base.transaction do
      answers.each do |question, value|
        answer = @diagnostic.diagnostic_answers.find_or_initialize_by(diagnostic_question: question)
        answer.assign_attributes(
          dimension_slug:   question.academic_field_slug,
          answer_value:     value.to_s,
          points_awarded:   value,
          effective_value:  Diagnostics::LikertScoring.effective_value(value, reverse_scored: question.reverse_scored?)
        )
        answer.save!
      end
    end
    redirect_to disc_diagnostic_path(@diagnostic)
  end

  def submit_disc
    questions = active_assessment.diagnostic_questions.disc.active.ordered
    answers = valid_answers_for(questions) do |_question, value|
      numeric_value = Integer(value, exception: false)
      numeric_value if (1..5).include?(numeric_value)
    end
    return redirect_incomplete_answers(:disc) unless answers

    ActiveRecord::Base.transaction do
      answers.each do |question, value|
        answer = @diagnostic.diagnostic_answers.find_or_initialize_by(diagnostic_question: question)
        answer.assign_attributes(
          dimension_slug:   question.disc_type,
          answer_value:     value.to_s,
          points_awarded:   value,
          effective_value:  Diagnostics::LikertScoring.effective_value(value, reverse_scored: question.reverse_scored?)
        )
        answer.save!
      end
    end

    Diagnostics::PreScoringService.call(@diagnostic)
    redirect_to skills_diagnostic_path(@diagnostic)
  rescue Diagnostics::PreScoringService::InsufficientCareersError
    redirect_to interest_diagnostic_path(@diagnostic),
      alert: "Cette combinaison de filières n'a pas encore assez de métiers disponibles. Réessayez ou contactez le support."
  end

  def submit_skills
    careers = retained_career_records
    return redirect_to disc_diagnostic_path(@diagnostic), alert: "Veuillez compléter les étapes précédentes." if careers.size < 2

    submitted = params[:skill_levels].respond_to?(:to_unsafe_h) ? params[:skill_levels].to_unsafe_h : {}
    levels    = required_skills_for(careers).to_h { |skill| [ skill.slug, Integer(submitted[skill.slug].to_s, 10, exception: false) ] }
    unless levels.values.all? { |value| Diagnostics::SkillScale.valid?(value) }
      return redirect_to skills_diagnostic_path(@diagnostic), alert: t("diagnostics.skills.incomplete")
    end

    @diagnostic.update!(skill_levels: levels)
    redirect_to validation_diagnostic_path(@diagnostic)
  end

  def submit_validation
    careers = retained_career_records
    return redirect_to skills_diagnostic_path(@diagnostic), alert: "Veuillez compléter les étapes précédentes." if careers.size < 2

    ratings = params.fetch(:affirmations, {}).to_unsafe_h
    all_present = careers.all? do |career|
      career.affirmations.each_index.all? { |i| ratings.dig(career.id.to_s, i.to_s).present? }
    end
    return redirect_to validation_diagnostic_path(@diagnostic), alert: "Veuillez répondre à toutes les affirmations." unless all_present

    invalid_rating = false
    ActiveRecord::Base.transaction do
      careers.each do |career|
        career.affirmations.each_with_index do |text, index|
          value = Integer(ratings.dig(career.id.to_s, index.to_s), exception: false)
          unless value&.between?(1, 5)
            # A bare `return` here would exit submit_validation but NOT roll back this
            # transaction (ActiveRecord only rolls back on a raised exception), silently
            # committing whatever answers were already saved earlier in this loop.
            # ActiveRecord::Rollback is the idiomatic way to abort without that leak.
            invalid_rating = true
            raise ActiveRecord::Rollback
          end

          answer = @diagnostic.diagnostic_answers.find_or_initialize_by(career: career, affirmation_index: index)
          answer.assign_attributes(
            affirmation_text: text,
            answer_value:     value.to_s,
            points_awarded:   value,
            effective_value:  Diagnostics::LikertScoring.effective_value(value, reverse_scored: career.reverse_affirmation?(index))
          )
          answer.save!
        end
      end
    end
    return redirect_to validation_diagnostic_path(@diagnostic), alert: "Veuillez répondre à toutes les affirmations." if invalid_rating

    Diagnostics::ScoringService.call(@diagnostic)
    redirect_to pay_diagnostic_path(@diagnostic)
  rescue Diagnostics::ScoringService::InsufficientCareersError
    redirect_to skills_diagnostic_path(@diagnostic), alert: "Impossible de finaliser le diagnostic. Veuillez vérifier vos réponses."
  end

  def pay
    @mobile_operators = MobileOperator.active.group_by(&:country_code)
    @default_country  = detect_country
  end

  def process_payment
    @diagnostic.update!(payment_provider: payment_provider_param)

    if Diagnostic.price.zero?
      @diagnostic.update!(status: :paid)
      @diagnostic.create_payment!(
        user: @diagnostic.user,
        provider: payment_provider_param,
        provider_payment_id: "dev_payment_#{SecureRandom.hex(4)}",
        status: :confirmed
      )
      redirect_to results_diagnostic_path(@diagnostic), notice: "Votre diagnostic gratuit est maintenant disponible."
      return
    end

    case payment_provider_param
    when "stripe"  then handle_stripe_payment
    when "pawapay" then handle_pawapay_payment
    end
  end

  def results
    @results = Diagnostics::ResultsPresenter.new(@diagnostic)

    # Always regenerate PDF to ensure it reflects current data
    Diagnostics::GeneratePdfService.call(@diagnostic)
    @diagnostic.reload
  rescue StandardError => error
    Rails.logger.error("Diagnostic PDF generation failed for #{@diagnostic.id}: #{error.class}: #{error.message}")
    Diagnostics::GeneratePdfJob.perform_later(@diagnostic.id)
  end

  def pdf_status
    render json: { ready: @diagnostic.pdf_generated? }
  end

  def download_pdf
    if @diagnostic.pdf_report.attached?
      redirect_to rails_blob_path(@diagnostic.pdf_report, disposition: "attachment")
    else
      redirect_to results_diagnostic_path(@diagnostic), alert: t("diagnostics.pdf_not_ready", default: "PDF not ready yet")
    end
  end

# The candidate's own answer to "does the main career speak to you?". Admins can open any
# diagnostic, but must not answer on the candidate's behalf. The first answer is kept.
def feedback
  return head :forbidden unless @diagnostic.user_id == current_user.id

  value = params[:feedback].to_s
  return head :unprocessable_entity unless Diagnostic::FEEDBACK_VALUES.include?(value)

  @diagnostic.update!(feedback: value, feedback_at: Time.current) if @diagnostic.feedback.nil?
  redirect_to results_diagnostic_path(@diagnostic, anchor: "avis"), notice: t("diagnostics.results.feedback_notice")
end

  private

  def set_diagnostic
    @diagnostic = if current_user.admin?
      Diagnostic.find(params[:id])
    else
      current_user.diagnostics.find(params[:id])
    end
  rescue ActiveRecord::RecordNotFound
    redirect_to root_path
  end

  def require_paid!
    unless @diagnostic.paid? || @diagnostic.completed?
      redirect_to pay_diagnostic_path(@diagnostic)
    end
  end

  def current_step_path(diagnostic)
    case diagnostic.status
    when "paid", "completed" then results_diagnostic_path(diagnostic)
    when "pending_payment"   then pay_diagnostic_path(diagnostic)
    when "in_progress"       then resolve_in_progress_step(diagnostic)
    else root_path
    end
  end

  # The skills/validation steps no longer create DiagnosticQuestion-linked answers (skill levels
  # live on diagnostic.skill_levels, and legacy diagnostics keep diagnostic.selected_skills; affirmation
  # answers carry career_id, not diagnostic_question_id), so progress past the personality step can't be
  # read off diagnostic_questions.kind — it's read off retained_careers/skill_levels/career-affirmation-answers instead.
  def resolve_in_progress_step(diagnostic)
    return validation_diagnostic_path(diagnostic) if diagnostic.diagnostic_answers.where.not(career_id: nil).exists?
    return validation_diagnostic_path(diagnostic) if diagnostic.skill_levels.present? || diagnostic.selected_skills.present?
    return skills_diagnostic_path(diagnostic) if retained_career_ids.size >= 2

    answered_kinds = diagnostic.diagnostic_answers
      .joins(:diagnostic_question)
      .distinct
      .pluck("diagnostic_questions.kind")

    if answered_kinds.include?("interest")
      disc_diagnostic_path(diagnostic)
    else
      interest_diagnostic_path(diagnostic)
    end
  end

  def active_assessment
    @active_assessment ||= @diagnostic.assessment || Assessment.find_by(active: true)
  end

  def valid_answers_for(questions)
    answers = questions.filter_map do |question|
      value = yield(question, params.dig(:answers, question.id.to_s))
      [ question, value ] unless value.nil?
    end

    answers.to_h if answers.any? && answers.size == questions.size
  end

  def redirect_incomplete_answers(step)
    redirect_to public_send(:"#{step}_diagnostic_path", @diagnostic), alert: "Veuillez répondre à toutes les questions."
  end

  def retained_career_ids
    score_data = @diagnostic.score_data
    return [] unless score_data.is_a?(Hash) && score_data["retained_careers"].is_a?(Array)

    score_data["retained_careers"].filter_map { |entry| entry["career_id"] if entry.is_a?(Hash) }
  end

  # Skills the candidate rates at the skills step: those required by at least one finalist
  # and backed by a Skill record (a slug with no record cannot be shown, so it is not required).
  def required_skills_for(careers)
    Skill.where(slug: careers.flat_map(&:required_skills).uniq).order(:position, :id)
  end

  def retained_career_records
    ids = retained_career_ids
    return [] if ids.empty?

    by_id = Career.where(id: ids).index_by(&:id)
    ids.filter_map { |id| by_id[id] }
  end

  def payment_provider_param
    params[:payment_method].in?(%w[stripe pawapay]) ? params[:payment_method] : "stripe"
  end

  def handle_stripe_payment
    result = Payments::StripeCheckoutService.call(
      diagnostic:  @diagnostic,
      success_url: results_diagnostic_url(@diagnostic),
      cancel_url:  pay_diagnostic_url(@diagnostic)
    )

    if result[:success]
      redirect_to result[:url], allow_other_host: true
    else
      redirect_to pay_diagnostic_path(@diagnostic), alert: result[:error]
    end
  end

  def handle_pawapay_payment
    result = Payments::PawapayDepositService.call(
      diagnostic:    @diagnostic,
      phone:         params[:phone],
      operator_code: params[:operator_code]
    )

    if result[:success]
      redirect_to status_payment_path(@diagnostic.payment)
    else
      redirect_to pay_diagnostic_path(@diagnostic), alert: result[:error]
    end
  end

  def detect_country
    request.headers["HTTP_X_RAILWAY_COUNTRY"] || cookies[:country].presence || "BJ"
  end
end
