require "rails_helper"

RSpec.describe InventoryDashboardQuery do
  fixtures :farms, :storages, :carts, :cart_chemicals, :chemicals

  let(:accessible_storages) { Storage.where(farm_id: farms(:one).id) }
  let(:start_date) { Date.current.beginning_of_year }
  let(:end_date) { Date.current }
  let(:query) do
    described_class.new(storages: accessible_storages, start_date: start_date, end_date: end_date)
  end

  describe "available_years" do
    it "includes the current year and older years with approved movements" do
      carts(:one).update!(date_move: Date.new(Date.current.year - 1, 3, 10))

      expect(query.available_years).to include(Date.current.year, Date.current.year - 1)
    end
  end

  describe "movements_by_month" do
    it "counts approved incoming and outgoing movement lines by month" do
      month_start = start_date + 10.days
      carts(:one).update!(date_move: month_start)
      carts(:two).update!(date_move: month_start + 2.days)
      carts(:three).update!(date_move: month_start + 3.days)

      outgoing = CartChemical.new(cart: carts(:one), chemical: chemicals(:one), quantity: -3)
      outgoing.entry = "0"
      outgoing.save!
      CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)
      CartChemical.create!(cart: carts(:three), chemical: chemicals(:one), quantity: 8)

      expect(query.movements_by_month).to eq(
        month_start.beginning_of_month => { entries: 2, exits: 1 }
      )
    end

    it "does not include movements from storages outside its scope" do
      CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)
      secondary_storage_query = described_class.new(
        storages: accessible_storages.where(id: storages(:two).id),
        start_date: start_date,
        end_date: end_date
      )

      expect(secondary_storage_query.movements_by_month.values.sum { |counts| counts[:entries] }).to eq(1)
    end
  end

  describe "consumption_by_month_and_unit" do
    it "sums outgoing quantities using each chemical's unit conversion" do
      chemicals(:one).update!(amount: 5)
      carts(:one).update!(date_move: start_date + 10.days)
      outgoing = CartChemical.new(cart: carts(:one), chemical: chemicals(:one), quantity: -3)
      outgoing.entry = "0"
      outgoing.save!

      expect(query.consumption_by_month_and_unit).to eq(
        "L" => { start_date.beginning_of_month => 15 }
      )
      expect(query.most_used_chemicals.first).to have_attributes(
        id: chemicals(:one).id,
        movement_count: 1,
        consumed_quantity: 15
      )
    end
  end

  describe "recent_entries" do
    it "returns recent approved incoming entries with their storage" do
      carts(:one).update!(date_move: Date.current - 2.days)
      carts(:two).update!(date_move: Date.current)
      recent_entry = CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)
      CartChemical.create!(cart: carts(:three), chemical: chemicals(:one), quantity: 7)

      entries = query.recent_entries

      expect(entries.first).to eq(recent_entry)
      expect(entries.first.cart.storage).to eq(storages(:two))
      expect(entries.map(&:cart_id)).not_to include(carts(:three).id)
    end
  end
end
