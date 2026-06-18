class CreateContactChannels < ActiveRecord::Migration[8.1]
  def change
    create_table :contact_channels do |t|
      t.references :contact_person, null: false, foreign_key: true
      t.integer :channel_type, null: false
      t.string :value, null: false
      t.integer :position

      t.timestamps
    end
  end
end
