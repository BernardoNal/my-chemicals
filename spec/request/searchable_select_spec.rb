require "rails_helper"

RSpec.describe "Searchable select rendering", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages, :carts

  before do
    sign_in users(:henrique)
  end

  it "renders the remote selector with listbox semantics and additional search params" do
    get cart_path(carts(:three), entry: "1")

    expect(response).to have_http_status(:ok)

    document = Nokogiri::HTML(response.body)
    selector = document.at_css('[data-controller="searchable-select"]')

    expect(selector["data-searchable-select-mode-value"]).to eq("remote")
    expect(selector["data-searchable-select-search-params-value"]).to eq({ "exclude_ids[]" => [] }.to_json)
    expect(selector.at_css('[role="combobox"]')).to be_present
    expect(selector.at_css('[role="listbox"]')).to be_present
  end
end
