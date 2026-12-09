# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_10_01_000004) do
  create_table "claims", force: :cascade do |t|
    t.integer "item_id", null: false
    t.integer "claimant_id", null: false
    t.integer "reviewed_by_id"
    t.text "evidence", null: false
    t.string "contact_details", null: false
    t.string "status", default: "pending", null: false
    t.text "decision_note"
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claimant_id"], name: "index_claims_on_claimant_id"
    t.index ["item_id", "claimant_id"], name: "index_claims_on_item_id_and_claimant_id", unique: true
    t.index ["item_id"], name: "index_claims_on_item_id"
    t.index ["item_id"], name: "index_claims_one_approved_per_item", unique: true, where: "status = 'approved'"
    t.index ["reviewed_by_id"], name: "index_claims_on_reviewed_by_id"
    t.index ["status"], name: "index_claims_on_status"
    t.check_constraint "status IN ('pending', 'approved', 'rejected')", name: "claims_status_check"
  end

  create_table "facilities", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "location"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_facilities_on_name", unique: true
    t.index ["slug"], name: "index_facilities_on_slug", unique: true
  end

  create_table "items", force: :cascade do |t|
    t.integer "facility_id", null: false
    t.integer "logged_by_id", null: false
    t.string "title", null: false
    t.string "category", null: false
    t.text "description", null: false
    t.string "location_found"
    t.date "found_on", null: false
    t.text "private_details"
    t.string "status", default: "available", null: false
    t.datetime "collected_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_items_on_category"
    t.index ["facility_id"], name: "index_items_on_facility_id"
    t.index ["found_on"], name: "index_items_on_found_on"
    t.index ["logged_by_id"], name: "index_items_on_logged_by_id"
    t.index ["status"], name: "index_items_on_status"
    t.check_constraint "status IN ('available', 'claim_pending', 'collected')", name: "items_status_check"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "name", null: false
    t.string "role", default: "claimant", null: false
    t.integer "facility_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["facility_id"], name: "index_users_on_facility_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.check_constraint "role IN ('claimant', 'staff')", name: "users_role_check"
  end

  add_foreign_key "claims", "items"
  add_foreign_key "claims", "users", column: "claimant_id"
  add_foreign_key "claims", "users", column: "reviewed_by_id"
  add_foreign_key "items", "facilities"
  add_foreign_key "items", "users", column: "logged_by_id"
  add_foreign_key "users", "facilities"
end
