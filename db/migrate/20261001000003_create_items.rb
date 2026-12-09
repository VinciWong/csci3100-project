class CreateItems < ActiveRecord::Migration[8.0]
  def change
    create_table :items do |t|
      t.references :facility, null: false, foreign_key: true
      t.references :logged_by, null: false, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.string :category, null: false
      t.text :description, null: false
      t.string :location_found
      t.date :found_on, null: false
      t.text :private_details
      t.string :status, null: false, default: "available"
      t.datetime :collected_at
      t.timestamps
    end

    add_index :items, :status
    add_index :items, :category
    add_index :items, :found_on
    add_check_constraint :items, "status IN ('available', 'claim_pending', 'collected')", name: "items_status_check"
  end
end
