# Synthetic demo data for the CSCI3100 course demonstration.
# Idempotent: safe to run more than once (also runs on every Render deploy).
#
# All demo accounts use the password below. These are fictional accounts, not real credentials.
DEMO_PASSWORD = "password123".freeze

def demo_user(email:, name:, role: "claimant", facility: nil)
  User.find_or_create_by!(email: email) do |u|
    u.name = name
    u.role = role
    u.facility = facility
    u.password = DEMO_PASSWORD
    u.password_confirmation = DEMO_PASSWORD
  end
end

library = Facility.find_or_create_by!(name: "University Library") { |f| f.slug = "library"; f.location = "University Library Building" }
sports  = Facility.find_or_create_by!(name: "University Sports Centre") { |f| f.slug = "sports-centre"; f.location = "Sports Centre, Central Campus" }
yia     = Facility.find_or_create_by!(name: "Yasumoto International Academic Park") { |f| f.slug = "yia"; f.location = "YIA" }

lib_staff    = demo_user(email: "library.staff@demo.test", name: "Lam Library Staff", role: "staff", facility: library)
sports_staff = demo_user(email: "sports.staff@demo.test",  name: "Chan Sports Staff", role: "staff", facility: sports)
yia_staff    = demo_user(email: "yia.staff@demo.test",     name: "Ho YIA Staff",     role: "staff", facility: yia)

alice = demo_user(email: "alice@demo.test", name: "Alice Wong")
bob   = demo_user(email: "bob@demo.test",   name: "Bob Lee")
carol = demo_user(email: "carol@demo.test", name: "Carol Ng")

def demo_item(facility:, staff:, title:, category:, description:, found_on:, location_found: nil, private_details: nil)
  Item.find_or_create_by!(facility: facility, title: title) do |i|
    i.logged_by = staff
    i.category = category
    i.description = description
    i.found_on = found_on
    i.location_found = location_found
    i.private_details = private_details
  end
end

def demo_claim(item, claimant, evidence:, contact:)
  item.claims.find_by(claimant: claimant) ||
    item.claims.create!(claimant: claimant, evidence: evidence, contact_details: contact)
end

today = Date.current

# --- University Library ---
demo_item(facility: library, staff: lib_staff, title: "Black folding umbrella", category: "Accessories",
          description: "Compact black umbrella with a wooden handle.", found_on: today - 2,
          location_found: "2/F reading room", private_details: "Initials 'K.T.' scratched on the handle.")
demo_item(facility: library, staff: lib_staff, title: "Scientific calculator", category: "Electronics",
          description: "Grey scientific calculator in a slide-on cover.", found_on: today - 5,
          location_found: "Group study room 3", private_details: "Model fx-50; sticker with a cat on the back.")
laptop_charger = demo_item(facility: library, staff: lib_staff, title: "USB-C laptop charger", category: "Electronics",
                           description: "White 65W USB-C charger with cable.", found_on: today - 9,
                           location_found: "Ground floor charging bar", private_details: "Serial number ends in 4821.")
demo_item(facility: library, staff: lib_staff, title: "Statistics textbook", category: "Books & Stationery",
          description: "Introductory statistics textbook, 3rd edition.", found_on: today - 1,
          location_found: "Returns trolley", private_details: "Name written inside front cover in pencil.")

# --- University Sports Centre ---
bottle = demo_item(facility: sports, staff: sports_staff, title: "Blue water bottle", category: "Bottles",
                   description: "Insulated 750ml blue bottle.", found_on: today - 3,
                   location_found: "Badminton court 2", private_details: "Dent near the base; climbing-club sticker.")
demo_item(facility: sports, staff: sports_staff, title: "Badminton racket", category: "Sports Equipment",
          description: "Yellow and black racket in a black sleeve.", found_on: today - 6,
          location_found: "Changing room bench", private_details: "Grip re-wrapped with white tape.")
demo_item(facility: sports, staff: sports_staff, title: "Gym towel", category: "Clothing",
          description: "Grey microfibre towel.", found_on: today - 4, location_found: "Fitness room")

# --- YIA ---
wallet = demo_item(facility: yia, staff: yia_staff, title: "Brown leather wallet", category: "Wallets & Cards",
                   description: "Brown bi-fold wallet.", found_on: today - 1,
                   location_found: "LT1 back row", private_details: "Contains an octopus-style transit card and a library receipt.")
demo_item(facility: yia, staff: yia_staff, title: "Key ring with 3 keys", category: "Keys",
          description: "Metal ring with three keys and a small torch.", found_on: today - 8,
          location_found: "Lift lobby", private_details: "Torch is red; one key is labelled 'B2'.")
earphones = demo_item(facility: yia, staff: yia_staff, title: "Wireless earphones", category: "Electronics",
                      description: "White earphones in a charging case.", found_on: today - 12,
                      location_found: "Seminar room 405", private_details: "Case engraved with a star.")

# --- Claims, to show every state of the workflow ---
# Sports Centre bottle: one pending claim -> item is claim-pending.
demo_claim(bottle, alice, evidence: "It has a dent near the base and a climbing-club sticker.", contact: "alice@demo.test")

# YIA wallet: two competing claims, both pending (good for the approve/auto-reject demo).
demo_claim(wallet, bob,   evidence: "Brown bi-fold, has my transit card and a library receipt inside.", contact: "bob@demo.test")
demo_claim(wallet, carol, evidence: "I lost a brown wallet in LT1 yesterday afternoon.", contact: "carol@demo.test")

# YIA earphones: approved and collected.
earphone_claim = demo_claim(earphones, carol, evidence: "The case has a star engraved on the lid.", contact: "carol@demo.test")
if earphone_claim.pending?
  earphone_claim.approve!(yia_staff, note: "Engraving matches.")
  earphones.reload.confirm_collection!
end

# Library charger: approved, waiting for collection.
charger_claim = demo_claim(laptop_charger, bob, evidence: "Serial number ends in 4821; bought in September.", contact: "bob@demo.test")
charger_claim.approve!(lib_staff, note: "Serial matches.") if charger_claim.pending?

puts "Seeded #{Facility.count} facilities, #{User.count} users, #{Item.count} items, #{Claim.count} claims."
puts "Demo password for every account: #{DEMO_PASSWORD}"
