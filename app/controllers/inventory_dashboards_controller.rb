class InventoryDashboardsController < ApplicationController
  # Show farm-wide stock by default, with an optional storage-level detail.
  def index
    @farms = policy_scope(Farm).order(:name)
    @selected_farm = selected_farm
    @storages = @selected_farm ? @selected_farm.storages.order(:name) : Storage.none
    @selected_storage = selected_storage
    inventory_storages = @selected_storage ? @storages.where(id: @selected_storage.id) : @storages

    @dashboard_query = InventoryDashboardQuery.new(storages: inventory_storages)
    @stock_by_chemical = @dashboard_query.stock_by_chemical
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
