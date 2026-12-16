# app/controllers/admin/trajectories_controller.rb
class Admin::TrajectoriesController < Admin::BaseController
  before_action :set_trajectory, only: [ :edit, :update, :destroy ]

  def index
    authorize_admin Trajectory
    @pagy, @trajectories = pagy(admin_scope(Trajectory).includes(:career).order("careers.title"))
  end

  def new
    @trajectory = Trajectory.new(career_id: params[:career_id])
    authorize_admin @trajectory
    @careers = Career.order(:title)
  end

  def edit
    @careers = Career.order(:title)
  end

  def create
    @trajectory = Trajectory.new(trajectory_params)
    authorize_admin @trajectory
    @trajectory.save ? redirect_to(admin_trajectories_path, notice: t("flash.trajectory_created")) : ((@careers = Career.order(:title)) && render(:new, status: :unprocessable_entity))
  end

  def update
    @trajectory.update(trajectory_params) ? redirect_to(admin_trajectories_path, notice: t("flash.trajectory_updated"), status: :see_other) : ((@careers = Career.order(:title)) && render(:edit, status: :unprocessable_entity))
  end

  def destroy
    @trajectory.destroy
    redirect_to admin_trajectories_path, notice: t("flash.trajectory_deleted"), status: :see_other
  end

  private

  def set_trajectory
    @trajectory = Trajectory.find(params[:id])
    authorize_admin @trajectory
  end
  def trajectory_params = params.require(:trajectory).permit(:career_id, :axe_1, :axe_2, :axe_3, :active)
end
