require "rails_helper"

RSpec.describe "Cart authorization", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages, :carts, :employees, :chemicals

  let(:foreign_storage) do
    Storage.create!(farm: farms(:two), name: "Private storage", size: "20 m2")
  end
  let(:foreign_cart) do
    Cart.create!(
      storage: foreign_storage,
      requestor: users(:rogerio),
      approver: users(:rogerio),
      approved: false
    )
  end

  before { sign_in users(:henrique) }

  it "does not show a cart from another user's farm" do
    get cart_path(foreign_cart, entry: "1")

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("Você não tem autorização para acessar essa página.")
  end

  it "does not record a cart from another user's farm" do
    cart = foreign_cart

    patch cart_record_path(cart), params: { cart: { description: "Unauthorized update" } }

    expect(response).to redirect_to(root_path)
    expect(cart.reload.description).to be_nil
    expect(cart.approved).to be(false)
  end

  it "does not delete a cart from another user's farm" do
    cart = foreign_cart

    expect { delete cart_path(cart) }.not_to change(Cart, :count)
    expect(response).to redirect_to(root_path)
    expect(Cart.exists?(cart.id)).to be(true)
  end

  it "does not create a cart in another user's storage" do
    storage = foreign_storage

    expect do
      post storage_carts_path(storage), params: { cart: { entry: "1" } }
    end.not_to change(Cart, :count)

    expect(response).to redirect_to(root_path)
  end

  it "keeps the cart history limited to the farm owner" do
    employees(:one).update_column(:manager, true)
    carts(:one).update!(date_move: Date.current)
    sign_out users(:henrique)
    sign_in users(:carlos)

    get carts_path

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Registro ##{carts(:one).id}")
  end

  it "allows an assigned manager to add products to a farm cart" do
    employees(:one).update_column(:manager, true)
    sign_out users(:henrique)
    sign_in users(:carlos)

    expect do
      post cart_cart_chemicals_path(carts(:three)), params: {
        cart_chemical: {
          chemical_id: chemicals(:one).id,
          quantity: 1,
          entry: "1"
        }
      }
    end.to change(CartChemical, :count).by(1)

    expect(response).to redirect_to(cart_path(carts(:three), entry: "1"))
  end
end
