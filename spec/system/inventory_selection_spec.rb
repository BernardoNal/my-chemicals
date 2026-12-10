require "rails_helper"

RSpec.describe "Inventory selection modal", type: :system do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages, :carts, :cart_chemicals, :chemicals

  before do
    driven_by :selenium, using: :headless_chrome
    sign_in users(:henrique)
  end

  it "requires a storage selection and allows changing it afterward" do
    visit root_path

    expect(page).to have_css('[role="dialog"]', visible: true)
    find('select[name="storage_id"]').send_keys(:escape)
    expect(page).to have_css('[role="dialog"]', visible: true)

    select "#{storages(:one).name} (#{farms(:one).name})", from: "Estoque"
    click_button "Confirmar"

    expect(page).to have_css(
      ".inventory-location-bar",
      text: "#{storages(:one).name} (#{farms(:one).name})"
    )
    expect(page).to have_no_css('[role="dialog"]', visible: true)

    click_button "Alterar estoque"
    expect(page).to have_css('[role="dialog"]', visible: true)
    find(".inventory-selection-close").click
    expect(page).to have_no_css('[role="dialog"]', visible: true)

    click_button "Alterar estoque"
    click_button "Cancelar"
    expect(page).to have_no_css('[role="dialog"]', visible: true)
  end
end
