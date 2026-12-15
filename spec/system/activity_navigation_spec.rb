require "rails_helper"

RSpec.describe "Activity navigation", type: :system do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :activities, :chemicals

  before do
    driven_by :selenium, using: :headless_chrome
    sign_in users(:henrique)
  end

  it "opens the activity submenu and navigates to the activity list" do
    visit activity_dashboard_path

    find("#navbarDropdown").click
    click_button "Atividades"

    expect(page).to have_css(".activity-navigation-menu", visible: true)
    expect(page).to have_css("#activityNavigationToggle[aria-expanded='true']")

    within(".activity-navigation-menu") do
      click_link "Lista de atividades"
    end

    expect(page).to have_current_path(activities_path)
  end
end
