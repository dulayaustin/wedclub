class AddSortPreferencesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :sort_preferences, :jsonb, default: {}, null: false
  end
end
