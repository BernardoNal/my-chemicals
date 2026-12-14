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

  # Resolve a preset period or a custom date range for the dashboard.
  def set_period
    @available_years = available_activity_years
    @period = params[:period].presence || default_period

    case @period
    when "last_3_months"
      configure_rolling_period(3.months)
    when "last_12_months"
      configure_rolling_period(12.months)
    when "year"
      set_calendar_year
    when "custom"
      set_custom_period
    else
      @period = "last_12_months"
      configure_rolling_period(12.months)
    end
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

  # Keep explicit date requests as custom ranges and default new visits to one year.
  def default_period
    params[:date_start].present? || params[:date_end].present? ? "custom" : "last_12_months"
  end

  # Offer years from the first visible activity through the current year.
  def available_activity_years
    first_year = @activities.minimum(:date_end)&.year || Date.current.year
    first_year = [first_year, Date.current.year].min
    Date.current.year.downto(first_year).to_a
  end

  # Set the requested rolling window, ending today.
  def configure_rolling_period(duration)
    @selected_year = nil
    @date_start = Date.current - duration
    @date_end = Date.current
  end

  # Bound a calendar year to today when the current year is selected.
  def set_calendar_year
    requested_year = params[:year].to_i
    @selected_year = @available_years.include?(requested_year) ? requested_year : Date.current.year
    @date_start = Date.new(@selected_year, 1, 1)
    @date_end = [Date.new(@selected_year, 12, 31), Date.current].min
  end

  # Parse manual dates and use the default rolling year when they are invalid.
  def set_custom_period
    @selected_year = nil
    @date_start = parse_date(params[:date_start], Date.current - 12.months)
    @date_end = parse_date(params[:date_end], Date.current)

    return unless @date_start > @date_end

    @invalid_period = true
    flash.now[:alert] = "Selecione um período válido."
    configure_rolling_period(12.months)
  end
end
