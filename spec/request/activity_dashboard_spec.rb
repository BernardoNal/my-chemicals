require "rails_helper"

RSpec.describe "Activity dashboard", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :activities, :activity_chemicals, :chemicals

  before do
    sign_in users(:henrique)
  end

  describe "GET /activities/dashboard" do
    it "defaults to the user's only farm and filters completed activities by period" do
      get activity_dashboard_path, params: {
        date_start: Date.current.iso8601,
        date_end: (Date.current + 40.days).iso8601
      }

      expect(response).to have_http_status(:ok)
      document = Nokogiri::HTML(response.body)
      expect(document.text).to include("Galpão principal")
      expect(document.at_css(".dashboard-summary-primary strong").text).to eq("2")
      expect(response.body).to include("name=\"farm_id\"")
      expect(response.body).to include("Dashboard de atividades")
      expect(response.body).to include("dashboard-bar-fill")
      expect(Nokogiri::HTML(response.body).css("select#farm_id")).to be_empty
      navigation = document.at_css(".activity-navigation")
      expect(navigation.at_css(".activity-navigation-toggle").text).to include("Atividades")
      expect(navigation["data-controller"]).to include("activity-menu")
      expect(navigation.at_css(".activity-navigation-menu").key?("hidden")).to be(true)
      expect(navigation.css(".activity-navigation-menu a").map { |link| link["href"] }).to contain_exactly(
        activities_path,
        activity_dashboard_path
      )
    end

    it "does not include another user's farms when an inaccessible farm is requested" do
      activities(:one).update!(description: "Atividade privada de Rogério", farm: farms(:two))

      get activity_dashboard_path, params: {
        date_start: Date.current.iso8601,
        date_end: (Date.current + 40.days).iso8601,
        farm_id: farms(:two).id
      }

      expect(response).to have_http_status(:ok)
      document = Nokogiri::HTML(response.body)
      expect(document.text).not_to include("Atividade privada de Rogério")
      expect(document.text).not_to include("Fazenda secundária")
      expect(document.at_css(".dashboard-summary-primary strong").text).to eq("1")
    end

    it "offers a farm selector when the user has multiple farms" do
      farms(:two).update!(user: users(:henrique))
      users(:henrique).farms.reset

      get activity_dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Galpão principal")
      expect(response.body).to include("Fazenda secundária")
      expect(response.body).to include("Todas as fazendas")
      expect(Nokogiri::HTML(response.body).css("select#farm_id")).not_to be_empty
    end

    it "falls back to the default period when given invalid dates" do
      get activity_dashboard_path, params: { date_start: "invalid", date_end: "invalid" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Selecione um período válido.")
    end
  end

  describe "navigation to the dashboard" do
    it "provides a direct dashboard link from the activities page" do
      get activities_path

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).at_css(".activities-dashboard-link")["href"]).to eq(
        activity_dashboard_path
      )
    end
  end

  describe "GET /activities/dashboard/chemicals/:chemical_id" do
    it "shows only this user's chemical uses in the selected period" do
      get activity_dashboard_chemical_path(chemicals(:one)), params: {
        date_start: Date.current.iso8601,
        date_end: (Date.current + 40.days).iso8601
      }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Vorax")
      expect(Nokogiri::HTML(response.body).at_css(".dashboard-detail-count").text).to include("2 atividades")
      expect(response.body).to include("Galpão principal")
      expect(response.body).to include("Plantio de Milho")
    end

    it "does not expose chemical usage from another user's farm" do
      activities(:one).update!(description: "Atividade privada de Rogério", farm: farms(:two))

      get activity_dashboard_chemical_path(chemicals(:one)), params: {
        date_start: Date.current.iso8601,
        date_end: (Date.current + 40.days).iso8601
      }

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).at_css(".dashboard-detail-count").text).to include("1 atividade")
      expect(response.body).not_to include("Atividade privada de Rogério")
      expect(response.body).not_to include("Fazenda secundária")
    end
  end
end
