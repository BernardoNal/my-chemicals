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
    expect(document.at_css(".inventory-selection-close")["aria-label"]).to eq("Fechar janela")
    expect(document.at_css(".inventory-overview h2").text).to eq("Estoque")
    expect(document.at_css(".inventory-search-input")).to be_present
    expect(document.at_css(".inventory-export-button").text).to include("Exportar PDF")
    expect(document.at_css(".inventory-product-link").text).to eq("Vorax")
    expect(document.at_css(".inventory-table")["class"]).to include("table-dark")
    expect(document.at_css(".inventory-table thead th.text-start").text).to include("Total em estoque")
    expect(document.at_css(".inventory-table tbody td.text-start").text).to include("L")
    expect(document.at_css(".inventory-meta").text).to include("Atualizado em")
  end

  it "preserves the selected storage and sort when searching the inventory" do
    get farms_path(storage_id: storages(:one).id, filter: 2, search: { query: "vor" })

    expect(response).to have_http_status(:ok)

    document = Nokogiri::HTML(response.body)
    form = document.at_css(".inventory-search-form")

    expect(form.at_css("input[name='storage_id'][value='#{storages(:one).id}']")).to be_present
    expect(form.at_css('input[name="filter"][value="2"]')).to be_present
    expect(form.at_css('input[name="search[query]"][value="vor"]')).to be_present
    expect(document.at_css('.inventory-table thead a[href*="filter=2"]')).to be_present
  end

  it "shows an empty state when inventory search has no matches" do
    get farms_path(storage_id: storages(:one).id, search: { query: "no matching product" })

    expect(response).to have_http_status(:ok)

    document = Nokogiri::HTML(response.body)
    expect(document.at_css(".inventory-empty-state h3").text).to eq("Nenhum produto encontrado")
    expect(document.at_css(".inventory-search-input")["value"]).to eq("no matching product")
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
