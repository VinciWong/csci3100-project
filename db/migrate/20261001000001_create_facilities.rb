class CreateFacilities < ActiveRecord::Migration[8.0]
  def change
    create_table :facilities do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.string :location
      t.timestamps
    end
    add_index :facilities, :name, unique: true
    add_index :facilities, :slug, unique: true
  end
end
