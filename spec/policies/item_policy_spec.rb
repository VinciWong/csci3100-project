require "rails_helper"

RSpec.describe ItemPolicy, type: :policy do
  subject { described_class }

  let(:library) { create(:facility, name: "Library") }
  let(:sports) { create(:facility, name: "Sports") }
  let(:library_staff) { create(:staff, facility: library) }
  let(:sports_staff) { create(:staff, facility: sports) }
  let(:claimant) { create(:claimant) }
  let(:item) { create(:item, facility: library, logged_by: library_staff) }

  permissions :index? do
    it "allows everyone, including visitors" do
      expect(subject).to permit(nil, Item)
      expect(subject).to permit(claimant, Item)
    end
  end

  permissions :show? do
    it "allows everyone to see the public page of an open item" do
      expect(subject).to permit(nil, item)
      expect(subject).to permit(claimant, item)
      expect(subject).to permit(sports_staff, item)
    end

    it "still allows the public page once collected (private fields are gated separately)" do
      item.update!(status: "collected")
      expect(subject).to permit(nil, item)
    end
  end

  permissions :create?, :new? do
    it "allows staff to log items for their own facility" do
      expect(subject).to permit(library_staff, Item.new(facility: library))
    end

    it "denies staff logging items for another facility" do
      expect(subject).not_to permit(sports_staff, Item.new(facility: library))
    end

    it "denies claimants and visitors" do
      expect(subject).not_to permit(claimant, Item.new(facility: library))
      expect(subject).not_to permit(nil, Item.new(facility: library))
    end
  end

  permissions :update?, :edit?, :confirm_collection?, :view_private_details?, :view_claims? do
    it "allows staff of the item's facility" do
      expect(subject).to permit(library_staff, item)
    end

    it "denies staff of another facility" do
      expect(subject).not_to permit(sports_staff, item)
    end

    it "denies claimants and visitors" do
      expect(subject).not_to permit(claimant, item)
      expect(subject).not_to permit(nil, item)
    end
  end

  permissions :claim? do
    it "allows a claimant on an open item" do
      expect(subject).to permit(claimant, item)
    end

    it "denies staff and visitors" do
      expect(subject).not_to permit(library_staff, item)
      expect(subject).not_to permit(nil, item)
    end

    it "denies once the item is collected" do
      item.update!(status: "collected")
      expect(subject).not_to permit(claimant, item)
    end
  end

  describe "Scope" do
    it "returns only the staff member's own facility items" do
      own = item
      create(:item, facility: sports, logged_by: sports_staff)
      expect(ItemPolicy::Scope.new(library_staff, Item).resolve).to contain_exactly(own)
    end

    it "returns nothing for claimants or visitors" do
      item
      expect(ItemPolicy::Scope.new(claimant, Item).resolve).to be_empty
      expect(ItemPolicy::Scope.new(nil, Item).resolve).to be_empty
    end
  end
end
