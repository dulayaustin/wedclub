class AddTimeLeadsToRsvpPages < ActiveRecord::Migration[8.1]
  def change
    add_column :rsvp_pages, :ceremony_time_lead_minutes, :integer, default: 0, null: false
    add_column :rsvp_pages, :reception_time_lead_minutes, :integer, default: 0, null: false
  end
end
