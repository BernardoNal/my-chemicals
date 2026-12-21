class InventoryDashboardQuery
  RECENT_ENTRIES_LIMIT = 10
  MOST_USED_CHEMICALS_LIMIT = 5

  attr_reader :storages, :start_date, :end_date

  # Limit movement data to the authorized storages and selected period.
  def initialize(storages:, start_date:, end_date:)
    @storages = storages
    @start_date = start_date
    @end_date = end_date
  end

  # Offer calendar years that contain approved movements, including the current year.
  def available_years
    first_movement = movement_scope(within_period: false).minimum(movement_date_sql)
    first_year = [first_movement&.year || Date.current.year, Date.current.year].min
    Date.current.year.downto(first_year).to_a
  end

  # Count incoming and outgoing product movements by month.
  def movements_by_month
    grouped_counts = movement_scope
                     .group(Arel.sql(month_sql), Arel.sql(movement_direction_sql))
                     .count

    grouped_counts.each_with_object({}) do |((month, direction), count), totals|
      month = month.to_date
      totals[month] ||= { entries: 0, exits: 0 }
      totals[month][direction.to_sym] = count
    end
  end

  # Sum outgoing stock by month and measurement unit.
  def consumption_by_month_and_unit
    movement_scope
      .where("cart_chemicals.quantity < 0")
      .joins(:chemical)
      .group(Arel.sql(month_sql), "chemicals.measurement_unit")
      .sum(Arel.sql("ABS(cart_chemicals.quantity) * chemicals.amount"))
      .each_with_object({}) do |((month, unit), quantity), totals|
        totals[unit] ||= {}
        totals[unit][month.to_date] = quantity
      end
  end

  # Rank products by the number of outgoing movement lines during the period.
  def most_used_chemicals
    Chemical.joins(cart_chemicals: { cart: :storage })
            .where(carts: { approved: true }, storages: { id: storages.select(:id) })
            .where("cart_chemicals.quantity < 0")
            .where("COALESCE(carts.date_move, cart_chemicals.created_at::date) BETWEEN ? AND ?", start_date, end_date)
            .select("chemicals.*, COUNT(*) AS movement_count, " \
                    "SUM(ABS(cart_chemicals.quantity) * chemicals.amount) AS consumed_quantity")
            .group("chemicals.id")
            .order(Arel.sql("movement_count DESC, chemicals.product_name ASC, chemicals.id ASC"))
            .limit(MOST_USED_CHEMICALS_LIMIT)
  end

  # Return recent approved incoming entries with their product and storage loaded.
  def recent_entries(limit: RECENT_ENTRIES_LIMIT)
    movement_scope
      .where("cart_chemicals.quantity > 0")
      .preload(:chemical, cart: :storage)
      .order(Arel.sql("#{movement_date_sql} DESC, cart_chemicals.created_at DESC, cart_chemicals.id DESC"))
      .limit(limit)
  end

  private

  def movement_scope(within_period: true)
    movements = CartChemical.joins(cart: :storage)
                            .where(carts: { approved: true }, storages: { id: storages.select(:id) })
                            .where.not(cart_chemicals: { quantity: 0 })
    if within_period
      movements = movements.where(
        "COALESCE(carts.date_move, cart_chemicals.created_at::date) BETWEEN ? AND ?",
        start_date,
        end_date
      )
    end
    movements
  end

  def movement_date_sql
    "COALESCE(carts.date_move, cart_chemicals.created_at::date)"
  end

  def month_sql
    "DATE_TRUNC('month', #{movement_date_sql})::date"
  end

  def movement_direction_sql
    "CASE WHEN cart_chemicals.quantity > 0 THEN 'entries' " \
      "WHEN cart_chemicals.quantity < 0 THEN 'exits' END"
  end
end
