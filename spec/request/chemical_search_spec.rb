require "rails_helper"

RSpec.describe "Chemical search", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :chemicals

  before do
    sign_in users(:henrique)
  end

  it "requires an authenticated user" do
    sign_out users(:henrique)

    get search_chemicals_path, params: { q: "Vo" }

    expect(response).to redirect_to(new_user_session_path)
  end

  describe "searching chemicals by product name" do
    it "returns matching chemicals with formatted names" do
      get search_chemicals_path, params: { q: "  Vor  " }

      expect(response).to have_http_status(:ok)

      body = JSON.parse(response.body)

      expect(body).to eq(
        [
          {
            "id" => chemicals(:one).id,
            "product_name" => "Vorax (1L)"
          }
        ]
      )
    end
  end

  describe "searching with no query" do
    it "returns no chemicals" do
      get search_chemicals_path

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq([])
    end

    it "returns no chemicals for a query shorter than two characters" do
      get search_chemicals_path, params: { q: "V" }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq([])
    end
  end

  describe "searching many chemicals" do
    it "returns at most five results in a stable alphabetical order" do
      6.downto(1) do |index|
        Chemical.create!(
          product_name: "Search Chemical #{index}",
          compound_product: "Compound",
          type_product: "Fungicida",
          area: "Milho",
          measurement_unit: "L",
          amount: 1
        )
      end

      get search_chemicals_path, params: { q: "Search Chemical" }

      expect(response).to have_http_status(:ok)

      body = JSON.parse(response.body)

      expect(body.size).to eq(5)
      expect(body.map { |chemical| chemical.fetch("product_name") }).to eq(
        ["Search Chemical 1 (1L)", "Search Chemical 2 (1L)", "Search Chemical 3 (1L)",
         "Search Chemical 4 (1L)", "Search Chemical 5 (1L)"]
      )
    end
  end

  describe "searching for SQL wildcard characters" do
    it "treats query wildcard characters as literal text" do
      Chemical.create!(
        product_name: "100% Product",
        compound_product: "Compound",
        type_product: "Fungicida",
        area: "Milho",
        measurement_unit: "L",
        amount: 1
      )
      Chemical.create!(
        product_name: "100x Product",
        compound_product: "Compound",
        type_product: "Fungicida",
        area: "Milho",
        measurement_unit: "L",
        amount: 1
      )

      get search_chemicals_path, params: { q: "100%" }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).map { |chemical| chemical.fetch("product_name") }).to eq(
        ["100% Product (1L)"]
      )
    end
  end

  describe "searching without accents" do
    it "matches accented product names when the query omits accents" do
      Chemical.create!(
        product_name: "Óleo de Neem",
        compound_product: "Compound",
        type_product: "Fungicida",
        area: "Milho",
        measurement_unit: "L",
        amount: 1
      )

      get search_chemicals_path, params: { q: "oleo" }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).map { |chemical| chemical.fetch("product_name") }).to eq(
        ["Óleo de Neem (1L)"]
      )
    end
  end

  describe "excluding chemicals already selected in the form" do
    it "omits the supplied chemical ids from the search results" do
      get search_chemicals_path, params: {
        q: "Vor",
        exclude_ids: [chemicals(:one).id]
      }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq([])
    end
  end
end
