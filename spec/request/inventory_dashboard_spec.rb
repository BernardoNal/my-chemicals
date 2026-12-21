require "rails_helper"

RSpec.describe "Inventory dashboard", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages, :carts, :cart_chemicals, :chemicals

  before { sign_in users(:henrique) }

  it "shows farm-wide movement trends, product usage, and recent entries" do
    carts(:one).update!(date_move: Date.current - 2.days)
    carts(:two).update!(date_move: Date.current)
    CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)
    outgoing = CartChemical.new(cart: carts(:one), chemical: chemicals(:one), quantity: -3)
    outgoing.entry = "0"
    outgoing.save!

    get inventory_dashboard_path

    expect(response).to have_http_status(:ok)
    document = Nokogiri::HTML(response.body)
    expect(document.at_css(".inventory-dashboard-summary-primary strong").text).to eq("3")
    expect(document.at_css(".inventory-month-chart").text).to include("2", "1")
    expect(document.at_css(".inventory-consumption-unit h3").text).to eq("L")
    expect(document.at_css(".inventory-most-used-heading a").text).to eq("Vorax")
    expect(document.at_css(".inventory-recent-list li").text).to include(
      "Galpão secundário",
      Date.current.strftime("%d/%m/%Y")
    )
    expect(document.at_css(".inventory-stock-value")).to be_nil
    expect(document.at_css(".inventory-dashboard-open-link")).to be_nil
  end

  it "filters movement trends to a selected storage" do
    CartChemical.create!(cart: carts(:two), chemical: chemicals(:one), quantity: 2)

    get inventory_dashboard_path, params: { farm_id: farms(:one).id, storage_id: storages(:two).id }

    expect(response).to have_http_status(:ok)
    document = Nokogiri::HTML(response.body)
    expect(document.at_css(".inventory-dashboard-summary-card:nth-child(2) strong").text).to eq("1")
    expect(document.at_css(".inventory-recent-list").text).to include("Galpão secundário")
    expect(document.at_css(".inventory-most-used-list")).to be_nil
  end

  it "provides a link to the farm-wide dashboard from the selected inventory" do
    get farms_path(storage_id: storages(:one).id)

    expect(response).to have_http_status(:ok)
    link = Nokogiri::HTML(response.body).at_css(".inventory-dashboard-open-link")
    expect(link["href"]).to eq(inventory_dashboard_path(farm_id: farms(:one).id))
  end

  it "does not expose the dashboard for another user's farm" do
    get inventory_dashboard_path, params: { farm_id: farms(:two).id }

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("Você não tem autorização para acessar essa página.")
  end
end
