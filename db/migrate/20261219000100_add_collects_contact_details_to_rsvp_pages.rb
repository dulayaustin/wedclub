class AddCollectsContactDetailsToRsvpPages < ActiveRecord::Migration[8.1]
  def change
    add_column :rsvp_pages, :collects_contact_details, :boolean, default: true, null: false
  end
end
