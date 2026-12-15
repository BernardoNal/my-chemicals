require "rails_helper"

RSpec.describe ActivityDashboardQuery do
  fixtures :farms, :activities, :chemicals, :activity_chemicals

  let(:start_date) { Date.current }
  let(:end_date) { Date.current + 40.days }
  let(:query) do
    described_class.new(activities: Activity.all, start_date: start_date, end_date: end_date)
  end

  describe "the selected period" do
    it "includes activities whose end date is in the period and excludes dates outside it" do
      missing_end_date = Activity.create!(
        farm: farms(:one),
        activity_type: "Plantio",
        area: "Campo",
        date_start: start_date
      )
      after_period = create_activity(farm: farms(:one), date_end: start_date + 11.days)

      result = described_class.new(
        activities: Activity.all,
        start_date: start_date,
        end_date: start_date + 10.days
      )

      expect(result.activities).to contain_exactly(activities(:one))
      expect(result.activities).not_to include(missing_end_date, after_period)
    end

    it "can narrow its activity scope to one farm" do
      other_farm_activity = create_activity(farm: farms(:two), date_end: start_date + 2.days)
      result = described_class.new(
        activities: Activity.all,
        start_date: start_date,
        end_date: end_date,
        farm_id: farms(:two).id
      )

      expect(result.activities).to contain_exactly(other_farm_activity)
    end
  end

  describe "activity summaries" do
    it "counts activities by end date, farm, and type" do
      create_activity(
        farm: farms(:two),
        activity_type: "Colheita",
        date_end: activities(:one).date_end
      )

      expect(query.total_activities).to eq(3)
      expect(query.activities_over_time).to eq(
        activities(:one).date_end => 2,
        activities(:two).date_end => 1
      )
      expect(query.activities_by_month).to eq(
        activities(:one).date_end.beginning_of_month => 2,
        activities(:two).date_end.beginning_of_month => 1
      )
      expect(query.activities_by_farm).to eq(
        [farms(:one).id, farms(:one).name] => 2,
        [farms(:two).id, farms(:two).name] => 1
      )
      expect(query.activities_by_type).to eq("Colheita" => 1, "teste" => 2)
    end

    it "ranks the most frequently used locations" do
      activities(:one).update!(place: "Sede")
      activities(:two).update!(place: "Sede")
      create_activity(farm: farms(:one), date_end: start_date + 5.days, place: "Talhão Norte")

      expect(query.activities_by_place).to eq("Sede" => 2, "Talhão Norte" => 1)
    end
  end

  describe "chemical usage" do
    it "ranks chemicals by distinct activity occurrences instead of quantity" do
      duplicate_use = ActivityChemical.create!(
        activity: activities(:one),
        chemical: chemicals(:one),
        quantity: 999
      )
      high_quantity_chemical = create(:chemical, product_name: "High quantity")
      ActivityChemical.create!(
        activity: activities(:one),
        chemical: high_quantity_chemical,
        quantity: 10_000
      )

      chemical_counts = query.chemical_usage.index_by(&:id).transform_values(&:activity_count)

      expect(duplicate_use).to be_persisted
      expect(chemical_counts[chemicals(:one).id]).to eq(2)
      expect(chemical_counts[high_quantity_chemical.id]).to eq(1)
      expect(query.top_chemicals.first).to have_attributes(id: chemicals(:one).id, activity_count: 2)
    end

    it "limits the ranking to five chemicals" do
      6.times do |index|
        chemical = create(:chemical, product_name: "Dashboard chemical #{index}")
        activity = create_activity(farm: farms(:one), date_end: start_date + 1.day)
        ActivityChemical.create!(activity: activity, chemical: chemical, quantity: index + 1)
      end

      expect(query.top_chemicals.length).to eq(5)
    end
  end

  def create_activity(farm:, date_end:, activity_type: "Plantio", place: nil)
    Activity.create!(
      farm: farm,
      activity_type: activity_type,
      area: "Campo",
      place: place,
      date_start: date_end,
      date_end: date_end
    )
  end
end
