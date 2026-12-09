require "rails_helper"

RSpec.describe User, type: :model do
  it "defaults to the claimant role" do
    expect(User.new).to be_claimant
  end

  it "requires a name" do
    expect(build(:user, name: "")).not_to be_valid
  end

  it "requires staff to belong to a facility" do
    user = build(:user, role: "staff", facility: nil)
    expect(user).not_to be_valid
    expect(user.errors[:facility]).to include("must be set for staff")
  end

  it "does not let claimants belong to a facility" do
    user = build(:user, facility: create(:facility))
    expect(user).not_to be_valid
  end

  it "rejects an unknown role" do
    user = build(:user)
    user.role = "admin"
    expect(user).not_to be_valid
  end

  describe "#staff_of?" do
    let(:facility) { create(:facility) }

    it "is true only for staff of that facility" do
      staff = create(:staff, facility: facility)
      expect(staff.staff_of?(facility)).to be(true)
      expect(staff.staff_of?(facility.id)).to be(true)
      expect(staff.staff_of?(create(:facility))).to be(false)
      expect(create(:claimant).staff_of?(facility)).to be(false)
    end
  end
end

RSpec.describe Facility, type: :model do
  it "derives a slug from the name" do
    expect(Facility.create!(name: "Sports Centre").slug).to eq("sports-centre")
  end

  it "requires a unique name" do
    create(:facility, name: "Library")
    expect(build(:facility, name: "library")).not_to be_valid
  end
end
