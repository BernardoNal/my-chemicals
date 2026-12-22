require "rails_helper"

RSpec.describe CartPolicy, type: :policy do
  fixtures :users, :farms, :carts, :storages, :employees

  let(:user) { users(:henrique) }
  let(:cart) { carts(:three) }

  subject(:policy) { described_class.new(user, cart) }

  describe "show?" do
    it "allows an owner to view an unapproved cart" do
      expect(policy.show?).to be(true)
    end

    it "denies access to an approved cart" do
      expect(described_class.new(user, carts(:one)).show?).to be(false)
    end

    it "denies an unapproved cart from another farm" do
      other_storage = Storage.create!(farm: farms(:two), name: "Other storage", size: "20 m2")
      other_cart = Cart.create!(storage: other_storage, requestor: users(:rogerio), approver: users(:rogerio))

      expect(described_class.new(user, other_cart).show?).to be(false)
    end

    it "allows an assigned manager to view an unapproved cart" do
      employees(:one).update_column(:manager, true)

      expect(described_class.new(users(:carlos), cart).show?).to be(true)
    end
  end

  describe "create?" do
    it "allows carts in a farm owned by the user" do
      expect(described_class.new(user, Cart.new(storage: storages(:one))).create?).to be(true)
    end

    it "allows a manager to create carts in the assigned farm" do
      employees(:one).update_column(:manager, true)

      expect(described_class.new(users(:carlos), Cart.new(storage: storages(:one))).create?).to be(true)
    end

    it "denies a non-manager employee access to carts" do
      expect(described_class.new(users(:carlos), Cart.new(storage: storages(:one))).create?).to be(false)
    end

    it "denies carts in a farm the user cannot access" do
      other_storage = Storage.create!(farm: farms(:two), name: "Other storage", size: "20 m2")

      expect(described_class.new(user, Cart.new(storage: other_storage)).create?).to be(false)
    end
  end

  describe "update? and record?" do
    it "allows owners and assigned managers to update and record carts" do
      employees(:one).update_column(:manager, true)

      expect(described_class.new(user, cart).update?).to be(true)
      expect(described_class.new(user, cart).record?).to be(true)
      expect(described_class.new(users(:carlos), cart).update?).to be(true)
      expect(described_class.new(users(:carlos), cart).record?).to be(true)
    end

    it "denies users without access to the cart's farm" do
      expect(described_class.new(users(:rogerio), cart).update?).to be(false)
      expect(described_class.new(users(:rogerio), cart).record?).to be(false)
    end
  end

  describe "pending?" do
    it "allows an authenticated user to view their scoped pending list" do
      expect(policy.pending?).to be(true)
    end
  end

  describe "destroy?" do
    it "allows the farm owner" do
      expect(described_class.new(user, cart).destroy?).to be(true)
    end

    it "denies an assigned manager because deletion remains owner-only" do
      employees(:one).update_column(:manager, true)

      expect(described_class.new(users(:carlos), cart).destroy?).to be(false)
    end

    it "denies users from another farm" do
      expect(described_class.new(users(:rogerio), cart).destroy?).to be(false)
    end
  end

  describe "Scope" do
    subject(:resolved_scope) { described_class::Scope.new(user, Cart.all).resolve }

    it "includes carts from farms owned by the user" do
      expect(resolved_scope).to include(carts(:one), carts(:two), carts(:three))
    end

    it "excludes carts from farms the user does not own or manage" do
      foreign_storage = Storage.create!(farm: farms(:two), name: "Other storage", size: "20 m2")
      foreign_cart = Cart.create!(storage: foreign_storage, requestor: users(:rogerio), approver: users(:rogerio))

      expect(resolved_scope).not_to include(foreign_cart)
    end

    it "includes carts from farms managed by the user" do
      employees(:one).update_column(:manager, true)

      managed_scope = described_class::Scope.new(users(:carlos), Cart.all).resolve

      expect(managed_scope).to include(carts(:one), carts(:two), carts(:three))
    end

    it "does not include farms where the user is not a manager" do
      employee_scope = described_class::Scope.new(users(:carlos), Cart.all).resolve

      expect(employee_scope).to be_empty
    end
  end
end
