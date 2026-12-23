require "rails_helper"

RSpec.describe "Activity authorization", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :activities

  before { sign_in users(:henrique) }

  it "does not create an activity in another user's farm" do
    expect do
      post activities_path, params: {
        activity: {
          activity_type: "Plantio",
          area: "Campo",
          farm_id: farms(:two).id
        },
        date_start: Date.current,
        date_end: Date.current + 7.days
      }
    end.not_to change(Activity, :count)

    expect(response).to redirect_to(root_path)
  end

  it "does not show an activity from another user's farm" do
    activity = create_foreign_activity

    get activity_path(activity)

    expect(response).to redirect_to(root_path)
  end

  it "does not move an owned activity to another user's farm" do
    activity = activities(:one)
    original_description = activity.description

    put activity_path(activity), params: {
      activity: { farm_id: farms(:two).id, description: "Unauthorized move" },
      date_start: activity.date_start,
      date_end: activity.date_end
    }

    expect(response).to redirect_to(root_path)
    expect(activity.reload.farm).to eq(farms(:one))
    expect(activity.description).to eq(original_description)
  end

  it "does not move a foreign activity into the user's farm" do
    activity = create_foreign_activity

    put activity_path(activity), params: {
      activity: { farm_id: farms(:one).id, description: "Attempted reassignment" },
      date_start: activity.date_start,
      date_end: activity.date_end
    }

    expect(response).to redirect_to(root_path)
    expect(activity.reload.farm).to eq(farms(:two))
    expect(activity.description).to eq("Private activity")
  end

  it "allows moving an activity between farms owned by the user" do
    other_owned_farm = Farm.create!(
      user: users(:henrique),
      name: "Another owned farm",
      size: "150 ha",
      cep: "49075222"
    )
    activity = activities(:one)

    put activity_path(activity), params: {
      activity: { farm_id: other_owned_farm.id, description: "Moved within owned farms" },
      date_start: activity.date_start,
      date_end: activity.date_end
    }

    expect(response).to redirect_to(activity_path(activity))
    expect(activity.reload.farm).to eq(other_owned_farm)
    expect(activity.description).to eq("Moved within owned farms")
  end

  private

  def create_foreign_activity
    Activity.create!(
      farm: farms(:two),
      activity_type: "Plantio",
      area: "Campo",
      description: "Private activity",
      date_start: Date.current,
      date_end: Date.current + 7.days
    )
  end
end
