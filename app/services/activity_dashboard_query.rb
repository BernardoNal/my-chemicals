class ActivityDashboardQuery
  attr_reader :activities, :start_date, :end_date

  def initialize(activities:, start_date:, end_date:, farm_id: nil)
    @activities = activities.where(date_end: start_date..end_date)
    @activities = @activities.where(farm_id: farm_id) if farm_id.present?
    @start_date = start_date
    @end_date = end_date
  end

  def total_activities
    activities.count
  end

  def activities_over_time
    activities.group(:date_end).order(:date_end).count
  end

  def activities_by_farm
    activities.joins(:farm)
              .group("farms.id", "farms.name")
              .order("farms.name ASC")
              .count
  end

  def activities_by_type
    activities.group(:activity_type).order(:activity_type).count
  end

  def chemical_usage
    Chemical.joins(:activity_chemicals)
            .where(activity_chemicals: { activity_id: activities.select(:id) })
            .select("chemicals.*, COUNT(DISTINCT activity_chemicals.activity_id) AS activity_count")
            .group("chemicals.id")
            .order(Arel.sql("activity_count DESC, chemicals.product_name ASC, chemicals.id ASC"))
  end

  def top_chemicals
    chemical_usage.limit(5)
  end

  def activities_for_chemical(chemical_id)
    activities.joins(:activity_chemicals)
              .where(activity_chemicals: { chemical_id: chemical_id })
              .distinct
              .order(date_end: :desc, id: :desc)
  end
end
