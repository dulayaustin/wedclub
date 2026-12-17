class AddRsvpPageToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :rsvp_enabled, :boolean, default: false, null: false
    add_column :events, :rsvp_slug, :string
    add_index :events, :rsvp_slug, unique: true
  end
end
