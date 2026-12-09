require "rails_helper"

RSpec.describe "Staff dashboard", type: :request do
  let(:library) { create(:facility, name: "University Library") }
  let(:yia) { create(:facility, name: "YIA") }
  let(:library_staff) { create(:staff, facility: library) }
  let(:yia_staff) { create(:staff, facility: yia) }

  before do
    create(:item, facility: library, logged_by: library_staff, title: "Library calculator")
    create(:item, facility: yia, logged_by: yia_staff, title: "YIA wallet", category: "Wallets & Cards")
  end

  it "shows only the staff member's own facility items" do
    sign_in library_staff
    get staff_dashboard_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Library calculator")
    expect(response.body).not_to include("YIA wallet")
  end

  it "filters the facility's items by status" do
    sign_in library_staff
    get staff_dashboard_path(status: "collected")
    expect(response.body).not_to include("Library calculator")
  end

  it "is forbidden to claimants" do
    sign_in create(:claimant)
    get staff_dashboard_path
    expect(response).to have_http_status(:forbidden)
  end

  it "requires sign in" do
    get staff_dashboard_path
    expect(response).to redirect_to(new_user_session_path)
  end
end

RSpec.describe "Registration", type: :request do
  it "always creates a claimant, even if role and facility are posted" do
    facility = create(:facility)
    post user_registration_path, params: {
      user: { name: "Mallory", email: "mallory@example.test", password: "password123",
              password_confirmation: "password123", role: "staff", facility_id: facility.id }
    }
    user = User.find_by(email: "mallory@example.test")
    expect(user).to be_claimant
    expect(user.facility).to be_nil
  end
end
