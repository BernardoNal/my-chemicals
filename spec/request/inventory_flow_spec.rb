require "rails_helper"

RSpec.describe "Inventory flow", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages, :carts, :cart_chemicals, :chemicals

  before do
    sign_in users(:henrique)
  end

  it "lists each accessible storage with its farm in one selector" do
    get root_path

    expect(response).to have_http_status(:ok)

    document = Nokogiri::HTML(response.body)
    selector = document.at_css('select[name="storage_id"]')
    dialog = document.at_css('[role="dialog"]')

    expect(selector).to be_present
    expect(selector["required"]).to eq("required")
    expect(dialog["hidden"]).to be_nil
    expect(selector.css("option").map(&:text)).to include(
      "Galpão principal (#{farms(:one).name})",
      "Galpão secundário (#{farms(:one).name})"
    )
    expect(document.at_css('select[name="farm_id"]')).to be_nil
  end

  it "loads the selected storage inventory" do
    get farms_path(storage_id: storages(:one).id)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Vorax")
    expect(response.body).to include("storage_id=#{storages(:one).id}")

    document = Nokogiri::HTML(response.body)
    expect(document.at_css('[data-inventory-selection-target="dialog"]')['hidden']).not_to be_nil
    expect(document.at_css(".inventory-location-bar").text).to include(
      storages(:one).name,
      farms(:one).name,
      "Alterar estoque"
    )
  end

  it "does not expose inventory from a storage on an inaccessible farm" do
    inaccessible_storage = Storage.create!(
      name: "Estoque privado",
      size: "20 m2",
      farm: farms(:two)
    )

    get farms_path(storage_id: inaccessible_storage.id)

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("Você não tem autorização para acessar essa página.")
  end
end
