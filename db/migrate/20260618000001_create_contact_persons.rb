class CreateContactPersons < ActiveRecord::Migration[8.1]
  def change
    create_table :contact_people do |t|
      t.references :contactable, polymorphic: true, null: false
      t.string :name, null: false
      t.string :role
      t.text :notes
      t.boolean :is_primary, default: false, null: false
      t.integer :position

      t.timestamps
    end
  end
end
