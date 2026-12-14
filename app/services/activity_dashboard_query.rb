class ActivityDashboardQuery
  attr_reader :activities, :start_date, :end_date

  # Scope completed activities by their end date and, optionally, by farm.
  def initialize(activities:, start_date:, end_date:, farm_id: nil)
    @activities = activities.where(date_end: start_date..end_date)
    @activities = @activities.where(farm_id: farm_id) if farm_id.present?
    @start_date = start_date
    @end_date = end_date
  end

  # Count activities inside the prepared scope.
  def total_activities
    activities.count
  end

  # Group completed activities by their end date.
  def activities_over_time
    activities.group(:date_end).order(:date_end).count
  end

  # Group completed activities by the month of their end date.
  def activities_by_month
    activities.group(Arel.sql("DATE_TRUNC('month', activities.date_end)::date"))
              .order(Arel.sql("DATE_TRUNC('month', activities.date_end)::date ASC"))
              .count
              .transform_keys(&:to_date)
  end

  # Group completed activities by farm.
  def activities_by_farm
    activities.joins(:farm)
              .group("farms.id", "farms.name")
              .order("farms.name ASC")
              .count
  end

  # Group completed activities by activity type.
  def activities_by_type
    activities.group(:activity_type).order(:activity_type).count
  end

  # Rank the five most frequently used activity locations.
  def activities_by_place
    activities.group(:place)
              .order(Arel.sql("COUNT(*) DESC, activities.place ASC NULLS LAST"))
              .count
              .first(5)
              .to_h
  end

  # Rank chemicals by distinct activities that used them, independent of quantity.
  def chemical_usage
    Chemical.joins(:activity_chemicals)
            .where(activity_chemicals: { activity_id: activities.select(:id) })
            .select("chemicals.*, COUNT(DISTINCT activity_chemicals.activity_id) AS activity_count")
            .group("chemicals.id")
            .order(Arel.sql("activity_count DESC, chemicals.product_name ASC, chemicals.id ASC"))
  end

  # Return the five chemicals used by the most activities.
  def top_chemicals
    chemical_usage.limit(5)
  end

  # List scoped activities that used the selected chemical.
  def activities_for_chemical(chemical_id)
    activities.joins(:activity_chemicals)
              .where(activity_chemicals: { chemical_id: chemical_id })
              .distinct
              .order(date_end: :desc, id: :desc)
  end

  # Load usage rows with their activity and farm for the chemical detail table.
  def chemical_uses(chemical_id)
    ActivityChemical.joins(:activity)
                    .where(activity_id: activities.select(:id), chemical_id: chemical_id)
                    .includes(activity: :farm)
                    .order("activities.date_end DESC, activities.id DESC")
  end
end
