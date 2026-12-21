require "rails_helper"

RSpec.describe "Farm navigation", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users

  before { sign_in users(:henrique) }

  it "provides links to farm management, the inventory dashboard, and general inventory" do
    get myfarms_path

    expect(response).to have_http_status(:ok)
    navigation = Nokogiri::HTML(response.body).at_css(".farm-navigation")

    expect(navigation.at_css(".farm-navigation-toggle").text).to include("Fazendas")
    expect(navigation["data-controller"]).to include("activity-menu")
    expect(navigation.at_css(".farm-navigation-menu").key?("hidden")).to be(true)
    expect(navigation.css(".farm-navigation-menu a").map { |link| link["href"] }).to contain_exactly(
      myfarms_path,
      inventory_dashboard_path,
      farms_path
    )
  end
end
