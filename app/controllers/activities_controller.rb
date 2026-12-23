class ActivitiesController < ApplicationController
  before_action :set_activity, only: %i[show edit update destroy]
  # Displays a list of activities
  def index
    @activities = policy_scope(Activity)

    @date_start = params[:date_start].present? ? Date.parse(params[:date_start]) : Date.current.beginning_of_month
    @date_end = params[:date_end].present? ? Date.parse(params[:date_end]) : Date.current
    @types= @activities.distinct.pluck(:activity_type)
    @farms = current_user.farms
    filter
    search

    @total_activities = 10
    @offset = params[:set].to_i
    @offset = 0 if @offset % @total_activities != 0
    @activities_total_count = @activities.count

     @activities = @activities.order(date_start: :desc)
                           .limit(@total_activities)
                           .offset(@offset)
    render_pdf
  end

  # Displays details of a specific activity
  def show
    authorize @activity
    @activity_chemical = ActivityChemical.new
    @responsible = Responsible.new
    @chemicals = @activity.available_chemicals
    @employees = @activity.available_responsibles
  end

  # Renders form to create a new activity
  def new
    @activity = Activity.new
    authorize @activity
    @farms = current_user.farms
    render :form
  end

  # Creates a new activity
  def create
    @farms = current_user.farms
    @activity = Activity.new(activity_params)
    set_datas
    authorize @activity
    if @activity.save
      redirect_to activity_path(@activity)
      flash[:alert] = "Atividade criada com sucesso."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # Renders form to edit a activity
  def edit
    authorize @activity
    @farms = current_user.farms
    render :form
  end

  # Updates a activity
  def update
    @activity.assign_attributes(activity_params)
    set_datas
    authorize @activity
    if @activity.save
      redirect_to activity_path(@activity)
      flash[:alert] = "Atividade atualizada com sucesso."

    else
      render :new, status: :unprocessable_entity
    end
  end

  # Deletes a activity
  def destroy
    authorize @activity
    @activity.destroy
    flash[:alert] = "Atividade excluída com sucesso."

    redirect_to farm_activities_path(@activity.farm)
  end

  private

  # Permits activity parameters
  def activity_params
    params.require(:activity).permit( :description, :activity_type, :area, :place, :resources, :farm_id,)
  end

  # Sets the activity instance variable based on the provided id
  def set_activity
    @activity = policy_scope(Activity).find_by(id: params[:id]) || raise(Pundit::NotAuthorizedError)
  end

  def set_datas
    @activity.assign_attributes(date_start: params[:date_start], date_end: params[:date_end])
  end

  def filter
    filters = {}

      filters[:date_start] = @date_start..@date_end if params[:date_start].present?
      filters[:date_end] = @date_start..@date_end if params[:date_end].present?

    filters[:activity_type] = params[:type] if params[:type].present?
    filters[:farm_id] = params[:farm] if params[:farm].present?

    @activities = @activities.where(filters) if filters.present?
  end

   # Renders a PDF format of the chemical table
  def render_pdf
    return unless request.format.pdf?

    last = params[:date_start].present?
    pdf = ActivitiesPdf.new(@activities,@date_start, @date_end,last).call
    send_data pdf, filename: "#{Time.now.strftime("%d_%m_%y")}-Atividades.pdf", type: "application/pdf"

  end

  def search
    if params[:search].present?
      @activities = @activities.where(
        'activities.activity_type ILIKE ? OR activities.description ILIKE ? OR activities.area ILIKE ?',
        "%#{params[:search]}%",
        "%#{params[:search]}%",
        "%#{params[:search]}%"
      )
    end
  end


end
