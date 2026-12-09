require "rails_helper"

RSpec.describe Item, type: :model do
  let(:facility) { create(:facility) }
  let(:staff) { create(:staff, facility: facility) }

  describe "validations" do
    it "is valid with the factory defaults and starts as available" do
      item = create(:item)
      expect(item).to be_valid
      expect(item).to be_available
    end

    it "requires a title, category, description and date found" do
      item = Item.new
      expect(item).not_to be_valid
      expect(item.errors.attribute_names).to include(:title, :category, :description, :found_on)
    end

    it "rejects a category outside the list" do
      expect(build(:item, category: "Spaceship")).not_to be_valid
    end

    it "rejects a date found in the future" do
      item = build(:item, found_on: Date.current + 1)
      expect(item).not_to be_valid
      expect(item.errors[:found_on]).to include("can't be in the future")
    end

    it "only lets staff of the same facility log the item" do
      other_staff = create(:staff)
      item = build(:item, facility: facility, logged_by: other_staff)
      expect(item).not_to be_valid
      expect(item.errors[:base]).to include("Only staff of this facility can log items")
    end

    it "does not let a claimant log an item" do
      item = build(:item, facility: facility, logged_by: create(:claimant))
      expect(item).not_to be_valid
    end

    it "rejects an unknown status" do
      item = build(:item)
      item.status = "lost_forever"
      expect(item).not_to be_valid
    end
  end

  describe ".search" do
    let(:other_facility) { create(:facility) }
    let!(:umbrella) { create(:item, facility: facility, title: "Black umbrella", category: "Accessories", found_on: Date.current - 10) }
    let!(:phone) { create(:item, facility: other_facility, title: "Phone", description: "Blue phone", category: "Electronics", found_on: Date.current - 2) }
    let!(:collected) { create(:item, facility: facility, title: "Old keys", category: "Keys", status: "collected") }

    it "hides collected items by default" do
      expect(Item.search({})).to contain_exactly(umbrella, phone)
    end

    it "filters by facility" do
      expect(Item.search(facility_id: other_facility.id)).to contain_exactly(phone)
    end

    it "filters by category" do
      expect(Item.search(category: "Accessories")).to contain_exactly(umbrella)
    end

    it "filters by status, including collected" do
      expect(Item.search(status: "collected")).to contain_exactly(collected)
    end

    it "ignores an unknown status and falls back to open items" do
      expect(Item.search(status: "bogus")).to contain_exactly(umbrella, phone)
    end

    it "filters by date range" do
      expect(Item.search(found_from: (Date.current - 5).iso8601)).to contain_exactly(phone)
      expect(Item.search(found_to: (Date.current - 5).iso8601)).to contain_exactly(umbrella)
    end

    it "filters with the quick date chips" do
      expect(Item.search(found_within: "7")).to contain_exactly(phone)
      expect(Item.search(found_within: "older")).to be_empty
      old = create(:item, facility: facility, title: "Old scarf", category: "Clothing", found_on: Date.current - 45)
      expect(Item.search(found_within: "older")).to contain_exactly(old)
      expect(Item.search(found_within: "30")).to contain_exactly(umbrella, phone)
      expect(Item.search(found_within: "bogus")).to contain_exactly(umbrella, phone, old)
    end

    it "ignores malformed dates" do
      expect(Item.search(found_from: "not-a-date")).to contain_exactly(umbrella, phone)
    end

    it "matches keywords in title or description, case-insensitively" do
      expect(Item.search(q: "UMBRELLA")).to contain_exactly(umbrella)
      expect(Item.search(q: "blue")).to contain_exactly(phone)
    end

    it "never searches private details" do
      expect(Item.search(q: "K.T.")).to be_empty
    end
  end

  describe "#confirm_collection!" do
    let(:item) { create(:item, facility: facility, logged_by: staff) }

    it "moves an item with an approved claim to collected" do
      claim = create(:claim, item: item)
      claim.approve!(staff)
      item.reload.confirm_collection!
      expect(item.reload).to be_collected
      expect(item.collected_at).to be_present
    end

    it "refuses when there is no approved claim" do
      create(:claim, item: item)
      expect { item.reload.confirm_collection! }.to raise_error(Item::InvalidTransition)
      expect(item.reload).to be_claim_pending
    end

    it "refuses for an available item" do
      expect { item.confirm_collection! }.to raise_error(Item::InvalidTransition)
    end
  end

  describe "#open_for_claims?" do
    it "is true for an available item and false once collected" do
      item = create(:item)
      expect(item.open_for_claims?).to be(true)
      item.update!(status: "collected")
      expect(item.open_for_claims?).to be(false)
    end
  end
end
