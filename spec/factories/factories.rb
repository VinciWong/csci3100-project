FactoryBot.define do
  factory :facility do
    sequence(:name) { |n| "Facility #{n}" }
    sequence(:slug) { |n| "facility-#{n}" }
  end

  factory :user do
    sequence(:email) { |n| "user#{n}@example.test" }
    name { "Test User" }
    password { "password123" }
    password_confirmation { "password123" }
    role { "claimant" }

    factory :claimant

    factory :staff do
      role { "staff" }
      facility
    end
  end

  factory :item do
    facility
    logged_by { association :staff, facility: facility }
    title { "Black umbrella" }
    category { "Accessories" }
    description { "Compact black umbrella" }
    location_found { "Reading room" }
    found_on { Date.current - 1 }
    private_details { "Initials K.T. on handle" }
  end

  factory :claim do
    item
    claimant
    evidence { "It has my initials K.T. scratched on the handle." }
    contact_details { "owner@example.test" }
  end
end
