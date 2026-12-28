require "rails_helper"

RSpec.describe "Storage authorization", type: :request do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages

  before { sign_in users(:henrique) }

  it "does not create a storage in another user's farm" do
    expect do
      post storages_path, params: {
        storage: { name: "Unauthorized storage", size: "20 m2", farm_id: farms(:two).id }
      }
    end.not_to change(Storage, :count)

    expect(response).to redirect_to(root_path)
  end

  it "does not move an owned storage to another user's farm" do
    storage = storages(:one)

    put storage_path(storage), params: {
      storage: { name: "Unauthorized move", farm_id: farms(:two).id }
    }

    expect(response).to redirect_to(root_path)
    expect(storage.reload.farm).to eq(farms(:one))
    expect(storage.name).to eq("Galpão principal")
  end

  it "does not reassign a foreign storage into the user's farm" do
    foreign_storage = Storage.create!(farm: farms(:two), name: "Private storage", size: "20 m2")

    put storage_path(foreign_storage), params: {
      storage: { name: "Attempted reassignment", farm_id: farms(:one).id }
    }

    expect(response).to redirect_to(root_path)
    expect(foreign_storage.reload.farm).to eq(farms(:two))
    expect(foreign_storage.name).to eq("Private storage")
  end

  it "does not expose edit or delete operations for another user's storage" do
    foreign_storage = Storage.create!(farm: farms(:two), name: "Private storage", size: "20 m2")

    get edit_storage_path(foreign_storage)

    expect(response).to redirect_to(root_path)
    expect { delete storage_path(foreign_storage) }.not_to change(Storage, :count)
    expect(response).to redirect_to(root_path)
  end

  it "allows moving a storage between farms owned by the user" do
    other_owned_farm = Farm.create!(
      user: users(:henrique),
      name: "Another owned farm",
      size: "150 ha",
      cep: "49075222"
    )
    storage = storages(:one)

    put storage_path(storage), params: { storage: { farm_id: other_owned_farm.id } }

    expect(response).to redirect_to(myfarms_path)
    expect(storage.reload.farm).to eq(other_owned_farm)
  end
end
