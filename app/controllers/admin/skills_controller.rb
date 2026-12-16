module Admin
  class SkillsController < BaseController
    before_action :set_skill, only: %i[ show edit update destroy ]

    # GET /skills
    def index
      authorize_admin Skill
      @pagy, @skills = pagy(admin_scope(Skill).order(created_at: :desc))
    end

    # GET /skills/1
    def show
    end

    # GET /skills/new
    def new
      @skill = Skill.new
      authorize_admin @skill
    end

    # GET /skills/1/edit
    def edit
    end

    # POST /skills
    def create
      @skill = Skill.new(skill_params)
      authorize_admin @skill

      if @skill.save
        redirect_to admin_skill_path(@skill), notice: t("flash.skill_created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    # PATCH/PUT /skills/1
    def update
      if @skill.update(skill_params)
        redirect_to admin_skill_path(@skill), notice: t("flash.skill_updated"), status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # DELETE /skills/1
    def destroy
      @skill.destroy!
      redirect_to admin_skills_path, notice: t("flash.skill_deleted"), status: :see_other
    end

    private
      # Use callbacks to share common setup or constraints between actions.
      def set_skill
        @skill = Skill.find(params[:id])
        authorize_admin @skill
      end

      # Only allow a list of trusted parameters through.
      def skill_params
        params.require(:skill).permit(:name, :description, :position, :situation)
      end
  end
end
