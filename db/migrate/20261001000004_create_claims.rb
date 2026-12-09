class CreateClaims < ActiveRecord::Migration[8.0]
  def change
    create_table :claims do |t|
      t.references :item, null: false, foreign_key: true
      t.references :claimant, null: false, foreign_key: { to_table: :users }
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.text :evidence, null: false
      t.string :contact_details, null: false
      t.string :status, null: false, default: "pending"
      t.text :decision_note
      t.datetime :reviewed_at
      t.timestamps
    end

    # Business rule: a claimant cannot claim the same item twice.
    add_index :claims, %i[item_id claimant_id], unique: true
    # Business rule: at most one successful (approved) claim per item, enforced by the database.
    add_index :claims, :item_id, unique: true, where: "status = 'approved'",
              name: "index_claims_one_approved_per_item"
    add_index :claims, :status
    add_check_constraint :claims, "status IN ('pending', 'approved', 'rejected')", name: "claims_status_check"
  end
end
