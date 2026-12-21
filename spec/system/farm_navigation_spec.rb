require "rails_helper"

RSpec.describe "Farm navigation", type: :system do
  include Devise::Test::IntegrationHelpers

  fixtures :users

  before do
    driven_by :selenium, using: :headless_chrome
    sign_in users(:henrique)
  end

  it "opens the farm submenu and provides management, dashboard, and inventory links" do
    visit myfarms_path

    find("#navbarDropdown").click
    click_button "Fazendas"

    expect(page).to have_css(".farm-navigation-menu", visible: true)
    expect(page).to have_css("#farmNavigationToggle[aria-expanded='true']")

    within(".farm-navigation-menu") do
      expect(page).to have_link("Gerenciar", href: myfarms_path)
      expect(page).to have_link("Dashboard", href: inventory_dashboard_path)
      expect(page).to have_link("Estoque geral", href: farms_path)
      click_link "Dashboard"
    end

    expect(page).to have_current_path(inventory_dashboard_path)
  end
end
