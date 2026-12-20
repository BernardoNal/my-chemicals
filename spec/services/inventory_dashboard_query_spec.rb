require "rails_helper"

RSpec.describe InventoryDashboardQuery do
  fixtures :farms, :storages, :carts, :cart_chemicals, :chemicals

  let(:accessible_storages) { Storage.where(farm_id: farms(:one).id) }
  let(:query) { described_class.new(storages: accessible_storages) }

  describe "stock_by_chemical" do
    it "consolidates approved movements across the farm's storages using chemical units" do
      chemicals(:one).update!(amount: 5)
      CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)
      CartChemical.create!(cart: carts(:three), chemical: chemicals(:two), quantity: 8)

      stock = query.stock_by_chemical.index_by(&:id)

      expect(stock.fetch(chemicals(:one).id)).to have_attributes(total_quantity: 12, total: 60)
      expect(stock).not_to have_key(chemicals(:two).id)
    end

    it "can show the balance for one storage without including the rest of the farm" do
      CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)
      storage_query = described_class.new(storages: accessible_storages, storage_id: storages(:two).id)

      stock = storage_query.stock_by_chemical

      expect(stock.map { |chemical| [chemical.id, chemical.total_quantity] }).to eq([[chemicals(:one).id, 2]])
    end
  end

  describe "recent_entries" do
    it "returns approved positive entries in recorded date order with their storage" do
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
