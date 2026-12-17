module Admin
  class CareersController < BaseController
    before_action :set_career, only: [ :edit, :update, :destroy ]

    def index
      @query = params[:q].to_s.strip
      @status = Career.statuses.key?(params[:status]) ? params[:status] : nil

      authorize_admin Career
      @careers = admin_scope(Career).order(created_at: :desc)

      if @query.present?
        search_query = "%#{Career.sanitize_sql_like(@query)}%"
        @careers = @careers.where("title ILIKE :q OR description ILIKE :q", q: search_query)
      end

      @careers = @careers.where(status: @status) if @status.present?
      @pagy, @careers = pagy(@careers)
    end

    def new
      @career = Career.new
      authorize_admin @career
    end

    def create
      @career = Career.new(career_params)
      authorize_admin @career
      if @career.save
        redirect_to admin_careers_path, notice: t("flash.career_created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      if @career.update(career_params)
        redirect_to admin_careers_path, notice: t("flash.career_updated"), status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @career.destroy
      redirect_to admin_careers_path, notice: t("flash.career_deleted"), status: :see_other
    end

    private

    def set_career
      @career = Career.find(params[:id])
      authorize_admin @career
    end

    def career_params
      params.require(:career).permit(
        :title, :description, :status,
        :first_action, :premium_pitch,
        :academic_field_slug, :affirmations_text, :reverse_affirmation_numbers_text,
        disc_types: [], required_skills: []
      )
    end
  end
end
