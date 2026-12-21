class InventoryDashboardsController < ApplicationController
  # Show movement trends for the selected farm, with an optional storage detail.
  def index
    @farms = policy_scope(Farm).order(:name)
    @selected_farm = selected_farm
    @storages = @selected_farm ? @selected_farm.storages.order(:name) : Storage.none
    @selected_storage = selected_storage
    inventory_storages = @selected_storage ? @storages.where(id: @selected_storage.id) : @storages

    year_query = InventoryDashboardQuery.new(
      storages: inventory_storages,
      start_date: Date.current.beginning_of_year,
      end_date: Date.current
    )
    @available_years = year_query.available_years
    requested_year = params[:year].to_i
    @selected_year = @available_years.include?(requested_year) ? requested_year : Date.current.year
    @date_start = Date.new(@selected_year, 1, 1)
    @date_end = [Date.new(@selected_year, 12, 31), Date.current].min

    @dashboard_query = InventoryDashboardQuery.new(
      storages: inventory_storages,
      start_date: @date_start,
      end_date: @date_end
    )
    @movement_counts_by_month = @dashboard_query.movements_by_month
    @consumption_by_month_and_unit = @dashboard_query.consumption_by_month_and_unit
    @most_used_chemicals = @dashboard_query.most_used_chemicals
    @recent_entries = @dashboard_query.recent_entries
  end

  private

  # Select the only accessible farm automatically, or require a choice among several.
  def selected_farm
    return @farms.first if params[:farm_id].blank? && @farms.one?
    return if params[:farm_id].blank?

    @farms.find_by(id: params[:farm_id]) || raise(Pundit::NotAuthorizedError)
  end

  # Only accept a storage that belongs to the selected accessible farm.
  def selected_storage
    return if params[:storage_id].blank?
    raise Pundit::NotAuthorizedError unless @selected_farm

    @storages.find_by(id: params[:storage_id]) || raise(Pundit::NotAuthorizedError)
  end
end
