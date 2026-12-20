class InventoryDashboardQuery
  RECENT_ENTRIES_LIMIT = 10

  attr_reader :storages

  # Limit inventory data to the authorized storages and an optional selected storage.
  def initialize(storages:, storage_id: nil)
    @storages = storage_id.present? ? storages.where(id: storage_id) : storages
  end

  # Return each chemical's positive balance using the inventory's existing unit conversion.
  def stock_by_chemical
    Chemical.joins(cart_chemicals: { cart: :storage })
            .where(carts: { approved: true }, storages: { id: storages.select(:id) })
            .select("chemicals.*, SUM(cart_chemicals.quantity) AS total_quantity, " \
                    "SUM(cart_chemicals.quantity) * chemicals.amount AS total")
            .group("chemicals.id")
            .having("SUM(cart_chemicals.quantity) > 0")
            .order(Arel.sql("total DESC, chemicals.product_name ASC, chemicals.id ASC"))
  end

  # Return approved stock entries, newest first, with their chemical and storage loaded.
  def recent_entries(limit: RECENT_ENTRIES_LIMIT)
    CartChemical.joins(cart: :storage)
                .where(carts: { approved: true }, storages: { id: storages.select(:id) })
                .where("cart_chemicals.quantity > 0")
                .preload(:chemical, cart: :storage)
                .order("carts.date_move DESC NULLS LAST, cart_chemicals.created_at DESC, cart_chemicals.id DESC")
                .limit(limit)
  end
end
