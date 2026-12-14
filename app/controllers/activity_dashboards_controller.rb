class ActivityDashboardsController < ApplicationController
  # Render the activity summaries for the selected farm and period.
  def index
    prepare_dashboard
  end

  # Show a chemical only when it appears in the scoped dashboard results.
  def chemical
    prepare_dashboard
    @chemical = @dashboard_query.chemical_usage.find(params[:chemical_id])
    authorize @chemical, :show?
    @chemical_uses = @dashboard_query.chemical_uses(@chemical.id)
  end

  private

  # Build the dashboard from activities the current user is allowed to access.
  def prepare_dashboard
    @activities = policy_scope(Activity)
    @farms = current_user.farms.order(:name)
    @selected_farm = selected_farm
    set_period

    @dashboard_query = ActivityDashboardQuery.new(
      activities: @activities,
      start_date: @date_start,
      end_date: @date_end,
      farm_id: @selected_farm&.id
    )
  end

  # Select the only farm automatically, while allowing an explicit authorized choice.
  def selected_farm
    return @farms.find_by(id: params[:farm_id]) if params[:farm_id].present?
    return @farms.first if @farms.one?

    nil
  end

  # Use the current month by default and reset reversed date ranges.
  def set_period
    default_start = Date.current.beginning_of_month
    default_end = Date.current
    @date_start = parse_date(params[:date_start], default_start)
    @date_end = parse_date(params[:date_end], default_end)

    return unless @date_start > @date_end

    @date_start = default_start
    @date_end = default_end
    @invalid_period = true
    flash.now[:alert] = "Selecione um período válido."
  end

  # Parse ISO dates from the request and fall back safely for invalid input.
  def parse_date(value, default)
    return default if value.blank?

    Date.iso8601(value)
  rescue ArgumentError
    @invalid_period = true
    flash.now[:alert] = "Selecione um período válido."
    default
  end
end
