require "rails_helper"

RSpec.describe InventoryDashboardsController, type: :controller do
  fixtures :users, :farms, :storages, :carts, :cart_chemicals, :chemicals

  before { sign_in users(:henrique) }

  describe "GET index" do
    it "selects the user's only farm and consolidates all its storage stock" do
      CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)

      get :index

      expect(response).to have_http_status(:ok)
      expect(assigns(:selected_farm)).to eq(farms(:one))
      expect(assigns(:stock_by_chemical).find(chemicals(:one).id).total_quantity).to eq(12)
    end

    it "waits for a farm choice when the user can access multiple farms" do
      farms(:two).update!(user: users(:henrique))

      get :index

      expect(response).to have_http_status(:ok)
      expect(assigns(:selected_farm)).to be_nil
      expect(assigns(:stock_by_chemical)).to be_empty
    end

    it "limits results to a selected storage within the selected farm" do
      CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)

      get :index, params: { farm_id: farms(:one).id, storage_id: storages(:two).id }

      expect(response).to have_http_status(:ok)
      expect(assigns(:selected_storage)).to eq(storages(:two))
      expect(assigns(:stock_by_chemical).map { |chemical| [chemical.id, chemical.total_quantity] })
        .to eq([[chemicals(:one).id, 2]])
    end

    it "rejects a farm outside the user's authorized farm scope" do
      get :index, params: { farm_id: farms(:two).id }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("Você não tem autorização para acessar essa página.")
    end

    it "rejects a storage that does not belong to the selected farm" do
      other_storage = Storage.create!(farm: farms(:two), name: "Privado", size: "20 m2")

      get :index, params: { farm_id: farms(:one).id, storage_id: other_storage.id }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("Você não tem autorização para acessar essa página.")
    end
  end
end
